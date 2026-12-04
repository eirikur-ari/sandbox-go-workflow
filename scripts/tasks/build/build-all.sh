#!/usr/bin/env bash
# Compiles the binary for every release platform.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/build.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/build.sh"

# Builds the binary for every target from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  buildAll
}

main
