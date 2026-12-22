#!/usr/bin/env bats

setup() {
  load ../test_helper/common-setup
  load ../test_helper/assertions

  _common_setup
  SCRIPT_FILE="$SCRIPTS_DIR/lib/package.sh"
  source "$SCRIPT_FILE"
}

# Writes the files that are shipped with the binary, and a binary for the given target
_seed_workspace() {
  local target="${1:-linux/amd64}"

  echo license > "$WORKSPACE_DIR/LICENSE"
  echo readme > "$WORKSPACE_DIR/README.md"
  echo changelog > "$WORKSPACE_DIR/CHANGELOG.md"
  mkdir -p "$WORKSPACE_DIR/$(dirname "$(binaryPath "$target")")"
  echo "binary $target" > "$WORKSPACE_DIR/$(binaryPath "$target")"
}

# Prints the sorted names of the files in the given archive
_archive_files() {
  tar -tzf "$1" | grep -v '/$' | LC_ALL=C sort
}

# setup

@test "will keep existing archives" {
  # Given
  mkdir -p "$WORKSPACE_DIR/$DIST_DIR"
  echo archive > "$WORKSPACE_DIR/$DIST_DIR/old.tar.gz"

  # When
  setup

  # Then
  assert_file_exists "$WORKSPACE_DIR/$DIST_DIR/old.tar.gz"
}

# archivePath

@test "will name the archive after the binary, version and platform" {
  # When
  run archivePath 1.2.3 darwin arm64

  # Then
  assert_equal "$WORKSPACE_DIR/build/dist/dummy-1.2.3-darwin-arm64.tar.gz" "$output"
}

@test "will use the overridden binary name and directory" {
  # Given
  BINARY_NAME=tool DIST_DIR=archives

  # When
  run archivePath dev linux amd64

  # Then
  assert_equal "$WORKSPACE_DIR/archives/tool-dev-linux-amd64.tar.gz" "$output"
}

# stagePackage

@test "will gather the binary and its files" {
  # Given
  _seed_workspace
  cd "$WORKSPACE_DIR"

  # When
  run stagePackage "$(binaryPath linux/amd64)"

  # Then
  assert_success
  assert_files_exist "$PACKAGE_DIR/dummy" "$PACKAGE_DIR/LICENSE" "$PACKAGE_DIR/README.md" "$PACKAGE_DIR/CHANGELOG.md"
}

@test "will fail when a file to ship is missing" {
  # Given
  _seed_workspace
  rm "$WORKSPACE_DIR/CHANGELOG.md"
  cd "$WORKSPACE_DIR"

  # When
  run stagePackage "$(binaryPath linux/amd64)"

  # Then
  assert_failure
}

@test "will fail when the binary is missing" {
  # Given
  _seed_workspace
  rm "$WORKSPACE_DIR/$(binaryPath linux/amd64)"
  cd "$WORKSPACE_DIR"

  # When
  run stagePackage "$(binaryPath linux/amd64)"

  # Then
  assert_failure
}

# createArchive

@test "will archive the gathered files" {
  # Given
  mkdir -p "$WORKSPACE_DIR/$PACKAGE_DIR"
  echo one > "$WORKSPACE_DIR/$PACKAGE_DIR/one"
  echo two > "$WORKSPACE_DIR/$PACKAGE_DIR/two"
  cd "$WORKSPACE_DIR"

  # When
  run createArchive "$BATS_TEST_TMPDIR/out.tar.gz"

  # Then
  assert_success
  assert_equal "$(printf 'one\ntwo')" "$(_archive_files "$BATS_TEST_TMPDIR/out.tar.gz")"
}

# packageTarget

@test "will package the binary of the target" {
  # Given
  _seed_workspace darwin/arm64
  setup

  # When
  run packageTarget 1.2.3 darwin/arm64

  # Then
  local archive="$WORKSPACE_DIR/$DIST_DIR/dummy-1.2.3-darwin-arm64.tar.gz"
  assert_success
  assert_file_exists "$archive"
  assert_equal "binary darwin/arm64" "$(tar -xzOf "$archive" dummy)"
}

@test "will only archive the binary and its files" {
  # Given
  _seed_workspace
  setup

  # When
  run packageTarget dev linux/amd64

  # Then
  local files
  files=$(_archive_files "$WORKSPACE_DIR/$DIST_DIR/dummy-dev-linux-amd64.tar.gz")
  assert_success
  assert_equal "$(printf 'CHANGELOG.md\nLICENSE\nREADME.md\ndummy')" "$files"
}
