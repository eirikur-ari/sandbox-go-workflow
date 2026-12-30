#!/usr/bin/env bats

setup() {
  load ../../test_helper/common-setup
  load ../../test_helper/assertions

  _common_setup
  SCRIPT_FILE=tasks/build/package.sh

  _seed_dummy_packaged_files
}

@test "will package the binary of the current platform" {
  # Given
  export FAKE_GOOS=darwin FAKE_GOARCH=arm64
  _seed_dummy_binaries

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_file_exists "$WORKSPACE_DIR/$DIST_DIR/dummy-dev-darwin-arm64.tar.gz"
  assert_file_count 1 "$WORKSPACE_DIR/$DIST_DIR"
}

@test "will name the archive after the release version" {
  # Given
  export RELEASE_VERSION=1.2.3
  _seed_dummy_binaries

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_file_exists "$WORKSPACE_DIR/$DIST_DIR/dummy-1.2.3-linux-amd64.tar.gz"
}

@test "will fail when the binary is missing" {
  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_failure
  assert_file_count 0 "$WORKSPACE_DIR/$DIST_DIR"
}

@test "will fail when the platform can't be determined" {
  # Given
  export GO_ENV_FAIL=1
  _seed_dummy_binaries

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_failure
  assert_file_count 0 "$WORKSPACE_DIR/$DIST_DIR"
}
