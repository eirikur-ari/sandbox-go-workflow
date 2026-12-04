# shellcheck shell=bash
# Shared setup for the bats tests of the scripts in scripts/.
# Each test runs in a temp workspace, set as WORKSPACE_FOLDER, with fake go, gofmt, shasum, shellcheck, bats, docker, devcontainer and git executables first on PATH.
# The fakes append every call to go.log, shellcheck.log, bats.log, docker.log, devcontainer.log and git.log in TEST_TMP, and are driven by environment variables set per test:
#   FAKE_GOOS, FAKE_GOARCH   what go env GOOS and go env GOARCH print, default linux and amd64
#   GO_ENV_FAIL              when non-empty, go env exits 1
#   GO_BUILD_FAIL            when non-empty, go build exits 1
#   GO_TEST_FAIL             when non-empty, go test exits 1
#   GO_RUN_FAIL              when non-empty, go run exits 1
#   GO_VET_FAIL              when non-empty, go vet exits 1
#   SHELLCHECK_FAIL          when non-empty, shellcheck exits 1
#   BATS_FAIL                when non-empty, bats exits 1
#   FAKE_UNFORMATTED         what gofmt -l prints, default nothing
#   FAKE_LICENSE_FILES       space separated paths that go run creates in the --save_path directory, each holding "license text of <path>"
#                            the directory is only created when there is a path, as go-licenses does
#   GIT_TAG                  what git describe prints, default nothing and failing as when there is no tag
#   GIT_TAGS                 newline separated release tags, which git tag lists newest first by version and git show-ref finds, default none
#   GIT_SHALLOW              what git rev-parse --is-shallow-repository prints, default false
#   GIT_FAIL                 when non-empty, git exits 128
#   DOCKER_PS_IDS            what docker ps prints, default nothing
#   DOCKER_INSPECT_OUT       what docker inspect prints, default nothing
#   DOCKER_EXEC_DRYRUN       when non-empty, docker exec only logs and drains stdin, otherwise it runs the command it is given locally
# The fakes are the executables of the fakes directory next to this file, which setup puts first on PATH.
# go build creates the file given with -o, containing "binary <GOOS>/<GOARCH>".

SCRIPTS="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAKES="$SCRIPTS/test/fakes"
FIXTURES="$SCRIPTS/test/fixtures"

# Creates the temp workspace and the fake executables before each test
function setup() {
  TEST_TMP="$(mktemp -d)"
  export TEST_TMP
  mkdir -p "$TEST_TMP/ws"
  export PATH="$FAKES:$PATH"

  # Start from the defaults of lib/config.sh whatever the environment of the caller
  unset BINARY_NAME BUILD_DIR BIN_DIR DIST_DIR PACKAGE_DIR APP_BINARY RELEASE_VERSION DC_SHELL
  export WORKSPACE_FOLDER="$TEST_TMP/ws"

  mkdir -p "$TEST_TMP/goroot"
  cp "$FIXTURES/LICENSE" "$TEST_TMP/goroot/LICENSE"

  # The scripts move to the workspace themselves, so start somewhere else to show it
  cd "$TEST_TMP" || return 1
}

# Removes the temp workspace after each test
function teardown() {
  rm -rf "$TEST_TMP"
}

# Platforms of TARGETS in lib/config.sh
# shellcheck disable=SC2034 # used by the tests that load this file
TARGET_PLATFORMS=(linux/amd64 linux/arm64 darwin/amd64 darwin/arm64)

# Runs the given script of scripts/ with the given arguments, capturing status and output (stdout and stderr) in bats' $status and $output
function run_script() {
  local script="$1"
  shift
  run bash "$SCRIPTS/$script" "$@"
}

# Runs the given script of scripts/ from the workspace, for the scripts that read the files of the current directory
function run_in_workspace() {
  cd "$WORKSPACE_FOLDER" || return 1
  run_script "$@"
}

# Writes the standard input to CHANGELOG.md in the workspace
function write_changelog() {
  cat > "$WORKSPACE_FOLDER/CHANGELOG.md"
}

# Writes a changelog with an Unreleased section and two releases, 1.2.3 and 1.2.2, and the link references of the footer
function write_standard_changelog() {
  cp "$FIXTURES/CHANGELOG.md" "$WORKSPACE_FOLDER/CHANGELOG.md"
}

# Writes a go.mod with the given go version
function write_go_mod() {
  printf 'module example.com/dummy\n\ngo %s\n' "$1" > "$WORKSPACE_FOLDER/go.mod"
}

# Writes a README.md with a Go version badge and a release badge of the given versions
function write_readme() {
  printf '![Go](https://img.shields.io/badge/Go-%s-blue)\n![Release](https://img.shields.io/badge/release-v%s-green)\n' "$1" "$2" > "$WORKSPACE_FOLDER/README.md"
}

# Copies the task dispatcher and its configuration into the workspace, with an empty tasks directory
function install_dispatcher() {
  mkdir -p "$WORKSPACE_FOLDER/scripts/lib" "$WORKSPACE_FOLDER/scripts/tasks"
  cp "$SCRIPTS/task.sh" "$WORKSPACE_FOLDER/scripts/task.sh"
  cp "$SCRIPTS/lib/config.sh" "$WORKSPACE_FOLDER/scripts/lib/config.sh"
}

# Copies the given task of scripts/tasks into the workspace, in its group folder next to the task dispatcher, for the tasks that call it through the dispatcher
function install_task() {
  local file

  install_dispatcher
  file=$(cd "$SCRIPTS" && find tasks -mindepth 2 -maxdepth 2 -name "$1.sh")
  mkdir -p "$WORKSPACE_FOLDER/scripts/$(dirname "$file")"
  cp "$SCRIPTS/$file" "$WORKSPACE_FOLDER/scripts/$file"
}

# Adds a task to the workspace with the given name, description and commands, in the given group folder, build by default
# The task has a usage function printing the given usage lines when there are any
function add_task() {
  local name="$1" description="$2" commands="$3" group="${4:-build}" usage="${5:-}"
  local file="$WORKSPACE_FOLDER/scripts/tasks/$group/$name.sh"

  mkdir -p "$WORKSPACE_FOLDER/scripts/tasks/$group"
  {
    echo '#!/usr/bin/env bash'
    printf 'function description() {\n  echo "%s"\n}\n' "$description"
    if [[ -n "$usage" ]]; then
      printf 'function usage() {\n  echo "%s"\n}\n' "$usage"
    fi
    printf 'function main() {\n%s\n}\n' "$commands"
    # shellcheck disable=SC2016 # the guard is written to the task as it is
    echo '[[ "${BASH_SOURCE[0]}" != "$0" ]] || main "$@"'
  } > "$file"
}

# Runs the task dispatcher of the workspace with the given arguments, capturing status and output (stdout and stderr) in bats' $status and $output
function run_task() {
  run bash "$WORKSPACE_FOLDER/scripts/task.sh" "$@"
}
