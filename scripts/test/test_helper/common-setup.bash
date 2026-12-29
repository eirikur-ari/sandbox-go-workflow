# shellcheck shell=bash

# shellcheck source-path=SCRIPTDIR source=base.bash
source "$(dirname "${BASH_SOURCE[0]}")/base.bash"

FAKES="$SCRIPTS_DIR/test/fakes"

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

run_script() {
  local script="$1"
  shift
  run bash "$SCRIPTS_DIR/$script" "$@"
}

# skip_test_unless_os <os>: skips the test unless `uname` prints the given os, for example Darwin or Linux
skip_test_unless_os() {
  local os="$1"

  [[ "$(uname)" == "$os" ]] || skip "only runs on $os"
}
