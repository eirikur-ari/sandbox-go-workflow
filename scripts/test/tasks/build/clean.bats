#!/usr/bin/env bats

setup() {
  load ../../test_helper/common-setup
  load ../../test_helper/assertions

  _common_setup
  SCRIPT_FILE=tasks/build/clean.sh
}

@test "will remove the bin directory" {
  # Given
  mkdir -p "$WORKSPACE_DIR/bin"
  echo binary > "$WORKSPACE_DIR/bin/dummy"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_dir_not_exists "$WORKSPACE_DIR/bin"
}

@test "will remove the build directory" {
  # Given
  mkdir -p "$WORKSPACE_DIR/build/dist"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_dir_not_exists "$WORKSPACE_DIR/build"
}

@test "will keep everything else in the workspace after clean up" {
  # Given
  mkdir -p "$WORKSPACE_DIR/bin" "$WORKSPACE_DIR/build/dist" "$WORKSPACE_DIR/src"
  echo keep > "$WORKSPACE_DIR/keep.txt"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_file_exists "$WORKSPACE_DIR/keep.txt"
  assert_dir_exists "$WORKSPACE_DIR/src"
}

@test "will remove a bin that is a link" {
  # Given
  mkdir -p "$TEST_TMP/target"
  ln -s "$TEST_TMP/target" "$WORKSPACE_DIR/bin"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_dir_not_exists "$WORKSPACE_DIR/bin"
}

@test "will keep what a bin link points to" {
  # Given
  mkdir -p "$TEST_TMP/target"
  echo keep > "$TEST_TMP/target/file"
  ln -s "$TEST_TMP/target" "$WORKSPACE_DIR/bin"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_file_exists "$TEST_TMP/target/file"
}

@test "will succeed when there is nothing to remove" {
  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
}
