#!/usr/bin/env bash
set -euo pipefail

# Prints the description of the task
function description() {
  echo "Runs the tests with the race detector."
}

# Runs the tests of every package
function runTests() {
  printf '%s\n' "Running tests..."
  go test -v -tags integration -race -count=1 ./...
}

# Runs the tests
function main() {
  runTests
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
