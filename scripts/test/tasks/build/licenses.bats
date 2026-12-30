#!/usr/bin/env bats

setup() {
  load ../../test_helper/common-setup
  load ../../test_helper/assertions

  _common_setup
  SCRIPT_FILE=tasks/build/licenses.sh
  THIRD_PARTY_LICENSES="$WORKSPACE_DIR/$PACKAGE_DIR/THIRD_PARTY_LICENSES"

  # The fake go prints this directory as GOROOT
  mkdir -p "$TEST_TMP/goroot"
  cp "$FIXTURES/LICENSE" "$TEST_TMP/goroot/LICENSE"
}

_seed_third_party_license_file() {
  local path="$1"

  mkdir -p "$TEST_TMP/go-licenses/$(dirname "$path")"
  echo "third party license text of $path" > "$TEST_TMP/go-licenses/$path"
}

@test "will write the Go license and the third party licenses to one file" {
  # Given
  local expected_licenses actual_licenses
  expected_licenses=$(cat "$FIXTURES/THIRD_PARTY_LICENSES")
  _seed_third_party_license_file github.com/a/mod/LICENSE

  # When
  run_script "$SCRIPT_FILE"

  # Then
  actual_licenses=$(cat "$THIRD_PARTY_LICENSES")
  assert_success
  assert_equal "$expected_licenses" "$actual_licenses"
}

@test "will put the third party licenses in byte order" {
  # Given
  local actual_licenses
  _seed_third_party_license_file github.com/b/mod/LICENSE
  _seed_third_party_license_file github.com/a/mod/LICENSE
  _seed_third_party_license_file github.com/Z/mod/LICENSE

  # When
  run_script "$SCRIPT_FILE"

  # Then
  actual_licenses=$(cat "$THIRD_PARTY_LICENSES")
  assert_success
  assert_contains_in_order "$actual_licenses" github.com/Z/mod/LICENSE github.com/a/mod/LICENSE github.com/b/mod/LICENSE
}

@test "will accept license, notice and copying files" {
  # Given
  local actual_licenses
  _seed_third_party_license_file github.com/a/mod/LICENSE.md
  _seed_third_party_license_file github.com/a/mod/NOTICE
  _seed_third_party_license_file github.com/b/mod/COPYING.txt

  # When
  run_script "$SCRIPT_FILE"

  # Then
  actual_licenses=$(cat "$THIRD_PARTY_LICENSES")
  assert_success
  assert_contains "github.com/a/mod/LICENSE.md" "$actual_licenses"
  assert_contains "github.com/a/mod/NOTICE" "$actual_licenses"
  assert_contains "github.com/b/mod/COPYING.txt" "$actual_licenses"
}

@test "will run go-licenses at a fixed version" {
  # Given
  local go_log

  # When
  run_script "$SCRIPT_FILE"

  # Then
  go_log=$(cat "$TEST_TMP/go.log")
  assert_success
  assert_contains "args=run github.com/google/go-licenses/v2@v2.0.1 save " "$go_log"
}

@test "will follow the configured package directory" {
  # Given
  export PACKAGE_DIR=package/stuff
  _seed_third_party_license_file github.com/a/mod/LICENSE

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_file_exists "$WORKSPACE_DIR/package/stuff/THIRD_PARTY_LICENSES"
}

@test "will fail and write nothing when go-licenses saves a file that is not a license" {
  # Given
  _seed_third_party_license_file github.com/a/mod/LICENSE
  _seed_third_party_license_file github.com/a/mod/README.md

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_equal 1 "$status"
  assert_contains "go-licenses saved files that are not licenses" "$output"
  assert_contains "./github.com/a/mod/README.md" "$output"
  assert_file_not_exists "$THIRD_PARTY_LICENSES"
}

@test "will succeed and write nothing when there are no third party licenses" {
  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_success
  assert_contains "no third-party licenses found, nothing to write" "$output"
  assert_file_not_exists "$THIRD_PARTY_LICENSES"
}

@test "will fail when go-licenses fails" {
  # Given
  export GO_RUN_FAIL=1

  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_failure
  assert_file_not_exists "$THIRD_PARTY_LICENSES"
}
