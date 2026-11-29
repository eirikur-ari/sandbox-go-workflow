#!/usr/bin/env bash
# Runs the acceptance tests against the binary of the release archive of the platform it runs on.
# APP_BINARY is the binary the tests run against instead, when it is set.
# WORKSPACE_FOLDER, BIN_DIR, BINARY_NAME and DIST_DIR default as set in lib/config.sh and can be set in the environment.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../lib/acceptance.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib/acceptance.sh"

# Runs the acceptance tests from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  run
}

main
