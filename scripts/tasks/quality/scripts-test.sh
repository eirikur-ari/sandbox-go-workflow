#!/usr/bin/env bash
set -euo pipefail

# Prints the description of the task
function description() {
  echo "Runs the bats tests of the scripts in scripts/ and .github/scripts/."
}

# Runs every test file of both script directories
function main() {
  bats --recursive scripts/test .github/scripts/test
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
