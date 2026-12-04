#!/usr/bin/env bash
# Runs a task for a workflow, through its GitHub adapter when it has one.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Prints the adapter of the given task, failing unless exactly one group folder of the adapters has one
function adapterFile() {
  local name="$1" files

  [[ "$name" =~ ^[a-z0-9][a-z0-9-]*$ ]] || return 1
  files=$(find "$ROOT/.github/scripts/tasks" -mindepth 2 -maxdepth 2 -type f -name "$name.sh")
  [[ -n "$files" && "$files" != *$'\n'* ]] || return 1
  echo "$files"
}

# Succeeds when the given task has an adapter
function hasAdapter() {
  adapterFile "$1" > /dev/null
}

# Runs the adapter of the given task
function runAdapter() {
  local name="$1" file
  shift

  file=$(adapterFile "$name")
  cd "$ROOT"
  bash "$file" "$@"
}

# Runs the task dispatcher
function runCoreTask() {
  bash "$ROOT/scripts/task.sh" "$@"
}

# Succeeds when the arguments ask for the help of the task, which the task of scripts answers
function asksForHelp() {
  [[ "${2:-}" == "--help" || "${2:-}" == "-h" ]]
}

# Runs the requested task
function main() {
  if hasAdapter "${1:-}" && ! asksForHelp "$@"; then
    runAdapter "$@"
  else
    runCoreTask "$@"
  fi
}

main "$@"
