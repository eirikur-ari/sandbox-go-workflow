#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../../../scripts/lib/env.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../../../scripts/lib/env.sh"

# Prints the description of the task
function description() {
  echo "Checks the branch of the run."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "GITHUB_REF  required  the ref of the run, whose branch is checked"
}

# Prints the branch of the given ref
function branchOf() {
  local ref="$1"

  echo "${ref#refs/heads/}"
}

# Checks the branch of the ref of the run
function checkBranch() {
  requireEnv GITHUB_REF
  RELEASE_BRANCH="$(branchOf "$GITHUB_REF")" bash scripts/task.sh check-branch
}

# Checks the branch of the run
function main() {
  checkBranch
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
