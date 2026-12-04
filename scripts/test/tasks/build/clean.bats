#!/usr/bin/env bats

load ../../helpers

@test "removes the bin and build directories and nothing else" {
  mkdir -p "$WORKSPACE_FOLDER/bin" "$WORKSPACE_FOLDER/build/dist"
  echo binary > "$WORKSPACE_FOLDER/bin/dummy"
  echo keep > "$WORKSPACE_FOLDER/keep.txt"
  run_in_workspace tasks/build/clean.sh
  [ "$status" -eq 0 ]
  [[ "$output" == *"Running clean..."* ]]
  [ ! -e "$WORKSPACE_FOLDER/bin" ]
  [ ! -e "$WORKSPACE_FOLDER/build" ]
  [ -f "$WORKSPACE_FOLDER/keep.txt" ]
}

@test "removes a bin that is a link without touching what it points to" {
  mkdir -p "$TEST_TMP/target"
  echo keep > "$TEST_TMP/target/file"
  ln -s "$TEST_TMP/target" "$WORKSPACE_FOLDER/bin"
  run_in_workspace tasks/build/clean.sh
  [ "$status" -eq 0 ]
  [ ! -e "$WORKSPACE_FOLDER/bin" ]
  [ -f "$TEST_TMP/target/file" ]
}

@test "succeeds when there is nothing to remove" {
  run_in_workspace tasks/build/clean.sh
  [ "$status" -eq 0 ]
}
