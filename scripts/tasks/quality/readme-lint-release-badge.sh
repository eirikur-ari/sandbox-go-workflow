#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/readme-lint.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/readme-lint.sh"

# Prints the description of the task
function description() {
  echo "Fails when the release badge of the readme shows no accepted release version."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "RELEASE_VERSION  optional  the only version the release badge may show; without it the versions of the latest tag and of the changelog are accepted"
}

# Fails when the release badge of the readme shows none of the accepted release versions
function main() {
  releaseBadge
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
