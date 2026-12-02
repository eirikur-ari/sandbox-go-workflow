#!/usr/bin/env bash
# Checks the branch of the run.
# Requires GITHUB_REF.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../../../scripts/lib/env.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../../../scripts/lib/env.sh"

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

main
