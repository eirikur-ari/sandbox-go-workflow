#!/usr/bin/env bash
# Packages the binary of every release platform into one archive per platform.
# Names the archives for RELEASE_VERSION, or dev when it is not set.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/package.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/package.sh"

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

main
