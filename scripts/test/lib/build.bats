#!/usr/bin/env bats

setup() {
  load ../test_helper/common-setup
  load ../test_helper/assertions

  _common_setup
  SCRIPT_FILE="$SCRIPTS_DIR/lib/build.sh"
  source "$SCRIPT_FILE"
}

# gobuild

@test "will run go build with the expected build settings" {
  # When
  run gobuild darwin arm64 out/app

  # Then
  local go_env='GOOS=darwin GOARCH=arm64 CGO_ENABLED=0 GOFLAGS=-mod=readonly'
  local go_args='build -trimpath -buildvcs=false -ldflags -s\ -w -o out/app ./cmd'
  assert_success
  assert_equal "build $go_env cwd=$PWD args=$go_args" "$(cat "$TEST_TMP/go.log")"
}

# buildHost

@test "will build binary for current platform type" {
  # Given
  export FAKE_GOOS=darwin FAKE_GOARCH=arm64

  # When
  run buildHost

  # Then
  local expected_binary=bin/darwin-arm64/dummy
  assert_success
  assert_file_exists "$expected_binary"
  assert_file_count 1 bin
}

@test "will fail the build when current platform type can't be built" {
  # Given
  export GO_ENV_FAIL=1

  # When
  run buildHost

  # Then
  assert_failure
  assert_file_count 0 bin
}

# buildAll

@test "will build binary for every platform type" {
  # Given
  TARGETS=(linux/amd64 darwin/arm64)

  # When
  run buildAll

  # Then
  local expected_binaries=(bin/darwin-arm64/dummy bin/linux-amd64/dummy)
  assert_success
  assert_files_exist "${expected_binaries[@]}"
  assert_file_count 2 bin
}

@test "will fail the build at the first target that can't be built" {
  # Given
  TARGETS=(linux/amd64 darwin/arm64)
  export GO_BUILD_FAIL_FOR=linux/amd64

  # When
  run buildAll

  # Then
  assert_failure
  assert_file_count 0 bin
}
