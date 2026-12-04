#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/env.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/env.sh"

# Prints the description of the task
function description() {
  echo "Fails when the changelog has no release notes for RELEASE_VERSION."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "RELEASE_VERSION  required  the version the changelog must have release notes for"
}

# Fails when the changelog has no release notes for the release version
function verifyReleaseNotes() {
  requireEnv RELEASE_VERSION
  bash scripts/task.sh release-notes-content > /dev/null
}

# Checks the release notes of the release version
function main() {
  verifyReleaseNotes
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
