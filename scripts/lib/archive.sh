# shellcheck shell=bash
# Functions of the release archive convention that the package and acceptance-test tasks share.
# An archive is named <BINARY_NAME>_<version>_<goos>_<goarch>.tar.gz, is written to DIST_DIR, and holds the binary at its top level.
# Sourced by the tasks, it sets no shell options and runs nothing.

# shellcheck source-path=SCRIPTDIR source=platform.sh
source "$(dirname "${BASH_SOURCE[0]}")/platform.sh"

# Prints the path of the archive for the given version, os and architecture
function archivePath() {
  local version="$1" goos="$2" goarch="$3"
  echo "$WORKSPACE_FOLDER/$DIST_DIR/${BINARY_NAME}_${version}_${goos}_${goarch}.tar.gz"
}

# Prints the path of the only archive in DIST_DIR for the given target, whatever its version, and fails when there is not exactly one
function findArchive() {
  local target="$1" archives

  archives=$(find "$DIST_DIR" -maxdepth 1 -name "${BINARY_NAME}_*_${target%/*}_${target#*/}.tar.gz")
  if [[ -z "$archives" || "$archives" == *$'\n'* ]]; then
    echo "expected exactly one $target archive in $DIST_DIR, found: ${archives:-none}" >&2
    exit 1
  fi
  echo "$archives"
}

# Extracts the binary from the archive of the platform the script runs on into BIN_DIR/<goos>_<goarch>/, replacing the one that is there
function extract() {
  local archive target directory

  target=$(hostTarget) || return
  archive=$(findArchive "$target") || return
  directory=$(dirname "$(binaryPath "$target")")
  mkdir -p "$directory"
  tar -xzf "$archive" -C "$directory" "$BINARY_NAME"
}
