#!/usr/bin/env bash
# Part 4 (156) CloudShell terminal command sheet for GitHub repo ecs-lab.
# Prerequisites (configured in a non-recorded prep session):
#   - GitHub credential helper with fine-grained PAT (Contents R/W on ecs-lab only) so git push never prompts
#   - git config user.name / user.email already set
# Upload part4-cloudshell.zip to CloudShell home directory first.
set -euo pipefail

GITHUB_REPO_URL="${GITHUB_REPO_URL:-https://github.com/<GITHUB_OWNER>/ecs-lab.git}"

cs_part4_git() {
  # 1) Clone empty repo (private repo uses pre-configured credential helper; non-interactive)
  GIT_TERMINAL_PROMPT=0 git clone "$GITHUB_REPO_URL" ecs-lab
  cd ~/ecs-lab
  git status
  cd ~

  # 2) Extract the uploaded zip into a separate work folder and render files into repo
  mkdir -p ~/hol-fg-part4
  python3 -m zipfile -e part4-cloudshell.zip ~/hol-fg-part4
  python3 ~/hol-fg-part4/render_inputs.py --part 4 --src-dir ~/hol-fg-part4 --repo-dir ~/ecs-lab

  # 3) Inspect non-secret parts on screen
  cd ~/ecs-lab
  cat appspec.yaml
  grep '"image"' taskdef.json
  git status
  git add -A
  git commit -m "Add ECS task definition and AppSpec for blue green"
  GIT_TERMINAL_PROMPT=0 git push

  # 4) Verify remote branch pointer matches local commit without printing any secret
  git rev-parse HEAD
  git ls-remote origin refs/heads/main
}
