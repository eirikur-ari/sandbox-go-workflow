#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/config.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/config.sh"

# Prints the description of the task
function description() {
  echo "Prints the release notes file, failing when it does not exist."
}

# Prints the release notes file
function printReleaseNotes() {
  cat "$BUILD_DIR/release-notes.md"
}

# Prints the release notes file from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  printReleaseNotes
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
