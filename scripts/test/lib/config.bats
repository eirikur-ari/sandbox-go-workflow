#!/usr/bin/env bats

setup() {
  load ../test_helper/base
  load ../test_helper/assertions

  _clear_config
  SCRIPT_FILE="$SCRIPTS_DIR/lib/config.sh"
}

@test "will use default config" {
  # Given
  unset WORKSPACE_DIR

  # When
  source "$SCRIPT_FILE"

  # Then
  assert_equal "$(cd "$SCRIPTS_DIR/.." && pwd)" "$WORKSPACE_DIR"
  assert_equal "dummy" "$BINARY_NAME"
  assert_equal "build" "$BUILD_DIR"
  assert_equal "bin" "$BIN_DIR"
  assert_equal "build/dist" "$DIST_DIR"
  assert_equal "build/package" "$PACKAGE_DIR"
  assert_equal "linux/amd64 linux/arm64 darwin/amd64 darwin/arm64" "${TARGETS[*]}"
}

@test "each value is overridden by the environment variable of the same name" {
  # Given
  WORKSPACE_DIR=/some/workspace BINARY_NAME=other BUILD_DIR=stuff BIN_DIR=binaries DIST_DIR=archives PACKAGE_DIR=staging

  # When
  source "$SCRIPT_FILE"

  # Then
  assert_equal "/some/workspace" "$WORKSPACE_DIR"
  assert_equal "other" "$BINARY_NAME"
  assert_equal "stuff" "$BUILD_DIR"
  assert_equal "binaries" "$BIN_DIR"
  assert_equal "archives" "$DIST_DIR"
  assert_equal "staging" "$PACKAGE_DIR"
}

@test "distribution and package directories, follow an overridden build directory" {
  # Given
  BUILD_DIR=stuff

  # When
  source "$SCRIPT_FILE"

  # Then
  assert_equal "stuff/dist" "$DIST_DIR"
  assert_equal "stuff/package" "$PACKAGE_DIR"
}

@test "can be sourced under strict mode" {
  # Given
  unset WORKSPACE_DIR

  # When
  ( set -euo pipefail; source "$SCRIPT_FILE" )
}
