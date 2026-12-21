# shellcheck shell=bash

# shellcheck source-path=SCRIPTDIR source=config.sh
source "$(dirname "${BASH_SOURCE[0]}")/config.sh"

# Prints the target of this platform
function hostTarget() {
  local goos goarch

  goos=$(go env GOOS) || return
  goarch=$(go env GOARCH) || return
  echo "$goos/$goarch"
}

# Prints the path of the binary of the given target
function binaryPath() {
  local target="$1"

  echo "$BIN_DIR/${target%/*}-${target#*/}/$BINARY_NAME"
}
