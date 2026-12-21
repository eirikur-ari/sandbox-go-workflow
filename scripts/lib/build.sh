# shellcheck shell=bash

# shellcheck source-path=SCRIPTDIR source=platform.sh
source "$(dirname "${BASH_SOURCE[0]}")/platform.sh"

function gobuild() {
  local goos="$1" goarch="$2" output="$3"

  CGO_ENABLED=0 GOOS="$goos" GOARCH="$goarch" GOFLAGS=-mod=readonly \
    go build -trimpath -buildvcs=false -ldflags "-s -w" -o "$output" ./cmd
}

# Builds the binary for the given target
function buildTarget() {
  local target="$1"

  printf '%s\n' "Building $target"
  gobuild "${target%/*}" "${target#*/}" "$(binaryPath "$target")"
}


# Builds the binary for the platform the script runs on
function buildHost() {
  local target

  target=$(hostTarget) || return
  buildTarget "$target"
}

# Builds the binary for every target
function buildAll() {
  local target

  for target in "${TARGETS[@]}"; do
    buildTarget "$target" || return
  done
}
