#!/usr/bin/env bats

load ../../helpers

# Creates an archive of a package at the given path, holding the binary with the given content, named dummy unless a name is given, a license and a readme
function make_package() {
  local archive="$1" text="$2" name="${3:-dummy}" content

  content="$(mktemp -d)"
  echo "$text" > "$content/$name"
  chmod +x "$content/$name"
  echo license > "$content/LICENSE"
  echo readme > "$content/README.md"
  mkdir -p "$(dirname "$archive")"
  tar -czf "$archive" -C "$content" -- "$name" LICENSE README.md
  rm -rf "${content:?}"
}

# Creates the archive of this platform with a binary the fake go accepts
function make_runnable_package() {
  make_package "$WORKSPACE_FOLDER/build/dist/dummy_1.2.3_${FAKE_GOOS:-linux}_${FAKE_GOARCH:-amd64}.tar.gz" "binary" "${1:-dummy}"
}

@test "runs the acceptance tests against the binary of the archive of this platform from the workspace" {
  make_runnable_package
  run_script tasks/quality/acceptance-test.sh
  [ "$status" -eq 0 ]
  grep -qx "test APP_BINARY=$WORKSPACE_FOLDER/bin/linux_amd64/dummy cwd=$WORKSPACE_FOLDER args=test -v -tags acceptance -run TestAcceptance -count=1 ./..." "$TEST_TMP/go.log"
}

@test "the archive is the one of the platform go reports" {
  make_package "$WORKSPACE_FOLDER/build/dist/dummy_1.2.3_linux_amd64.tar.gz" "linux binary"
  make_package "$WORKSPACE_FOLDER/build/dist/dummy_1.2.3_darwin_arm64.tar.gz" "darwin binary"
  FAKE_GOOS=darwin FAKE_GOARCH=arm64 run_script tasks/quality/acceptance-test.sh
  [ "$status" -eq 0 ]
  [ "$(cat "$WORKSPACE_FOLDER/bin/darwin_arm64/dummy")" = "darwin binary" ]
  [ ! -e "$WORKSPACE_FOLDER/bin/linux_amd64" ]
  grep -q "^test APP_BINARY=$WORKSPACE_FOLDER/bin/darwin_arm64/dummy " "$TEST_TMP/go.log"
}

@test "unpacks only the binary, not the other files of the archive" {
  make_runnable_package
  run_script tasks/quality/acceptance-test.sh
  [ "$status" -eq 0 ]
  [ "$(ls "$WORKSPACE_FOLDER/bin/linux_amd64")" = "dummy" ]
}

@test "replaces the binary that is there" {
  make_package "$WORKSPACE_FOLDER/build/dist/dummy_1.2.3_linux_amd64.tar.gz" "packaged binary"
  mkdir -p "$WORKSPACE_FOLDER/bin/linux_amd64"
  echo "built binary" > "$WORKSPACE_FOLDER/bin/linux_amd64/dummy"
  run_script tasks/quality/acceptance-test.sh
  [ "$status" -eq 0 ]
  [ "$(cat "$WORKSPACE_FOLDER/bin/linux_amd64/dummy")" = "packaged binary" ]
}

@test "follows BIN_DIR, BINARY_NAME and DIST_DIR" {
  make_package "$WORKSPACE_FOLDER/archives/tool_1.2.3_linux_amd64.tar.gz" "tool binary" tool
  make_package "$WORKSPACE_FOLDER/archives/dummy_1.2.3_linux_amd64.tar.gz" "other binary"
  BIN_DIR=out BINARY_NAME=tool DIST_DIR=archives run_script tasks/quality/acceptance-test.sh
  [ "$status" -eq 0 ]
  [ "$(cat "$WORKSPACE_FOLDER/out/linux_amd64/tool")" = "tool binary" ]
  [ ! -e "$WORKSPACE_FOLDER/out/linux_amd64/dummy" ]
}

@test "uses APP_BINARY without unpacking an archive when it is set" {
  echo binary > "$TEST_TMP/mybinary"
  chmod +x "$TEST_TMP/mybinary"
  APP_BINARY="$TEST_TMP/mybinary" run_script tasks/quality/acceptance-test.sh
  [ "$status" -eq 0 ]
  grep -q "^test APP_BINARY=$TEST_TMP/mybinary " "$TEST_TMP/go.log"
  [ ! -e "$WORKSPACE_FOLDER/bin" ]
}

@test "fails when APP_BINARY does not exist" {
  APP_BINARY="$TEST_TMP/missing" run_script tasks/quality/acceptance-test.sh
  [ "$status" -eq 1 ]
  [[ "$output" == *"the binary to test does not exist: $TEST_TMP/missing"* ]]
  [ ! -e "$TEST_TMP/go.log" ]
}

@test "fails when the acceptance tests fail" {
  make_runnable_package
  GO_TEST_FAIL=1 run_script tasks/quality/acceptance-test.sh
  [ "$status" -ne 0 ]
}

@test "fails when there is no archive for this platform" {
  make_package "$WORKSPACE_FOLDER/build/dist/dummy_1.2.3_darwin_arm64.tar.gz" "darwin binary"
  run_script tasks/quality/acceptance-test.sh
  [ "$status" -eq 1 ]
  [[ "$output" == *"expected exactly one linux/amd64 archive in build/dist, found: none"* ]]
  [ ! -e "$TEST_TMP/go.log" ]
}

@test "fails and unpacks nothing when there is more than one archive for this platform" {
  make_package "$WORKSPACE_FOLDER/build/dist/dummy_1.2.3_linux_amd64.tar.gz" "one"
  make_package "$WORKSPACE_FOLDER/build/dist/dummy_1.2.4_linux_amd64.tar.gz" "two"
  run_script tasks/quality/acceptance-test.sh
  [ "$status" -eq 1 ]
  [[ "$output" == *"expected exactly one linux/amd64 archive"* ]]
  [[ "$output" == *"dummy_1.2.3_linux_amd64.tar.gz"* && "$output" == *"dummy_1.2.4_linux_amd64.tar.gz"* ]]
  [ ! -e "$WORKSPACE_FOLDER/bin" ]
  [ ! -e "$TEST_TMP/go.log" ]
}

@test "fails when the distribution directory does not exist" {
  run_script tasks/quality/acceptance-test.sh
  [ "$status" -ne 0 ]
  [ ! -e "$TEST_TMP/go.log" ]
}

@test "fails and unpacks nothing when the platform cannot be determined" {
  make_runnable_package
  GO_ENV_FAIL=1 run_script tasks/quality/acceptance-test.sh
  [ "$status" -ne 0 ]
  [ ! -e "$WORKSPACE_FOLDER/bin" ]
}

@test "fails when the archive holds no binary" {
  local content
  content="$(mktemp -d)"
  echo license > "$content/LICENSE"
  mkdir -p "$WORKSPACE_FOLDER/build/dist"
  tar -czf "$WORKSPACE_FOLDER/build/dist/dummy_1.2.3_linux_amd64.tar.gz" -C "$content" LICENSE
  rm -rf "${content:?}"
  run_script tasks/quality/acceptance-test.sh
  [ "$status" -ne 0 ]
  [ ! -e "$TEST_TMP/go.log" ]
}
