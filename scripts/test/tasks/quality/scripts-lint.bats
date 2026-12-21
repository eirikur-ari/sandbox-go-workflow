#!/usr/bin/env bats

load ../../helpers

@test "lints the scripts and the fakes, and nothing else" {
  mkdir -p "$WORKSPACE_DIR/scripts/tasks/build" "$WORKSPACE_DIR/scripts/test/fakes" "$WORKSPACE_DIR/.github/scripts"
  touch "$WORKSPACE_DIR/scripts/tasks/build/build.sh" "$WORKSPACE_DIR/scripts/test/helpers.bash" "$WORKSPACE_DIR/scripts/test/fakes/go" \
    "$WORKSPACE_DIR/scripts/test/build.bats" "$WORKSPACE_DIR/.github/scripts/notes.md"
  run_in_workspace tasks/quality/scripts-lint.sh
  [ "$status" -eq 0 ]
  [[ "$(<"$TEST_TMP/shellcheck.log")" == "shellcheck -x "* ]]
  for file in scripts/tasks/build/build.sh scripts/test/helpers.bash scripts/test/fakes/go; do
    grep -q "$file" "$TEST_TMP/shellcheck.log"
  done
  ! grep -q "build.bats\|notes.md" "$TEST_TMP/shellcheck.log"
}

@test "fails when shellcheck fails" {
  mkdir -p "$WORKSPACE_DIR/scripts" "$WORKSPACE_DIR/.github/scripts"
  touch "$WORKSPACE_DIR/scripts/task.sh"
  SHELLCHECK_FAIL=1 run_in_workspace tasks/quality/scripts-lint.sh
  [ "$status" -ne 0 ]
}
