#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/config.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/config.sh"

# Prints the description of the task
function description() {
  echo "Writes the SHA-256 checksums of the release archives to checksums.txt next to them."
}

# Writes the checksums of the archives in DIST_DIR next to them
function writeChecksums() {
  (cd "$DIST_DIR" && shasum -a 256 -- *.tar.gz > checksums.txt)
}

# Writes the checksums from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  writeChecksums
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
