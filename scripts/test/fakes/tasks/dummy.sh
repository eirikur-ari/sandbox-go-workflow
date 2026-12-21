#!/usr/bin/env bash
# Dummy task for the task.sh tests, which set TASKS_DIR to
# scripts/test/fakes/tasks.
# Behaves like a normal task; what main() does depends on its first argument.

function description() {
  echo "Does a dummy thing."
}

function usage() {
  echo "<source>  the file to read"
  echo "VERBOSE   set to 1 for more output"
}

function main() {
  mkdir -p "$TEST_TMP/ran"

  case "${1:-}" in
    "")
      echo "ran"
    ;;
    error)
      exit 3
    ;;
    where)
      pwd
    ;;
    *)
      printf '[%s]' "$@"
    ;;
  esac
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main "$@"
