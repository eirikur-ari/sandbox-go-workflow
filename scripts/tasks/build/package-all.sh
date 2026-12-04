#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/package.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/package.sh"

# Prints the description of the task
function description() {
  echo "Packages the binary of every release platform into one archive per platform."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "RELEASE_VERSION  optional  the version in the archive names, dev when it is not set"
}

# Packages the binary and its accompanying files into an archive of the given version for every target
function packageAll() {
  local version="$1" target

  for target in "${TARGETS[@]}"; do
    packageTarget "$version" "$target"
  done
}

# Packages the release for every target
function main() {
  setup
  packageAll "${RELEASE_VERSION:-dev}"
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
