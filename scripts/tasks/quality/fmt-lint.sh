#!/usr/bin/env bash
set -euo pipefail

# Prints the description of the task
function description() {
  echo "Fails when any Go file is not gofmt-formatted."
}

# Prints the files that are not gofmt-formatted
function unformattedFiles() {
  gofmt -l .
}

# Fails when any file is not gofmt-formatted
function verifyFormatting() {
  local unformatted

  printf '%s\n' "Checking source formatting"
  unformatted=$(unformattedFiles)
  if [[ -n "$unformatted" ]]; then
    printf '%s\n' "The following files are not gofmt-formatted:"
    printf '%s\n' "$unformatted"
    exit 1
  fi
}

# Checks the formatting of the source code
function main() {
  verifyFormatting
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
