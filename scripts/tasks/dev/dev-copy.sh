#!/usr/bin/env bash
# Copies a file, or the contents of a directory, into the running devcontainer.
# Takes the source and the destination as arguments or as SOURCE and DESTINATION.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/devcontainer.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/devcontainer.sh"

# Copies the source into the destination directory of the running devcontainer
function main() {
  copy "${1:-${SOURCE:-}}" "${2:-${DESTINATION:-}}"
}

main "$@"
