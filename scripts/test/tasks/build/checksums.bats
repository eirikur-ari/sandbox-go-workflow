#!/usr/bin/env bats

setup() {
  load ../../test_helper/common-setup
  load ../../test_helper/assertions

  _common_setup
  SCRIPT_FILE=tasks/build/checksums.sh
}

@test "will write the checksums file next to the archives" {
  # Given
  mkdir -p "$WORKSPACE_DIR/$DIST_DIR"
  echo one > "$WORKSPACE_DIR/$DIST_DIR/a.tar.gz"
  echo two > "$WORKSPACE_DIR/$DIST_DIR/b.tar.gz"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_file_exists "$WORKSPACE_DIR/$DIST_DIR/checksums.txt"
}

@test "will list every archive in the checksums file" {
  # Given
  mkdir -p "$WORKSPACE_DIR/$DIST_DIR"
  echo one > "$WORKSPACE_DIR/$DIST_DIR/a.tar.gz"
  echo two > "$WORKSPACE_DIR/$DIST_DIR/b.tar.gz"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_equal 2 "$(wc -l < "$WORKSPACE_DIR/$DIST_DIR/checksums.txt" | tr -d ' ')"
}

@test "will write a correct checksum for every archive" {
  # Given
  mkdir -p "$WORKSPACE_DIR/$DIST_DIR"
  echo one > "$WORKSPACE_DIR/$DIST_DIR/a.tar.gz"
  echo two > "$WORKSPACE_DIR/$DIST_DIR/b.tar.gz"

  # When
  run_script "$SCRIPT_FILE"
  cd "$WORKSPACE_DIR/$DIST_DIR"
  run sha256sum --check --quiet checksums.txt

  # Then
  assert_success
}

@test "will fail when there are no archives" {
  # Given
  mkdir -p "$WORKSPACE_DIR/$DIST_DIR"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_failure
}

@test "will fail when there is no distribution directory" {
  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_failure
}
