#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/devcontainer.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/devcontainer.sh"

# Prints the description of the task
function description() {
  echo "Recreates the devcontainer from scratch."
}

# Recreates the devcontainer from scratch without using the build cache
function main() {
  rebuild
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
