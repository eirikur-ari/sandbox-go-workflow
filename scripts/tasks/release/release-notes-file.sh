#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/config.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/config.sh"

# Prints the description of the task
function description() {
  echo "Writes the release notes of RELEASE_VERSION to release-notes.md, failing when there are none."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "RELEASE_VERSION  required  the version whose release notes are written to release-notes.md"
}

# Writes the release notes to the file, and removes the file when there are none
function writeReleaseNotes() {
  mkdir -p "$BUILD_DIR"
  bash scripts/task.sh release-notes-content > "$BUILD_DIR/release-notes.md" || { rm -f -- "$BUILD_DIR/release-notes.md"; exit 1; }
}

# Writes the release notes file from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  writeReleaseNotes
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
