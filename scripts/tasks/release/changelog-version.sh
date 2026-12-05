#!/usr/bin/env bash
set -euo pipefail

# Prints the description of the task
function description() {
  echo "Prints the version of the latest release in CHANGELOG.md, failing when there is none."
}

# Prints the version of the first release in the changelog
function latestChangelogVersion() {
  sed -n '/^## \[[0-9]/{s/^## \[\([^]]*\)\].*/\1/p;q;}' CHANGELOG.md
}

# Prints the version of the latest release in the changelog
function main() {
  local version

  version=$(latestChangelogVersion)
  if [[ -z "$version" ]]; then
    printf '%s\n' "no release found in the changelog" >&2
    exit 1
  fi
  echo "$version"
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
