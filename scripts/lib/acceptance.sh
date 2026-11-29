# shellcheck shell=bash
# Functions of the acceptance-test task.
# Sourced by the tasks, it sets no shell options and runs nothing.

# shellcheck source-path=SCRIPTDIR source=archive.sh
source "$(dirname "${BASH_SOURCE[0]}")/archive.sh"

# Prints the path of the binary to test, which is APP_BINARY or else the one extracted from the archive of this platform
function binaryUnderTest() {
  local target

  if [[ -n "${APP_BINARY:-}" ]]; then
    echo "$APP_BINARY"
    return
  fi
  extract || return
  target=$(hostTarget) || return
  echo "$WORKSPACE_FOLDER/$(binaryPath "$target")"
}

# Runs the acceptance tests against the binary under test, failing when it does not exist
function run() {
  local binary

  binary=$(binaryUnderTest) || return
  if [[ ! -x "$binary" ]]; then
    echo "the binary to test does not exist: $binary" >&2
    exit 1
  fi
  APP_BINARY="$binary" go test -v -tags acceptance -run TestAcceptance -count=1 ./...
}
