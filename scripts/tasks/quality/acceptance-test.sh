#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/platform.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/platform.sh"

# Prints the description of the task
function description() {
  echo "Runs the acceptance tests against the binary of the release archive of this platform."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "APP_BINARY  optional  the binary to test, instead of the one in the release archive of this platform"
}

# Prints the only archive of the given target in DIST_DIR, failing when there is not exactly one
function findArchive() {
  local target="$1" archives

  archives=$(find "$DIST_DIR" -maxdepth 1 -name "${BINARY_NAME}_*_${target%/*}_${target#*/}.tar.gz")
  if [[ -z "$archives" || "$archives" == *$'\n'* ]]; then
    printf '%s\n' "expected exactly one $target archive in $DIST_DIR, found: ${archives:-none}" >&2
    exit 1
  fi
  echo "$archives"
}

# Extracts the binary from the archive of this platform, replacing the one that is there
function extractBinary() {
  local archive target directory

  target=$(hostTarget) || return
  archive=$(findArchive "$target") || return
  directory=$(dirname "$(binaryPath "$target")")
  mkdir -p "$directory"
  tar -xzf "$archive" -C "$directory" "$BINARY_NAME"
}

# Prints the binary to test, which is APP_BINARY or else the one extracted from the archive of this platform
function binaryUnderTest() {
  local target

  if [[ -n "${APP_BINARY:-}" ]]; then
    echo "$APP_BINARY"
    return
  fi
  extractBinary || return
  target=$(hostTarget) || return
  echo "$WORKSPACE_FOLDER/$(binaryPath "$target")"
}

# Runs the acceptance tests against the binary to test, failing when it does not exist
function run() {
  local binary

  binary=$(binaryUnderTest) || return
  if [[ ! -x "$binary" ]]; then
    printf '%s\n' "the binary to test does not exist: $binary" >&2
    exit 1
  fi
  APP_BINARY="$binary" go test -v -tags acceptance -run TestAcceptance -count=1 ./...
}

# Runs the acceptance tests from the workspace
function main() {
  cd "$WORKSPACE_FOLDER"
  run
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
