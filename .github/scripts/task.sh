#!/usr/bin/env bash
# Runs a task for a workflow, through its GitHub adapter when it has one.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Succeeds when the given task has an adapter
function hasAdapter() {
  local name="$1"

  [[ "$name" =~ ^[a-z0-9][a-z0-9-]*$ && -f "$ROOT/.github/scripts/tasks/$name.sh" ]]
}

# Runs the adapter of the given task
function runAdapter() {
  local name="$1"
  shift

  cd "$ROOT"
  bash ".github/scripts/tasks/$name.sh" "$@"
}

# Runs the task dispatcher
function runCoreTask() {
  bash "$ROOT/scripts/task.sh" "$@"
}

# Runs the requested task
function main() {
  if hasAdapter "${1:-}"; then
    runAdapter "$@"
  else
    runCoreTask "$@"
  fi
}

main "$@"
