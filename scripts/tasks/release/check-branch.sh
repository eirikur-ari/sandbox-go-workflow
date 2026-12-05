#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/env.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/env.sh"

# Prints the description of the task
function description() {
  echo "Fails unless RELEASE_BRANCH is master or a release branch."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "RELEASE_BRANCH  required  the branch the release is started from, master or a release branch"
}

# Fails unless the release is started from master or a release branch
function verifyBranch() {
  requireEnv RELEASE_BRANCH
  if [[ "$RELEASE_BRANCH" != "master" && "$RELEASE_BRANCH" != release/* ]]; then
    printf '%s\n' "a release must be started from master or a release branch, not '$RELEASE_BRANCH'"
    exit 1
  fi
}

# Checks the branch the release is started from
function main() {
  verifyBranch
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
