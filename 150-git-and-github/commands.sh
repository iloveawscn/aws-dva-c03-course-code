#!/usr/bin/env bash
# 150 Git and GitHub hands-on command sheet (run in AWS CloudShell).
# Prerequisite (off-camera): source ~/.lab-gh-env exports LAB_GH_OWNER and
# ~/.git-credentials (mode 600) stores a short-lived fine-grained token.
set -euo pipefail

source "$HOME/.lab-gh-env"

# 1) Check client and clone the empty private repository
git --version
git clone "https://github.com/${LAB_GH_OWNER}/dva-cicd-demo.git"
cd dva-cicd-demo
ls -la

# 2) Create two demo files locally and inspect status
printf 'print("hello from git lab")\n' > code_file.py
printf 'plain text file\n' > test_file.txt
git status

# 3) Stage, commit, and inspect local history
git add -A
git status
git commit -m "Add first demo files"
git status
git log --oneline

# 4) Create a branch, add README, merge back, and push to GitHub
git switch -c feature-readme
printf '# dva-cicd-demo\n\nGit and GitHub hands-on demo.\n' > README.md
git add README.md
git commit -m "Add README on feature branch"
git switch main
git merge feature-readme
git push -u origin main 2>&1 | sed "s#${LAB_GH_OWNER}#<owner>#g"

# 5) Review final state without exposing the account owner
git log --oneline --decorate --graph --all
git status
git remote -v | sed "s#${LAB_GH_OWNER}#<owner>#g"
