#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/devcontainer.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/devcontainer.sh"

# Prints the description of the task
function description() {
  echo "Starts the devcontainer, building it when needed."
}

# Starts the devcontainer of this workspace, building it when needed
function main() {
  start
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
