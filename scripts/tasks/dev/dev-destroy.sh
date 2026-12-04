#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/devcontainer.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/devcontainer.sh"

# Prints the description of the task
function description() {
  echo "Removes the devcontainer and its image."
}

# Removes the devcontainer and the image it was built from
function main() {
  destroy
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
