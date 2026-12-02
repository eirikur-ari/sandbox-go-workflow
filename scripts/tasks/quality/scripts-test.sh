#!/usr/bin/env bash
# Runs the bats tests of the scripts in scripts/ and .github/scripts/.
set -euo pipefail

# Runs every test file of both script directories
function main() {
  bats --recursive scripts/test .github/scripts/test
}

main
