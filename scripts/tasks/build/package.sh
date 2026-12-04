#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/package.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/package.sh"

# Prints the description of the task
function description() {
  echo "Packages the binary of this platform into a release archive."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "RELEASE_VERSION  optional  the version in the archive name, dev when it is not set"
}

# Packages the binary of the platform the script runs on into an archive of the given version
function packageHost() {
  local version="$1" target

  target=$(hostTarget) || return
  packageTarget "$version" "$target"
}

# Packages the release for the host platform
function main() {
  setup
  packageHost "${RELEASE_VERSION:-dev}"
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
