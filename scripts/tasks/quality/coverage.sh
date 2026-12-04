#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/config.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/config.sh"

# Prints the description of the task
function description() {
  echo "Runs the tests with the race detector and writes a coverage profile."
}

# Runs the tests with a coverage profile, then prints the coverage of every function
function runCoverage() {
  mkdir -p "$BUILD_DIR"
  go test -v -tags integration -race -count=1 -coverprofile="$BUILD_DIR/coverage.out" -covermode=atomic ./...
  go tool cover -func="$BUILD_DIR/coverage.out"
}

# Runs the tests with coverage from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  runCoverage
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
