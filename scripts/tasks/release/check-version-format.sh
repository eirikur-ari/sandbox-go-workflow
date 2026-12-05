#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/env.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/env.sh"

# Prints the description of the task
function description() {
  echo "Fails unless RELEASE_VERSION is MAJOR.MINOR.PATCH."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "RELEASE_VERSION  required  the version, which must be MAJOR.MINOR.PATCH"
}

# Fails unless the release version is MAJOR.MINOR.PATCH
function verifyVersionFormat() {
  requireEnv RELEASE_VERSION
  if [[ ! "$RELEASE_VERSION" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    printf '%s\n' "version '$RELEASE_VERSION' is not MAJOR.MINOR.PATCH"
    exit 1
  fi
}

# Checks the format of the release version
function main() {
  verifyVersionFormat
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
