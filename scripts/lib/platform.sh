# shellcheck shell=bash
# Shared code for the platforms the binary is built for.
# A target is a platform written <goos>/<goarch>, for example linux/amd64.
# Sourced by the tasks, it sets no shell options and runs nothing.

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

  echo "$BIN_DIR/${target%/*}_${target#*/}/$BINARY_NAME"
}
