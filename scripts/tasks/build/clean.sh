#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/config.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/config.sh"

# Prints the description of the task
function description() {
  echo "Removes the bin and build directories of the workspace, and nothing else."
}

# Removes the bin and build directories, whatever BIN_DIR and BUILD_DIR are set to
function removeArtifacts() {
  printf '%s\n' "Running clean..."
  rm -rf -- bin build
}

# Removes the build artifacts from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  removeArtifacts
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
