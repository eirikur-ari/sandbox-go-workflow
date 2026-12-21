#!/usr/bin/env bats

setup() {
  load test_helper/common-setup
  load test_helper/assertions

  _common_setup
  SCRIPT_FILE=task.sh
  export TASKS_DIR="$FAKES/tasks"
}

# Run program with no command

@test "will fail and print task overview when no command is provided" {
  # When
  run_script "$SCRIPT_FILE"

  # Then
  assert_failure
  assert_equal "Usage: task.sh <task> [arguments]" "${lines[0]}"
}

# Run program with list command

@test "will print task list when list command is provided" {
  # When
  run_script "$SCRIPT_FILE" list

  # Then
  assert_equal "dummy  Does a dummy thing." "$output"
}

@test "will print task list and fail when a task has no description" {
  # Given
  export TASKS_DIR="$BATS_TEST_TMPDIR/tasks"
  mkdir -p "$TASKS_DIR/build"
  touch "$TASKS_DIR/build/stuff.sh" # empty file

  # When
  run_script "$SCRIPT_FILE" list

  # Then
  assert_failure
  assert_equal "stuff  The task has no description" "$output"
}

@test "will only print task list with valid task names" {
  # Given
  export TASKS_DIR="$BATS_TEST_TMPDIR/tasks"
  mkdir -p "$TASKS_DIR/build"
  cp "$FAKES/tasks/dummy.sh" "$TASKS_DIR/build/dummy.sh" # valid test name
  touch "$TASKS_DIR/build/Deploy.sh" "$TASKS_DIR/build/my_task.sh" # invalid test names

  # When
  run_script "$SCRIPT_FILE" list

  # Then
  assert_success
  assert_equal "dummy  Does a dummy thing." "$output"
}

@test "will print task list and fail when duplicated task names are found" {
  # Given
  export TASKS_DIR="$BATS_TEST_TMPDIR/tasks"
  mkdir -p "$TASKS_DIR/build" "$TASKS_DIR/release"
  touch "$TASKS_DIR/build/stuff.sh" "$TASKS_DIR/release/stuff.sh"

  # When
  run_script "$SCRIPT_FILE" list

  # Then
  assert_failure
  assert_contains "found duplicated task name: 'stuff'" "$output"
}

# Run program with help command and flags

@test "will print task overview when help command is provided" {
  # When
  run_script "$SCRIPT_FILE" help

  # Then
  assert_success
  assert_equal "Usage: task.sh <task> [arguments]" "${lines[0]}"
  assert_equal "dummy  Does a dummy thing." "${lines[1]}"
}

@test "will print task overview and include a task that has no description" {
  # Given
  export TASKS_DIR="$BATS_TEST_TMPDIR/tasks"
  mkdir -p "$TASKS_DIR/build"
  touch "$TASKS_DIR/build/stuff.sh" # empty file

  # When
  run_script "$SCRIPT_FILE" help

  # Then
  assert_success
  assert_contains "stuff  The task has no description" "$output"
  assert_contains "Run 'task.sh help <task>' for the usage of a task." "$output"
}

@test "will print task description and usage when a task name is provided with the help command" {
  # When
  run_script "$SCRIPT_FILE" help dummy

  # Then
  assert_equal "Does a dummy thing." "${lines[0]}"
  assert_equal "Usage: task.sh dummy" "${lines[1]}"
  assert_equal "<source>  the file to read" "${lines[2]}"
  assert_equal "VERBOSE   set to 1 for more output" "${lines[3]}"
}

@test "will fail to print task help when the task has no description" {
  # Given
  export TASKS_DIR="$BATS_TEST_TMPDIR/tasks"
  mkdir -p "$TASKS_DIR/build"
  touch "$TASKS_DIR/build/stuff.sh"

  # When
  run_script "$SCRIPT_FILE" help stuff

  # Then
  assert_failure
  assert_equal "the task stuff has no description" "$output"
}

@test "will print task help when --help flag and a task name are provided" {
  # When
  run_script "$SCRIPT_FILE" --help dummy

  # Then
  assert_equal "Usage: task.sh dummy" "${lines[1]}"
}

@test "will print task help when -h flag and a task name are provided" {
  # When
  run_script "$SCRIPT_FILE" -h dummy

  # Then
  assert_equal "Usage: task.sh dummy" "${lines[1]}"
}

# Run task

@test "will run a task" {
  # When
  run_script "$SCRIPT_FILE" dummy

  # Then
  assert_equal "ran" "$output"
}

@test "will pass task arguments into the task execution" {
  # When
  run_script "$SCRIPT_FILE" dummy one "two words"

  # Then
  assert_equal "[one][two words]" "$output"
}

@test "will run the task from the workspace directory" {
  # When
  run_script "$SCRIPT_FILE" dummy where

  # Then
  assert_equal "$WORKSPACE_DIR" "$output"
}

@test "will fail when the task execution fails" {
  # When
  run_script "$SCRIPT_FILE" dummy error

  # Then
  assert_failure
  assert_dir_exists "$TEST_TMP/ran"
}

@test "will run a task in a sub directory of the tasks directory" {
  # Given
  export TASKS_DIR="$BATS_TEST_TMPDIR/tasks"
  mkdir -p "$TASKS_DIR/build"
  cp "$FAKES/tasks/dummy.sh" "$TASKS_DIR/build/dummy.sh"

  # When
  run_script "$SCRIPT_FILE" dummy

  # Then
  assert_equal "ran" "$output"
}

@test "will run a task from a relative tasks directory" {
  # Given
  cd "$FAKES"
  export TASKS_DIR=tasks

  # When
  run_script "$SCRIPT_FILE" dummy

  # Then
  assert_equal "ran" "$output"
}

@test "will fail when the tasks directory does not exist" {
  # Given
  export TASKS_DIR="$BATS_TEST_TMPDIR/missing"

  # When
  run_script "$SCRIPT_FILE" dummy

  # Then
  assert_failure
  assert_equal "tasks directory not found: $BATS_TEST_TMPDIR/missing" "$output"
}

# Names that are not tasks

@test "will print an unknown task error message when the task does not exist" {
  # When
  run_script "$SCRIPT_FILE" stuff

  # Then
  assert_failure
  assert_equal "unknown task 'stuff', run 'task.sh help' to see available tasks" "$output"
}

@test "will not run a task that does not have a valid name" {
  # Given
  export TASKS_DIR="$BATS_TEST_TMPDIR/tasks"
  mkdir -p "$TASKS_DIR/build"
  touch "$TASKS_DIR/build/Build.sh"

  # When
  run_script "$SCRIPT_FILE" Build

  # Then
  assert_failure
  assert_equal "unknown task 'Build', run 'task.sh help' to see available tasks" "$output"
}

@test "will fail task execution when a duplicated task name is found" {
  # Given
  export TASKS_DIR="$BATS_TEST_TMPDIR/tasks"
  mkdir -p "$TASKS_DIR/build" "$TASKS_DIR/release"
  touch "$TASKS_DIR/build/stuff.sh" "$TASKS_DIR/release/stuff.sh"

  # When
  run_script "$SCRIPT_FILE" stuff

  # Then
  assert_failure
  assert_equal "found duplicated task name: 'stuff'" "${lines[0]}"
}
