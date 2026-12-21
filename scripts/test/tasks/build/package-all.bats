#!/usr/bin/env bats

load ../../helpers

# Creates the files package-all.sh gathers in the workspace, and a binary for every target holding the platform it is for
function seed_workspace() {
  local target dir="${1:-bin}" name="${2:-dummy}"

  echo license > "$WORKSPACE_DIR/LICENSE"
  echo readme > "$WORKSPACE_DIR/README.md"
  echo changelog > "$WORKSPACE_DIR/CHANGELOG.md"
  for target in "${TARGET_PLATFORMS[@]}"; do
    mkdir -p "$WORKSPACE_DIR/$dir/${target%/*}-${target#*/}"
    echo "binary $target" > "$WORKSPACE_DIR/$dir/${target%/*}-${target#*/}/$name"
  done
}

@test "archives every target, named dev when RELEASE_VERSION is not set" {
  seed_workspace
  run_script tasks/build/package-all.sh
  [ "$status" -eq 0 ]
  local target
  for target in "${TARGET_PLATFORMS[@]}"; do
    [ -f "$WORKSPACE_DIR/build/dist/dummy-dev-${target%/*}-${target#*/}.tar.gz" ]
  done
}

@test "archives are named for RELEASE_VERSION" {
  seed_workspace
  RELEASE_VERSION=1.2.3 run_script tasks/build/package-all.sh
  [ "$status" -eq 0 ]
  [ -f "$WORKSPACE_DIR/build/dist/dummy-1.2.3-linux-amd64.tar.gz" ]
  [ -f "$WORKSPACE_DIR/build/dist/dummy-1.2.3-darwin-arm64.tar.gz" ]
  [ ! -e "$WORKSPACE_DIR/build/dist/dummy-dev-linux-amd64.tar.gz" ]
}

@test "an archive holds the binary, license, readme and changelog" {
  seed_workspace
  run_script tasks/build/package-all.sh
  [ "$status" -eq 0 ]
  local entries
  entries=$(tar -tzf "$WORKSPACE_DIR/build/dist/dummy-dev-linux-amd64.tar.gz")
  local entry
  for entry in dummy LICENSE README.md CHANGELOG.md; do
    grep -qx "$entry" <<< "$entries" || { echo "'$entry' is not in the archive: $entries"; return 1; }
  done
}

@test "an archive holds the binary of its own platform only" {
  seed_workspace
  run_script tasks/build/package-all.sh
  [ "$status" -eq 0 ]
  local target
  for target in "${TARGET_PLATFORMS[@]}"; do
    [ "$(tar -xzOf "$WORKSPACE_DIR/build/dist/dummy-dev-${target%/*}-${target#*/}.tar.gz" dummy)" = "binary $target" ]
  done
}

@test "archive paths follow BUILD_DIR, DIST_DIR and BINARY_NAME" {
  seed_workspace bin tool
  BINARY_NAME=tool DIST_DIR=archives run_script tasks/build/package-all.sh
  [ "$status" -eq 0 ]
  [ -f "$WORKSPACE_DIR/archives/tool-dev-linux-amd64.tar.gz" ]
  tar -tzf "$WORKSPACE_DIR/archives/tool-dev-linux-amd64.tar.gz" | grep -qx tool
}

@test "fails when the binary of a target is missing" {
  seed_workspace
  rm "$WORKSPACE_DIR/bin/darwin-arm64/dummy"
  run_script tasks/build/package-all.sh
  [ "$status" -ne 0 ]
}

@test "fails when the changelog is missing" {
  seed_workspace
  rm "$WORKSPACE_DIR/CHANGELOG.md"
  run_script tasks/build/package-all.sh
  [ "$status" -ne 0 ]
}

@test "packaging again replaces the previous archives" {
  seed_workspace
  run_script tasks/build/package-all.sh
  echo "binary rebuilt" > "$WORKSPACE_DIR/bin/linux-amd64/dummy"
  run_script tasks/build/package-all.sh
  [ "$status" -eq 0 ]
  [ "$(tar -xzOf "$WORKSPACE_DIR/build/dist/dummy-dev-linux-amd64.tar.gz" dummy)" = "binary rebuilt" ]
}
