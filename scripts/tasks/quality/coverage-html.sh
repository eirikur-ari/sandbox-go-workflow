#!/usr/bin/env bash
# Generates an HTML report from the coverage profile.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/config.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/config.sh"

# Writes the HTML report of the coverage profile
function writeReport() {
  go tool cover -html="$BUILD_DIR/coverage.out" -o "$BUILD_DIR/coverage.html"
}

# Writes the HTML coverage report from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  writeReport
}

main
