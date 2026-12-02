#!/usr/bin/env bash
# Packages the binary of this platform into a release archive.
# Names the archive for RELEASE_VERSION, or dev when it is not set.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/package.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/package.sh"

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

main
