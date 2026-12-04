#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/build.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/build.sh"

# Prints the description of the task
function description() {
  echo "Compiles the binary for every release platform."
}

# Builds the binary for every target from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  buildAll
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
