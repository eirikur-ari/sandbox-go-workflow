#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/config.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/config.sh"

# Prints the description of the task
function description() {
  echo "Prints the total coverage of the coverage profile."
}

# Prints the total of the coverage report of the profile
function printTotal() {
  go tool cover -func="$BUILD_DIR/coverage.out" | awk '/^total:/ {print $3}'
}

# Prints the total coverage from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  printTotal
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
