#!/usr/bin/env bash
# Runs the acceptance tests against the binary of the release archive of this platform.
# Tests APP_BINARY instead when it is set.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../lib/acceptance.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib/acceptance.sh"

# Runs the acceptance tests from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  run
}

main
