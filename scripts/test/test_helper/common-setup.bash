# shellcheck shell=bash

# shellcheck source-path=SCRIPTDIR source=base.bash
source "$(dirname "${BASH_SOURCE[0]}")/base.bash"

FAKES="$SCRIPTS_DIR/test/fakes"
FIXTURES="$SCRIPTS_DIR/test/fixtures"

_common_setup() {
  _clear_config
  _use_temp_workspace
  export PATH="$FAKES:$PATH"
  export TEST_TMP="$BATS_TEST_TMPDIR"

  # The config values, for the tests only: nothing is exported, so the scripts
  # under test still load lib/config.sh themselves
  # shellcheck source=../../lib/config.sh
  source "$SCRIPTS_DIR/lib/config.sh"
}

_use_temp_workspace() {
  WORKSPACE_DIR="$BATS_TEST_TMPDIR/workspace"
  export WORKSPACE_DIR
  mkdir -p "$WORKSPACE_DIR"
  cd "$BATS_TEST_TMPDIR" || return 1
}

# _seed_dummy_packaged_files: writes the files that are shipped with the binary to the workspace
_seed_dummy_packaged_files() {
  echo license > "$WORKSPACE_DIR/LICENSE"
  echo readme > "$WORKSPACE_DIR/README.md"
  echo changelog > "$WORKSPACE_DIR/CHANGELOG.md"
}

# _seed_dummy_binary <os/arch>: writes the binary that build produces for the given target to the workspace
_seed_dummy_binary() {
  local target="$1" dir

  dir="$WORKSPACE_DIR/$BIN_DIR/${target%/*}-${target#*/}"
  mkdir -p "$dir"
  echo "binary $target" > "$dir/$BINARY_NAME"
}

# _seed_dummy_binaries: writes the binary that build produces for every target to the workspace
_seed_dummy_binaries() {
  local target

  for target in "${TARGETS[@]}"; do
    _seed_dummy_binary "$target"
  done
}

run_script() {
  local script="$1"
  shift
  run bash "$SCRIPTS_DIR/$script" "$@"
}

# skip_test_unless_os_is <os>: skips the test unless `uname` prints the given os, for example Darwin or Linux
skip_test_unless_os_is() {
  local os="$1"

  [[ "$(uname)" == "$os" ]] || skip "only runs on $os"
}
