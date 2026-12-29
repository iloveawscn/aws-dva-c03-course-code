#!/usr/bin/env bash
# 154 push buildspec + v2 page (expected build failure), then add production.txt (build pass).
# Run in AWS CloudShell. Upload buildspec.yml and index-v2.html first (Actions -> Upload file).
set -euo pipefail

source "$HOME/.lab-gh-env"
cd "$HOME/dva-cicd-demo"

# --- Step 1: add buildspec and v2 page, but NO production.txt -> build fails on test -f
cp "$HOME/buildspec.yml" ./buildspec.yml
cp "$HOME/index-v2.html" ./index.html
git add buildspec.yml index.html
git commit -m "Add buildspec and v2 page"
git push 2>&1 | sed "s#${LAB_GH_OWNER}#<owner>#g"

# --- Step 2: after observing the failed build and logs, add the marker file
printf 'production build ready\n' > production.txt
git add production.txt
git commit -m "Add production.txt"
git push 2>&1 | sed "s#${LAB_GH_OWNER}#<owner>#g"

# --- Step 3: approve the manual approval action in CodePipeline console, then verify v2 page.

# --- Cleanup reference (prefer fixtures/cleanup.py or fixtures/cleanup.sh; dry-run by default):
#   aws codepipeline delete-pipeline --name hol-b10-pipeline --region ap-northeast-1
#   (empty all object versions of the artifact store bucket and the site bucket, then delete them)
#   aws codebuild batch-delete-builds --project-name hol-b10-build --region ap-northeast-1
#   aws codebuild delete-project --name hol-b10-build --region ap-northeast-1
#   aws iam delete-role-policy --role-name hol-b10-codebuild-role --policy-name hol-b10-codebuild-minimal
#   aws iam delete-role --role-name hol-b10-codebuild-role
#   aws iam delete-role-policy --role-name hol-b10-pipeline-role --policy-name hol-b10-pipeline-minimal
#   aws iam delete-role --role-name hol-b10-pipeline-role
#   delete connection hol-b10-github and GitHub repository dva-cicd-demo
