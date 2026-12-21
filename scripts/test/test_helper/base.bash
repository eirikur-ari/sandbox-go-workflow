# shellcheck shell=bash
# Shared by every test file: where the scripts are, and a clean config.

# shellcheck disable=SC2034 # used by the test files that load this file
SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Unsets the overridable config variables listed in lib/config.sh, so values
# exported by the caller can't leak into the tests or the scripts under test.
# The list is read in a subshell, so the test shell gets no config values here.
_clear_config() {
  local config

  # shellcheck source-path=SCRIPTDIR source=../../lib/config.sh
  config=$(source "$SCRIPTS_DIR/lib/config.sh" && echo "${CONFIG_OVERRIDABLE_NAMES[*]}")
  # shellcheck disable=SC2086 # split the names into separate arguments
  unset $config
}
