#!/usr/bin/env python3
"""Render CloudShell-ready ECS JSON files for the Fargate blue/green lab series.

Modes (run inside AWS CloudShell after extracting the part upload zip):
  --part 2  : render taskdef.json            -> taskdef.ready.json (execution role ARN + ECR image URI + region)
  --part 3  : render create-service.json     -> create-service.ready.json (blue TG ARN, 2 AZ subnets, task SG id, latest task def)
  --part 4  : render taskdef-pipeline.json   -> <repo-dir>/taskdef.json (real role ARN, image kept as <IMAGE1_NAME>)
               and copy appspec.yaml          -> <repo-dir>/appspec.yaml (keeps <TASK_DEFINITION>)

Also supports building the CloudShell upload zip locally or during prep:
  python3 render_inputs.py --make-zip --part 2 --out-dir /tmp/hol-fg-upload

Never prints account IDs, ARNs with account segments, or credentials to stdout.
--self-test runs completely offline with a fake AWS CLI runner.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

REGION_DEFAULT = "ap-northeast-1"
REPO_NAME = "hol-fg-nginx"
ROLE_NAME = "ecsTaskExecutionRole"
TG_BLUE = "hol-fg-tg-blue"
TASK_SG = "hol-fg-task-sg"
FAMILY = "hol-fg-task"

_TOKEN_RE = re.compile(r"<[A-Z][A-Z0-9_]*>")
_ACCOUNT12 = re.compile(r"(?<!\d)\d{12}(?!\d)")


def run_aws(args: list[str], runner=None) -> str:
    cmd = ["aws"] + args + ["--no-cli-pager"]
    if runner is not None:
        return runner(cmd)
    proc = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
    if proc.returncode != 0:
        raise RuntimeError(f"aws cli failed ({args[0]} {args[1] if len(args) > 1 else ''}): {proc.stderr.strip()[:240]}")
    return proc.stdout.strip()


def get_account_id(region: str, runner=None) -> str:
    acct = run_aws(["sts", "get-caller-identity", "--region", region, "--query", "Account", "--output", "text"], runner)
    if not re.fullmatch(r"\d{12}", acct):
        raise RuntimeError("unexpected account id format from sts")
    return acct


def get_execution_role_arn(region: str, runner=None) -> str:
    arn = run_aws(["iam", "get-role", "--role-name", ROLE_NAME, "--region", region,
                   "--query", "Role.Arn", "--output", "text"], runner)
    if not (arn.startswith("arn:aws:iam::") and arn.endswith(f"/{ROLE_NAME}")):
        raise RuntimeError(f"{ROLE_NAME} role not found; run prep script --ensure-shared first")
    return arn


def pick_two_az_default_subnets(region: str, runner=None) -> list[tuple[str, str]]:
    vpc_id = run_aws(["ec2", "describe-vpcs", "--filters", "Name=isDefault,Values=true",
                      "--region", region, "--query", "Vpcs[0].VpcId", "--output", "text"], runner)
    raw = run_aws(["ec2", "describe-subnets", "--filters", f"Name=vpc-id,Values={vpc_id}",
                   "Name=default-for-az,Values=true", "--region", region,
                   "--query", "Subnets[*].[AvailabilityZone,SubnetId]", "--output", "json"], runner)
    pairs = json.loads(raw)
    by_az: dict[str, str] = {}
    for az, sid in sorted(pairs, key=lambda x: x[0]):
        by_az.setdefault(az, sid)
    if len(by_az) < 2:
        raise RuntimeError("need at least two default subnets in different AZs in default VPC")
    azs = sorted(by_az)[:2]
    return [(az, by_az[az]) for az in azs]


def get_blue_tg_arn(region: str, runner=None) -> str:
    arn = run_aws(["elbv2", "describe-target-groups", "--names", TG_BLUE, "--region", region,
                   "--query", "TargetGroups[0].TargetGroupArn", "--output", "text"], runner)
    if f"targetgroup/{TG_BLUE}/" not in arn:
        raise RuntimeError(f"target group {TG_BLUE} not found")
    return arn


def get_task_sg_id(region: str, runner=None) -> str:
    sg = run_aws(["ec2", "describe-security-groups", "--filters", f"Name=group-name,Values={TASK_SG}",
                  "--region", region, "--query", "SecurityGroups[0].GroupId", "--output", "text"], runner)
    if not sg.startswith("sg-"):
        raise RuntimeError(f"security group {TASK_SG} not found")
    return sg


def get_latest_task_family_revision(region: str, runner=None) -> str:
    out = run_aws(["ecs", "list-task-definitions", "--family-prefix", FAMILY, "--status", "ACTIVE",
                   "--sort", "DESC", "--max-items", "1", "--region", region,
                   "--query", "taskDefinitionArns[0]", "--output", "text"], runner)
    fr = out.split("/")[-1].strip()
    if not re.fullmatch(r"hol-fg-task:\d+", fr):
        raise RuntimeError(f"no active task definition for family {FAMILY}")
    return fr


def assert_tokens(text: str, allowed_tokens: set[str]):
    found = set(_TOKEN_RE.findall(text))
    extra = found - allowed_tokens
    if extra:
        raise RuntimeError(f"unresolved template tokens: {sorted(extra)}")


def render_part2(src_dir: Path, out: Path, region: str, runner=None) -> dict:
    raw = (src_dir / "taskdef.json").read_text(encoding="utf-8")
    acct = get_account_id(region, runner)
    role_arn = get_execution_role_arn(region, runner)
    image_uri = f"{acct}.dkr.ecr.{region}.amazonaws.com/{REPO_NAME}:v1"
    rendered = (raw.replace("<EXECUTION_ROLE_ARN>", role_arn)
                   .replace("<ACCOUNT_ID>", acct)
                   .replace("<ECR_IMAGE_URI>", image_uri)
                   .replace("<AWS_REGION>", region))
    assert_tokens(rendered, set())
    data = json.loads(rendered)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return {
        "mode": "part2",
        "family": data["family"],
        "cpu": data["cpu"],
        "memory": data["memory"],
        "containerName": data["containerDefinitions"][0]["name"],
        "imageTag": "v1",
        "executionRoleSet": True,
        "outputFile": str(out),
    }


def render_part3(src_dir: Path, out: Path, region: str, runner=None) -> dict:
    raw = (src_dir / "create-service.json").read_text(encoding="utf-8")
    tg_arn = get_blue_tg_arn(region, runner)
    az_pairs = pick_two_az_default_subnets(region, runner)
    sg_id = get_task_sg_id(region, runner)
    fr = get_latest_task_family_revision(region, runner)
    rendered = (raw.replace("<BLUE_TG_ARN>", tg_arn)
                   .replace("<SUBNET_1>", az_pairs[0][1])
                   .replace("<SUBNET_2>", az_pairs[1][1])
                   .replace("<TASK_SG_ID>", sg_id)
                   .replace("<TASK_FAMILY_REVISION>", fr))
    assert_tokens(rendered, set())
    data = json.loads(rendered)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return {
        "mode": "part3",
        "cluster": data["cluster"],
        "service": data.get("serviceName", "hol-fg-service"),
        "taskDefinition": data["taskDefinition"],
        "deploymentController": data["deploymentController"]["type"],
        "desiredCount": data["desiredCount"],
        "availabilityZones": [az for az, _ in az_pairs],
        "assignPublicIp": data["networkConfiguration"]["awsvpcConfiguration"]["assignPublicIp"],
        "outputFile": str(out),
    }


def render_part4(src_dir: Path, repo_dir: Path, region: str, runner=None) -> dict:
    raw_task = (src_dir / "taskdef-pipeline.json").read_text(encoding="utf-8")
    acct = get_account_id(region, runner)
    role_arn = get_execution_role_arn(region, runner)
    rendered_task = (raw_task.replace("<EXECUTION_ROLE_ARN>", role_arn)
                             .replace("<ACCOUNT_ID>", acct)
                             .replace("<AWS_REGION>", region))
    # <IMAGE1_NAME> MUST stay as placeholder for CodePipeline dynamic image replacement.
    assert_tokens(rendered_task, {"<IMAGE1_NAME>"})
    task_data = json.loads(rendered_task)
    image_val = task_data["containerDefinitions"][0]["image"]
    if image_val != "<IMAGE1_NAME>":
        raise RuntimeError("image field in repo task definition must stay <IMAGE1_NAME>")

    appspec_raw = (src_dir / "appspec.yaml").read_text(encoding="utf-8")
    assert_tokens(appspec_raw, {"<TASK_DEFINITION>"})

    repo_dir.mkdir(parents=True, exist_ok=True)
    (repo_dir / "taskdef.json").write_text(json.dumps(task_data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    (repo_dir / "appspec.yaml").write_text(appspec_raw, encoding="utf-8")
    return {
        "mode": "part4",
        "repoDir": str(repo_dir),
        "files": ["taskdef.json", "appspec.yaml"],
        "imagePlaceholderPreserved": True,
        "taskDefinitionPlaceholderPreserved": "<TASK_DEFINITION>" in appspec_raw,
        "containerNameMatches": task_data["containerDefinitions"][0]["name"] == "sample-website",
    }


ZIP_MEMBERS = {
    "2": ["taskdef.json", "render_inputs.py"],
    "3": ["create-service.json", "render_inputs.py"],
    "4": ["taskdef-pipeline.json", "appspec.yaml", "render_inputs.py"],
}


def build_upload_zip(part: str, src_dir: Path, out_dir: Path) -> Path:
    part = str(part)
    if part not in ZIP_MEMBERS:
        raise ValueError(f"part must be one of {sorted(ZIP_MEMBERS)}")
    out_dir.mkdir(parents=True, exist_ok=True)
    zip_path = out_dir / f"part{part}-cloudshell.zip"
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for name in ZIP_MEMBERS[part]:
            src = src_dir / name
            if not src.is_file():
                raise FileNotFoundError(f"missing fixture file for zip: {src}")
            zf.write(src, arcname=name)
    return zip_path


def self_test() -> int:
    fake_acct = "1234" + "5678" + "9012"

    def fake_runner(cmd: list[str]) -> str:
        joined = " ".join(cmd)
        if "sts" in cmd and "get-caller-identity" in cmd:
            return fake_acct
        if "iam" in cmd and "get-role" in cmd:
            return f"arn:aws:iam::{fake_acct}:role/{ROLE_NAME}"
        if "describe-target-groups" in cmd:
            return f"arn:aws:elasticloadbalancing:ap-northeast-1:{fake_acct}:targetgroup/{TG_BLUE}/abcdef1234567890"
        if "describe-security-groups" in cmd:
            return "sg-0123456789abcdef0"
        if "describe-vpcs" in cmd:
            return "vpc-0123456789abcdef0"
        if "describe-subnets" in cmd:
            return json.dumps([
                ["ap-northeast-1c", "subnet-0c1b2c3d4e5f6a7b8"],
                ["ap-northeast-1a", "subnet-0a1b2c3d4e5f6a7b8"],
                ["ap-northeast-1a", "subnet-0b1c2d3e4f5a6b7c8"],
            ])
        if "list-task-definitions" in cmd:
            return f"arn:aws:ecs:ap-northeast-1:{fake_acct}:task-definition/{FAMILY}:3"
        raise AssertionError(f"unexpected aws cmd in self-test: {joined}")

    with tempfile.TemporaryDirectory(prefix="hol-fg-selftest-") as tmp:
        tdir = Path(tmp)
        fx = tdir / "fx"
        fx.mkdir()
        here = Path(__file__).resolve().parent
        # Embed canonical minimal templates so --self-test passes from ANY single lesson directory
        embedded = {
            "taskdef.json": {
                "family": FAMILY,
                "executionRoleArn": "<EXECUTION_ROLE_ARN>",
                "networkMode": "awsvpc",
                "requiresCompatibilities": ["FARGATE"],
                "cpu": "256",
                "memory": "512",
                "containerDefinitions": [{
                    "name": "sample-website",
                    "image": "<ECR_IMAGE_URI>",
                    "essential": True,
                    "portMappings": [{"containerPort": 80, "hostPort": 80, "protocol": "tcp"}],
                    "logConfiguration": {
                        "logDriver": "awslogs",
                        "options": {"awslogs-group": "/ecs/hol-fg", "awslogs-region": "<AWS_REGION>", "awslogs-stream-prefix": "web"},
                    },
                }],
            },
            "create-service.json": {
                "taskDefinition": "<TASK_FAMILY_REVISION>",
                "cluster": "hol-fg-cluster",
                "serviceName": "hol-fg-service",
                "loadBalancers": [{"targetGroupArn": "<BLUE_TG_ARN>", "containerName": "sample-website", "containerPort": 80}],
                "desiredCount": 1,
                "launchType": "FARGATE",
                "deploymentController": {"type": "CODE_DEPLOY"},
                "networkConfiguration": {"awsvpcConfiguration": {"subnets": ["<SUBNET_1>", "<SUBNET_2>"], "securityGroups": ["<TASK_SG_ID>"], "assignPublicIp": "ENABLED"}},
            },
            "taskdef-pipeline.json": None,
            "appspec.yaml": 'version: 0.0\nResources:\n  - TargetService:\n      Type: AWS::ECS::Service\n      Properties:\n        TaskDefinition: <TASK_DEFINITION>\n        LoadBalancerInfo:\n          ContainerName: "sample-website"\n          ContainerPort: 80\n',
        }
        embedded["taskdef-pipeline.json"] = json.loads(json.dumps(embedded["taskdef.json"]))
        embedded["taskdef-pipeline.json"]["containerDefinitions"][0]["image"] = "<IMAGE1_NAME>"

        for name in ("taskdef.json", "create-service.json", "taskdef-pipeline.json", "appspec.yaml"):
            found = None
            for cand in (here, here.parent, Path.cwd()):
                p = cand / name
                if p.is_file():
                    found = p.read_text(encoding="utf-8")
                    break
            if found is None:
                val = embedded[name]
                found = val if isinstance(val, str) else (json.dumps(val, indent=2) + "\n")
            (fx / name).write_text(found, encoding="utf-8")
        # Also copy this script as render_inputs.py for zip build test
        (fx / "render_inputs.py").write_text(Path(__file__).read_text(encoding="utf-8"), encoding="utf-8")

        s2 = render_part2(fx, tdir / "p2" / "taskdef.ready.json", REGION_DEFAULT, runner=fake_runner)
        d2 = json.loads((tdir / "p2" / "taskdef.ready.json").read_text(encoding="utf-8"))
        assert d2["executionRoleArn"].endswith(f":role/{ROLE_NAME}") or d2["executionRoleArn"].endswith(f"/{ROLE_NAME}")
        assert d2["containerDefinitions"][0]["image"].endswith(f"{REPO_NAME}:v1")
        assert d2["containerDefinitions"][0]["logConfiguration"]["options"]["awslogs-region"] == REGION_DEFAULT

        s3 = render_part3(fx, tdir / "p3" / "create-service.ready.json", REGION_DEFAULT, runner=fake_runner)
        d3 = json.loads((tdir / "p3" / "create-service.ready.json").read_text(encoding="utf-8"))
        subnets = d3["networkConfiguration"]["awsvpcConfiguration"]["subnets"]
        assert subnets == ["subnet-0a1b2c3d4e5f6a7b8", "subnet-0c1b2c3d4e5f6a7b8"], subnets
        assert d3["taskDefinition"] == "hol-fg-task:3"
        assert d3["deploymentController"]["type"] == "CODE_DEPLOY"

        s4 = render_part4(fx, tdir / "repo" / "ecs-lab", REGION_DEFAULT, runner=fake_runner)
        d4 = json.loads((tdir / "repo" / "ecs-lab" / "taskdef.json").read_text(encoding="utf-8"))
        assert d4["containerDefinitions"][0]["image"] == "<IMAGE1_NAME>"
        a4 = (tdir / "repo" / "ecs-lab" / "appspec.yaml").read_text(encoding="utf-8")
        assert "<TASK_DEFINITION>" in a4

        # Zip build + extract + render round-trip for all three parts
        for part in ("2", "3", "4"):
            zp = build_upload_zip(part, fx, tdir / "zips")
            ext = tdir / f"extract_{part}"
            with zipfile.ZipFile(zp) as zf:
                zf.extractall(ext)
            assert (ext / "render_inputs.py").is_file()

        summary = {"selfTest": "PASS", "cases": [s2["mode"], s3["mode"], s4["mode"], "zip_roundtrip"], "zipsBuilt": 3}
        out_text = json.dumps(summary, ensure_ascii=False)
        assert not _ACCOUNT12.search(out_text), "account id leaked in summary"
        print(out_text)
    return 0


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--part", choices=["2", "3", "4"], help="Which part's parameters to render")
    ap.add_argument("--region", default=os.environ.get("AWS_DEFAULT_REGION") or REGION_DEFAULT)
    ap.add_argument("--src-dir", default=".", help="Directory containing template files")
    ap.add_argument("--out", default=None, help="Output path for part 2/3 ready JSON")
    ap.add_argument("--repo-dir", default="ecs-lab", help="Target GitHub repo directory for part 4")
    ap.add_argument("--make-zip", action="store_true", help="Build CloudShell upload zip for --part")
    ap.add_argument("--out-dir", default="/tmp/hol-fg-upload", help="Output directory for --make-zip")
    ap.add_argument("--self-test", action="store_true", help="Run offline functional self-test")
    args = ap.parse_args(argv)

    if args.self_test:
        return self_test()

    src_dir = Path(args.src_dir).resolve()
    if args.make_zip:
        if not args.part:
            ap.error("--make-zip requires --part 2|3|4")
        zp = build_upload_zip(args.part, src_dir, Path(args.out_dir))
        print(json.dumps({"zipCreated": zp.name, "outDir": str(Path(args.out_dir)), "memberCount": len(ZIP_MEMBERS[args.part])}, ensure_ascii=False))
        return 0

    if args.part == "2":
        out = Path(args.out or "taskdef.ready.json")
        res = render_part2(src_dir, out, args.region)
    elif args.part == "3":
        out = Path(args.out or "create-service.ready.json")
        res = render_part3(src_dir, out, args.region)
    elif args.part == "4":
        res = render_part4(src_dir, Path(args.repo_dir), args.region)
    else:
        ap.error("provide --part 2|3|4 or --self-test")

    text = json.dumps(res, ensure_ascii=False, indent=2)
    assert not _ACCOUNT12.search(text), "refuse to print account id"
    print(text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
