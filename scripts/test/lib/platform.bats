#!/usr/bin/env bats

setup() {
  load ../test_helper/common-setup
  load ../test_helper/assertions

  _common_setup
  SCRIPT_FILE="$SCRIPTS_DIR/lib/platform.sh"
  source "$SCRIPT_FILE"
}

@test "will resolve os and arch from go environment variables" {
  # Given
  export FAKE_GOOS=darwin FAKE_GOARCH=arm64

  # When
  run hostTarget

  # Then
  assert_success
  assert_equal "darwin/arm64" "$output"
}

@test "will fail when the go command execution fails" {
  # Given
  export GO_ENV_FAIL=1

  # When
  run hostTarget

  # Then
  assert_failure
  assert_equal "" "$output"
}

@test "will place the target's binary to the bin directory under a <os>-<arch> named sub directory" {
  # When
  run binaryPath linux/arm64

  # Then
  assert_equal "bin/linux-arm64/dummy" "$output"
}

@test "will be able to overrite the default binary path" {
  # Given
  BIN_DIR=test-bin BINARY_NAME=testapp

  # When
  run binaryPath linux/arm64

  # Then
  assert_equal "test-bin/linux-arm64/testapp" "$output"
}
