#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/devcontainer.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/devcontainer.sh"

# Prints the description of the task
function description() {
  echo "Opens a shell in the devcontainer."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "DC_SHELL  optional  the shell to open, zsh when it is not set"
}

# Opens a shell in the devcontainer, DC_SHELL selects the shell and defaults to zsh
function main() {
  shell
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
