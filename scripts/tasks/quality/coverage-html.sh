#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/config.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/config.sh"

# Prints the description of the task
function description() {
  echo "Generates an HTML report from the coverage profile."
}

# Writes the HTML report of the coverage profile
function writeReport() {
  go tool cover -html="$BUILD_DIR/coverage.out" -o "$BUILD_DIR/coverage.html"
}

# Writes the HTML coverage report from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  writeReport
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
