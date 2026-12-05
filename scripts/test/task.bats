#!/usr/bin/env bats

load helpers

# Installs the dispatcher with two tasks
function two_tasks() {
  install_dispatcher
  add_task build "Builds the binary." 'echo built'
  add_task vet "Vets the code." 'echo vetted'
}

@test "without a task it exits 2 with how to use it and the tasks" {
  two_tasks
  run_task
  [ "$status" -eq 2 ]
  [[ "$output" == *"Usage: task.sh <task> [arguments]"* ]]
  [[ "$output" == *"build"*"Builds the binary."* ]]
  [[ "$output" == *"vet"*"Vets the code."* ]]
}

@test "list prints every task with its description" {
  two_tasks
  run_task list
  [ "$status" -eq 0 ]
  [[ "${lines[0]}" =~ ^build[[:space:]]+Builds\ the\ binary\.$ ]]
  [[ "${lines[1]}" =~ ^vet[[:space:]]+Vets\ the\ code\.$ ]]
  [ "${#lines[@]}" -eq 2 ]
}

@test "list --names prints only the names" {
  two_tasks
  run_task list --names
  [ "$status" -eq 0 ]
  [ "$output" = $'build\nvet' ]
}

@test "list prints nothing when there are no tasks" {
  install_dispatcher
  run_task list
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "the description is what the description function of the task prints" {
  install_dispatcher
  add_task first "Second line." 'echo hi'
  run_task help first
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "Second line." ]
}

@test "help prints the description, the usage line and the sections of the usage" {
  install_dispatcher
  add_task first "Does a thing." 'echo hi' build "<source>       required  the source
<destination>  optional  the destination
FOO            optional  the foo
BAR            required  the bar
git history    required  the full history"
  run_task help first
  [ "$status" -eq 0 ]
  expected="Does a thing.

Usage: task.sh first <source> [<destination>]

Arguments:
  <source>       required  the source
  <destination>  optional  the destination

Environment variables:
  FOO  optional  the foo
  BAR  required  the bar

Requirements:
  git history  required  the full history"
  [ "$output" = "$expected" ]
}

@test "help prints only the usage line when the task has no usage function" {
  install_dispatcher
  add_task first "Does a thing." 'echo hi'
  run_task help first
  [ "$status" -eq 0 ]
  [ "$output" = $'Does a thing.\n\nUsage: task.sh first' ]
}

@test "the indented lines below an entry continue its text" {
  install_dispatcher
  add_task first "Does a thing." 'echo hi' build "FOO  required  the foo
         and more"
  run_task help first
  [ "$status" -eq 0 ]
  [[ "$output" == *"  FOO  required  the foo and more" ]]
}

@test "help wraps a long text to 80 columns and aligns the lines below the first" {
  install_dispatcher
  add_task first "Does a thing." 'echo hi' build "FOO  required  one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen"
  run_task help first
  [ "$status" -eq 0 ]
  local line
  while IFS= read -r line; do
    [ "${#line}" -le 80 ] || { echo "longer than 80 columns: $line"; return 1; }
  done <<< "$output"
  grep -q '^ \{17\}[a-z]' <<< "$output"
}

@test "help fails on a usage line that is not NAME, required or optional, and text" {
  install_dispatcher
  add_task first "Does a thing." 'echo hi' build "FOO the foo"
  run_task help first
  [ "$status" -ne 0 ]
  [[ "$output" == *"malformed usage line: FOO the foo"* ]]
}

@test "list and help do not run the task" {
  install_dispatcher
  add_task first "Does a thing." 'touch "$TEST_TMP/ran"'
  run_task list
  [ "$status" -eq 0 ]
  run_task help first
  [ "$status" -eq 0 ]
  [ ! -e "$TEST_TMP/ran" ]
}

@test "a task without a description function fails list and help" {
  install_dispatcher
  mkdir -p "$WORKSPACE_FOLDER/scripts/tasks/build"
  printf '#!/usr/bin/env bash\nfunction main() { echo hi; }\n[[ "${BASH_SOURCE[0]}" != "$0" ]] || main\n' > "$WORKSPACE_FOLDER/scripts/tasks/build/first.sh"
  run_task list
  [ "$status" -ne 0 ]
  [[ "$output" == *"the task first has no description"* ]]
  run_task help first
  [ "$status" -ne 0 ]
  [[ "$output" == *"the task first has no description"* ]]
}

@test "help without a task prints how to use it" {
  two_tasks
  run_task help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: task.sh <task> [arguments]"* ]]
  [[ "$output" == *"Builds the binary."* ]]
}

@test "help of an unknown task exits 2" {
  two_tasks
  run_task help nope
  [ "$status" -eq 2 ]
  [[ "$output" == *"unknown task 'nope'"* ]]
}

@test "runs the task and prints its output" {
  two_tasks
  run_task build
  [ "$status" -eq 0 ]
  [ "$output" = "built" ]
}

@test "passes the arguments after the task name on to the task" {
  install_dispatcher
  add_task echo-args "Prints its arguments." 'echo "args=$*"'
  run_task echo-args one "two words"
  [ "$status" -eq 0 ]
  [ "$output" = "args=one two words" ]
}

@test "runs the task from the workspace whatever the current directory" {
  install_dispatcher
  add_task where "Prints the directory." 'pwd'
  cd "$TEST_TMP"
  run_task where
  [ "$status" -eq 0 ]
  [ "$output" = "$WORKSPACE_FOLDER" ]
}

@test "the environment reaches the task" {
  install_dispatcher
  add_task show-env "Prints a variable." 'echo "value=$SOME_VALUE"'
  SOME_VALUE=42 run_task show-env
  [ "$output" = "value=42" ]
}

@test "fails with the status of the task" {
  install_dispatcher
  add_task fail "Fails with 3." 'exit 3'
  run_task fail
  [ "$status" -eq 3 ]
}

@test "an unknown task exits 2 and points to help" {
  two_tasks
  run_task nope
  [ "$status" -eq 2 ]
  [ "$output" = "unknown task 'nope', run 'help' to see available tasks" ]
}

@test "a name that is not a task name never runs anything" {
  two_tasks
  echo 'exit 0' > "$WORKSPACE_FOLDER/scripts/outside.sh"
  local name
  for name in ../outside "a b" Build "-x" "build/../vet"; do
    run_task "$name"
    [ "$status" -eq 2 ] || { echo "'$name' gave status $status"; return 1; }
  done
}

@test "finds a task in any group folder" {
  install_dispatcher
  add_task build "Builds the binary." 'echo built' build
  add_task vet "Vets the code." 'echo vetted' quality
  run_task vet
  [ "$status" -eq 0 ]
  [ "$output" = "vetted" ]
}

@test "a file directly in the tasks folder is not a task" {
  install_dispatcher
  printf '#!/usr/bin/env bash\necho loose\n' > "$WORKSPACE_FOLDER/scripts/tasks/loose.sh"
  run_task loose
  [ "$status" -eq 2 ]
  run_task list --names
  [ -z "$output" ]
}

@test "a task name that two groups have is not a task" {
  install_dispatcher
  add_task build "In build." 'echo one' build
  add_task build "In quality." 'echo two' quality
  run_task build
  [ "$status" -eq 2 ]
  [[ "$output" == *"found more than one task named 'build':"* ]]
}

@test "a task answers --help and -h with its help instead of running" {
  install_dispatcher
  add_task first "Does a thing." 'touch "$TEST_TMP/ran"'
  run_task first --help
  [ "$status" -eq 0 ]
  [ "$output" = $'Does a thing.\n\nUsage: task.sh first' ]
  run_task first -h
  [ "$status" -eq 0 ]
  [ "$output" = $'Does a thing.\n\nUsage: task.sh first' ]
  [ ! -e "$TEST_TMP/ran" ]
}

@test "--help and -h without a task print the overview" {
  two_tasks
  run_task --help
  [ "$status" -eq 0 ]
  [[ "$output" == "Usage: task.sh <task> [arguments]"* ]]
  run_task -h
  [ "$status" -eq 0 ]
  [[ "$output" == "Usage: task.sh <task> [arguments]"* ]]
}

@test "help, --help and -h before a task name print the help of the task" {
  install_dispatcher
  add_task first "Does a thing." 'echo hi'
  run_task help first
  [ "$status" -eq 0 ]
  expected="$output"
  run_task --help first
  [ "$status" -eq 0 ]
  [ "$output" = "$expected" ]
  run_task -h first
  [ "$status" -eq 0 ]
  [ "$output" = "$expected" ]
}

@test "--help for a name that is not a task exits 2" {
  two_tasks
  run_task nope --help
  [ "$status" -eq 2 ]
}

@test "the overview points to the help of a task" {
  two_tasks
  run_task help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Run 'task.sh help <task>' for the usage of a task." ]]
}
