#!/usr/bin/env bash
# Compiles the binary for this platform.
# Stamps RELEASE_VERSION into the binary when it is set.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/build.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/build.sh"

# Builds the binary for the host platform from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  buildHost
}

main
