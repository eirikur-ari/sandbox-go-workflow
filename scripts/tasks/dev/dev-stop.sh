#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/devcontainer.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/devcontainer.sh"

# Prints the description of the task
function description() {
  echo "Stops the devcontainer."
}

# Stops the running devcontainer
function main() {
  stop
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
