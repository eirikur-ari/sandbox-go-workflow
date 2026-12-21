#!/usr/bin/env bash

set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=lib/config.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/config.sh"

# A task name: lowercase letters, digits and dashes, not starting with a dash
TASK_NAME_PATTERN='^[a-z0-9][a-z0-9-]*$'

function resolveTasksDirectory() {
  local directory="${TASKS_DIR:-$(dirname "${BASH_SOURCE[0]}")/tasks}"

  if [[ ! -d "$directory" ]]; then
    printf '%s\n' "tasks directory not found: $directory" >&2
    exit 2
  fi

  TASKS_DIR=$(cd "$directory" && pwd)
}

function callTaskFunction() {
  local path="$1" function_name="$2"

  (
    # shellcheck source=/dev/null
    source "$path" || exit 1

    if declare -F "$function_name" > /dev/null; then
      "$function_name"
    fi
  )
}

function extractTaskName() {
  local path="$1"

  basename "$path" .sh
}

function extractTaskDescription() {
  local path="$1" description

  if ! description=$(callTaskFunction "$path" description); then
    return 1
  fi

  if [[ -z "$description" ]]; then
    printf '%s\n' "the task $(extractTaskName "$path") has no description" >&2
    return 1
  fi

  printf '%s\n' "$description"
}

function isValidTaskName() {
  local name="$1"

  [[ "$name" =~ $TASK_NAME_PATTERN ]]
}

function hasDuplicateTasks() {
  local name="$1" previous="$2"

  if [[ "$name" == "$previous" ]]; then
    printf '%s\n' "found duplicated task name: '$name'" >&2
    return 0
  fi

  return 1
}

function findTaskPath() {
  local name="$1" path=""

  if isValidTaskName "$name"; then
    path=$(find "$TASKS_DIR" -mindepth 1 -maxdepth 2 -type f -name "$name.sh")
  fi

  if [[ -z "$path" ]]; then
    printf '%s\n' "unknown task '$name', run 'task.sh help' to see available tasks" >&2
    exit 2
  fi

  if [[ "$path" == *$'\n'* ]]; then
    printf '%s\n' "found duplicated task name: '$name'" >&2
    exit 2
  fi

  printf '%s\n' "$path"
}

function findTaskPaths() {
  local path name

  find "$TASKS_DIR" -mindepth 1 -maxdepth 2 -type f -name '*.sh' |
    while IFS= read -r path; do
      name=$(extractTaskName "$path")

      if isValidTaskName "$name"; then
        printf '%s\t%s\n' "$name" "$path"
      fi
    done | LC_ALL=C sort | cut -f2-
}

function printTaskInfo() {
  local path="$1" name="$2" description

  if ! description=$(extractTaskDescription "$path" 2> /dev/null); then
    printf '%s  %s\n' "$name" "The task has no description"
    return 1
  fi

  printf '%s  %s\n' "$name" "$description"
}

function printTaskList() {
  local path previous="" status=0

  while IFS= read -r path; do
    local current
    current=$(extractTaskName "$path")

    if hasDuplicateTasks "$current" "$previous"; then
      status=1
      continue
    fi

    previous="$current"

    if ! printTaskInfo "$path" "$current"; then
      status=1
    fi
  done < <(findTaskPaths)

  return "$status"
}

function printTaskHelp() {
  local path="$1" description usage

  if ! description=$(extractTaskDescription "$path"); then
    return 1
  fi

  if ! usage=$(callTaskFunction "$path" usage); then
    return 1
  fi

  printf '%s\n\n%s\n' "$description" "Usage: task.sh $(extractTaskName "$path")"

  if [[ -n "$usage" ]]; then
    printf '\n%s\n' "$usage"
  fi
}

function printOverview() {
  printf '%s\n\n' "Usage: task.sh <task> [arguments]"
  printTaskList || true
  printf '\n%s\n' "Run 'task.sh help <task>' for the usage of a task."
}

function printHelp() {
  local name="${1:-}" path

  if [[ -z "$name" ]]; then
    printOverview
    return
  fi
  
  path=$(findTaskPath "$name")
  printTaskHelp "$path"
}

function runTask() {
  local path

  path=$(findTaskPath "$1")
  shift

  cd "$WORKSPACE_DIR"
  bash "$path" "$@"
}

function main() {
  resolveTasksDirectory

  case "${1:-}" in
    "")
      printOverview >&2
      exit 2
    ;;
    list)
      printTaskList
    ;;
    help | -h | --help)
      printHelp "${2:-}"
    ;;
    *)
      runTask "$@"
    ;;
  esac
}

main "$@"
