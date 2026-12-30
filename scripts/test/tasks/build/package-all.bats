#!/usr/bin/env bats

setup() {
  load ../../test_helper/common-setup
  load ../../test_helper/assertions

  _common_setup
  SCRIPT_FILE=tasks/build/package-all.sh

  _seed_dummy_packaged_files
}

@test "will package the binary of every platform" {
  # Given
  _seed_dummy_binaries

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_files_exist \
    "$WORKSPACE_DIR/$DIST_DIR/dummy-dev-linux-amd64.tar.gz" \
    "$WORKSPACE_DIR/$DIST_DIR/dummy-dev-linux-arm64.tar.gz" \
    "$WORKSPACE_DIR/$DIST_DIR/dummy-dev-darwin-amd64.tar.gz" \
    "$WORKSPACE_DIR/$DIST_DIR/dummy-dev-darwin-arm64.tar.gz"
  assert_file_count 4 "$WORKSPACE_DIR/$DIST_DIR"
}

@test "will name the archives after the release version" {
  # Given
  export RELEASE_VERSION=1.2.3
  _seed_dummy_binaries

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_files_exist \
    "$WORKSPACE_DIR/$DIST_DIR/dummy-1.2.3-linux-amd64.tar.gz" \
    "$WORKSPACE_DIR/$DIST_DIR/dummy-1.2.3-linux-arm64.tar.gz" \
    "$WORKSPACE_DIR/$DIST_DIR/dummy-1.2.3-darwin-amd64.tar.gz" \
    "$WORKSPACE_DIR/$DIST_DIR/dummy-1.2.3-darwin-arm64.tar.gz"
}

@test "will fail when a binary is missing" {
  # Given
  _seed_dummy_binaries
  rm "$WORKSPACE_DIR/$BIN_DIR/darwin-arm64/$BINARY_NAME"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_failure
  assert_contains "darwin-arm64" "$output"
  assert_files_exist \
    "$WORKSPACE_DIR/$DIST_DIR/dummy-dev-linux-amd64.tar.gz" \
    "$WORKSPACE_DIR/$DIST_DIR/dummy-dev-linux-arm64.tar.gz" \
    "$WORKSPACE_DIR/$DIST_DIR/dummy-dev-darwin-amd64.tar.gz"
  assert_file_not_exists "$WORKSPACE_DIR/$DIST_DIR/dummy-dev-darwin-arm64.tar.gz"
}
