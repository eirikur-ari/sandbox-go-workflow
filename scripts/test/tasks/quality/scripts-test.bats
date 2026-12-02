#!/usr/bin/env bats

load ../../helpers

@test "runs the tests of scripts/ and .github/scripts/ from the workspace" {
  run_in_workspace tasks/quality/scripts-test.sh
  [ "$status" -eq 0 ]
  grep -qx "bats cwd=$WORKSPACE_FOLDER args=--recursive scripts/test .github/scripts/test" "$TEST_TMP/bats.log"
}

@test "fails when a test fails" {
  BATS_FAIL=1 run_in_workspace tasks/quality/scripts-test.sh
  [ "$status" -ne 0 ]
}
