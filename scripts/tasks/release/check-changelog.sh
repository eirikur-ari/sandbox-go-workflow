#!/usr/bin/env bash
set -euo pipefail

# Prints the description of the task
function description() {
  echo "Fails when the Unreleased section of the changelog has entries or is missing."
}

# Succeeds when the Unreleased section has entries
function unreleasedHasEntries() {
  local entries

  entries=$(bash scripts/task.sh changelog-unreleased) || exit 1
  [[ -n "$entries" ]]
}

# Fails when the Unreleased section of the changelog has entries
function verifyChangelog() {
  if unreleasedHasEntries; then
    printf '%s\n' "the Unreleased section of the changelog has entries"
    exit 1
  fi
}

# Checks the Unreleased section of the changelog
function main() {
  verifyChangelog
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
