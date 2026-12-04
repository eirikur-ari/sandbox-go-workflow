#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/devcontainer.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/devcontainer.sh"

# Prints the description of the task
function description() {
  echo "Shows the status of the devcontainer."
}

# Shows the id, status and image of the devcontainer
function main() {
  status
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
