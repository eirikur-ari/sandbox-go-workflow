#!/usr/bin/env bats

setup() {
  load ../../test_helper/common-setup
  load ../../test_helper/assertions

  _common_setup
  SCRIPT_FILE=tasks/build/licenses.sh

  # The fake go prints this directory as GOROOT
  mkdir -p "$TEST_TMP/goroot"
  cp "$SCRIPTS_DIR/test/fixtures/LICENSE" "$TEST_TMP/goroot/LICENSE"
}

# Prints the title lines of the given licenses file, the ones that start a license
_license_titles() {
  grep -E '^(Go standard library and runtime|github\.com/)' "$1"
}

@test "will write the Go license and the module licenses to THIRD_PARTY_LICENSES in the package directory" {
  # Given
  local banner file
  banner=$(printf '=%.0s' {1..64})
  file="$WORKSPACE_DIR/$PACKAGE_DIR/THIRD_PARTY_LICENSES"
  export FAKE_LICENSE_FILES="github.com/a/mod/LICENSE"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_equal "$(printf '%s\n' \
    "$banner" "Go standard library and runtime" "$banner" "" "Go license text" "" \
    "$banner" "github.com/a/mod/LICENSE" "$banner" "" "license text of github.com/a/mod/LICENSE")" "$(cat "$file")"
}

@test "will put the Go license first and the module licenses in byte order" {
  # Given
  # Z sorts before a in byte order and after it in most locales; no two paths differ only in case, as macOS filesystems are case-insensitive
  export FAKE_LICENSE_FILES="github.com/b/mod/LICENSE github.com/a/mod/LICENSE github.com/Z/mod/LICENSE"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_equal \
    "$(printf 'Go standard library and runtime\ngithub.com/Z/mod/LICENSE\ngithub.com/a/mod/LICENSE\ngithub.com/b/mod/LICENSE')" \
    "$(_license_titles "$WORKSPACE_DIR/$PACKAGE_DIR/THIRD_PARTY_LICENSES")"
}

@test "will accept license, notice and copying files" {
  # Given
  export FAKE_LICENSE_FILES="github.com/a/mod/LICENSE.md github.com/a/mod/NOTICE github.com/b/mod/COPYING.txt"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_equal \
    "$(printf 'Go standard library and runtime\ngithub.com/a/mod/LICENSE.md\ngithub.com/a/mod/NOTICE\ngithub.com/b/mod/COPYING.txt')" \
    "$(_license_titles "$WORKSPACE_DIR/$PACKAGE_DIR/THIRD_PARTY_LICENSES")"
}

@test "will save the licenses next to the package directory, with go-licenses at a fixed version" {
  # Given
  export FAKE_LICENSE_FILES="github.com/a/mod/LICENSE"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_contains "cwd=$WORKSPACE_DIR args=run github.com/google/go-licenses/v2@v2.0.1 save " "$(cat "$TEST_TMP/go.log")"
  assert_contains "--force --save_path=$BUILD_DIR/licenses" "$(cat "$TEST_TMP/go.log")"
  assert_file_exists "$WORKSPACE_DIR/$BUILD_DIR/licenses/github.com/a/mod/LICENSE"
}

@test "will follow PACKAGE_DIR" {
  # Given
  export PACKAGE_DIR=out/pkg FAKE_LICENSE_FILES="github.com/a/mod/LICENSE"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_file_exists "$WORKSPACE_DIR/out/pkg/THIRD_PARTY_LICENSES"
  assert_contains "--save_path=out/licenses" "$(cat "$TEST_TMP/go.log")"
}

@test "will fail and write nothing when go-licenses saves a file that is not a license" {
  # Given
  export FAKE_LICENSE_FILES="github.com/a/mod/LICENSE github.com/a/mod/README.md"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_failure
  assert_contains "go-licenses saved files that are not licenses" "$output"
  assert_contains "./github.com/a/mod/README.md" "$output"
  assert_file_not_exists "$WORKSPACE_DIR/$PACKAGE_DIR/THIRD_PARTY_LICENSES"
}

@test "will succeed and write nothing when there are no third-party licenses" {
  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_contains "no third-party licenses found, nothing to write" "$output"
  assert_file_not_exists "$WORKSPACE_DIR/$PACKAGE_DIR/THIRD_PARTY_LICENSES"
}

@test "will fail when go-licenses fails" {
  # Given
  export GO_RUN_FAIL=1 FAKE_LICENSE_FILES="github.com/a/mod/LICENSE"

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_failure
  assert_file_not_exists "$WORKSPACE_DIR/$PACKAGE_DIR/THIRD_PARTY_LICENSES"
}
