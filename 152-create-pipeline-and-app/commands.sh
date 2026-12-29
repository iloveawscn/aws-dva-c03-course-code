#!/usr/bin/env bash
# 152 push the v1 static page to the GitHub private repository (run in CloudShell).
# Upload index.html to CloudShell home first (Actions -> Upload file).
set -euo pipefail

source "$HOME/.lab-gh-env"

if [[ ! -d "$HOME/dva-cicd-demo/.git" ]]; then
  git clone "https://github.com/${LAB_GH_OWNER}/dva-cicd-demo.git" "$HOME/dva-cicd-demo"
fi
cd "$HOME/dva-cicd-demo"

cp "$HOME/index.html" ./index.html
git add index.html
git commit -m "Add v1 static site page"
git push 2>&1 | sed "s#${LAB_GH_OWNER}#<owner>#g"
git log --oneline -3
