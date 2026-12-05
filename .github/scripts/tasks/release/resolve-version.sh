#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../../../scripts/lib/env.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../../../scripts/lib/env.sh"

# Prints the description of the task
function description() {
  echo "Resolves the release version and writes the result for the workflow."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "GITHUB_OUTPUT        required  the file the version and releasable are written to"
  echo "GITHUB_STEP_SUMMARY  required  the file the reason is written to"
}

# Prints the value of the given key in the given result lines
function valueOf() {
  local key="$1" result="$2"

  sed -n "s/^$key=//p" <<< "$result"
}

# Writes the version and releasable to the output, and the reason to the summary
function writeResult() {
  local result="$1" version releasable reason

  version=$(valueOf version "$result")
  releasable=$(valueOf releasable "$result")
  reason=$(valueOf reason "$result")
  {
    printf '%s\n' "version=$version"
    printf '%s\n' "releasable=$releasable"
  } >> "$GITHUB_OUTPUT"
  {
    printf '%s\n' "### Release validation"
    printf '\n'
    printf '%s\n' "- Version: ${version:-none}"
    printf '%s\n' "- Releasable: $releasable ($reason)"
  } >> "$GITHUB_STEP_SUMMARY"
}

# Writes the result of the task for the workflow
function resolveVersion() {
  local result

  requireEnv GITHUB_OUTPUT GITHUB_STEP_SUMMARY
  result=$(bash scripts/task.sh resolve-version)
  writeResult "$result"
}

# Resolves the release version
function main() {
  resolveVersion
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
