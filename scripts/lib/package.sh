# shellcheck shell=bash
# Functions of packaging the release.
# Sourced by the tasks, it sets no shell options and runs nothing.

# shellcheck source-path=SCRIPTDIR source=archive.sh
source "$(dirname "${BASH_SOURCE[0]}")/archive.sh"

# Moves to the workspace and creates the output directory
function setup() {
  cd "$WORKSPACE_FOLDER" || return 1
  mkdir -p "$DIST_DIR"
}

# Gathers the given binary and the files shipped with it in the package directory
function stagePackage() {
  local binary="$1"

  mkdir -p "$PACKAGE_DIR/docs"
  cp "$binary" LICENSE README.md CHANGELOG.md "$PACKAGE_DIR/"
  #cp -R docs/images "$PACKAGE_DIR/docs/"
}

# Archives the content of the package directory into the given archive path
function createArchive() {
  local archive="$1"

  (
    cd "$PACKAGE_DIR" || exit 1
    # The tar of macOS adds its extended attributes to the archive as extra ._ files unless COPYFILE_DISABLE is set
    if [[ "$(uname)" == "Darwin" ]]; then
      COPYFILE_DISABLE=1 tar --no-xattrs --exclude .DS_Store -czf "$archive" -- *
    else
      tar -czf "$archive" -- *
    fi
  )
}

# Packages the binary of the given target into the archive of the given version
function packageTarget() {
  local version="$1" target="$2"

  stagePackage "$(binaryPath "$target")"
  createArchive "$(archivePath "$version" "${target%/*}" "${target#*/}")"
}
