#!/usr/bin/env bash
# Off-camera helper for CloudShell: store a fine-grained GitHub token without echo.
# Run this yourself before recording. The token is never printed or written to shell history.
set -euo pipefail

umask 077
read -r -p "GitHub owner: " LAB_GH_OWNER
read -r -s -p "Fine-grained PAT (only dva-cicd-demo, Contents read/write): " LAB_GH_TOKEN
echo

if [[ -z "${LAB_GH_OWNER}" || -z "${LAB_GH_TOKEN}" ]]; then
  echo "owner and token are required" >&2
  exit 1
fi

ENV_FILE="${HOME}/.lab-gh-env"
CRED_FILE="${HOME}/.git-credentials"

{
  printf 'export LAB_GH_OWNER="%s"\n' "${LAB_GH_OWNER}"
  printf 'export LAB_GH_REPO="dva-cicd-demo"\n'
} > "${ENV_FILE}"
chmod 600 "${ENV_FILE}"

printf 'https://%s:%s@github.com\n' "${LAB_GH_OWNER}" "${LAB_GH_TOKEN}" > "${CRED_FILE}"
chmod 600 "${CRED_FILE}"

git config --global credential.helper store
unset LAB_GH_TOKEN
echo "credential files written: ${ENV_FILE} and ${CRED_FILE} (mode 600)"
