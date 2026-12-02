#!/usr/bin/env bash
# Shows the status of the devcontainer.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/devcontainer.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/devcontainer.sh"

# Shows the id, status and image of the devcontainer
function main() {
  status
}

main
