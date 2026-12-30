#!/usr/bin/env bats

setup() {
  load ../../test_helper/common-setup
  load ../../test_helper/assertions

  _common_setup
  SCRIPT_FILE=tasks/build/build.sh
}

@test "will build binary for current platform" {
  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_file_count 1 "$WORKSPACE_DIR/bin"
}

@test "will fail when the build fails" {
  # Given
  export GO_BUILD_FAIL=1

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_failure
}
