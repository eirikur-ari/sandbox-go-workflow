#!/usr/bin/env bash
# Stops the devcontainer.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/devcontainer.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/devcontainer.sh"

# Stops the running devcontainer
function main() {
  stop
}

main
