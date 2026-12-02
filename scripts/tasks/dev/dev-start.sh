#!/usr/bin/env bash
# Starts the devcontainer, building it when needed.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/devcontainer.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/devcontainer.sh"

# Starts the devcontainer of this workspace, building it when needed
function main() {
  start
}

main
