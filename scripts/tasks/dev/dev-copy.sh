#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/devcontainer.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/devcontainer.sh"

# Prints the description of the task
function description() {
  echo "Copies a file, or the contents of a directory, into the running devcontainer."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "<source>       required  the file or directory to copy; SOURCE is used when there is no argument"
  echo "<destination>  optional  the directory in the devcontainer; DESTINATION is used when there is no argument"
}

# Copies the source into the destination directory of the running devcontainer
function main() {
  copy "${1:-${SOURCE:-}}" "${2:-${DESTINATION:-}}"
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main "$@"
