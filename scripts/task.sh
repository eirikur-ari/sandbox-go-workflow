#!/usr/bin/env bash
# Runs a task of the group folders of scripts/tasks by name, with the arguments that follow it.
# A task describes itself on its second line, which list and help print.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=lib/config.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/config.sh"

TASKS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/tasks"

# Prints the file of the given task, failing unless exactly one group folder of the tasks has a file for it
function taskFile() {
  local name="$1" files

  files=$(find "$TASKS_DIR" -mindepth 2 -maxdepth 2 -type f -name "$name.sh")
  [[ -n "$files" && "$files" != *$'\n'* ]] || return 1
  echo "$files"
}

# Prints the names of the tasks, one per line
function taskNames() {
  find "$TASKS_DIR" -mindepth 2 -maxdepth 2 -type f -name '*.sh' | sed 's#.*/##' | sort | sed 's#\.sh$##'
}

# Prints the description of the given task
function taskDescription() {
  local name="$1"

  sed -n '2s/^# *//p' "$(taskFile "$name")"
}

# Prints every task with its description, or only the names with --names
function listTasks() {
  local mode="${1:-}" name

  while IFS= read -r name; do
    if [[ "$mode" == "--names" ]]; then
      echo "$name"
    else
      printf '%-26s %s\n' "$name" "$(taskDescription "$name")"
    fi
  done < <(taskNames)
}

# Fails unless the given name is the name of a task
function requireTask() {
  local name="$1"

  if [[ ! "$name" =~ ^[a-z0-9][a-z0-9-]*$ ]] || ! taskFile "$name" > /dev/null; then
    echo "unknown task '$name', the tasks are:" >&2
    listTasks >&2
    exit 2
  fi
}

# Prints how to use the dispatcher, followed by the tasks
function usage() {
  echo "Usage: task.sh <task> [arguments]"
  echo
  listTasks
}

# Prints the description of the given task, or the usage when there is none
function helpTask() {
  local name="${1:-}"

  if [[ -z "$name" ]]; then
    usage
    return
  fi
  requireTask "$name"
  taskDescription "$name"
}

# Runs the given task from the workspace
function runTask() {
  local name="$1"
  shift

  requireTask "$name"
  cd "$WORKSPACE_FOLDER"
  bash "$(taskFile "$name")" "$@"
}

# Runs the requested command
function main() {
  case "${1:-}" in
    "")
      usage >&2
      exit 2
      ;;
    list) listTasks "${2:-}" ;;
    help) helpTask "${2:-}" ;;
    *) runTask "$@" ;;
  esac
}

main "$@"
