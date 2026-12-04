#!/usr/bin/env bash
# Runs a task of the group folders of scripts/tasks by name, with the arguments that follow it.
# A task describes itself with a description function, and with a usage function when it takes arguments or environment variables.
# Sourcing a task runs nothing, so list and help source each task in a subshell and print what its functions say.
# The lines of a usage function are NAME  required|optional  text, where the name is an <argument>, an ENVIRONMENT_VARIABLE or any other requirement.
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

# Prints the files of the tasks, one per line, in the order of the names of the tasks
function taskFiles() {
  find "$TASKS_DIR" -mindepth 2 -maxdepth 2 -type f -name '*.sh' | awk -F/ '{print $NF "\t" $0}' | sort | cut -f2-
}

# Prints what the given function of the task of the given file prints, nothing when the task does not have the function
function taskText() {
  local file="$1" function="$2"

  (
    # shellcheck source=/dev/null
    source "$file" || exit 1
    if declare -F "$function" > /dev/null; then
      "$function"
    fi
  )
}

# Prints the description of the task of the given file, failing when the task does not have one
function taskDescription() {
  local file="$1" text

  text=$(taskText "$file" description) || return 1
  if [[ -z "$text" ]]; then
    echo "the task $(basename "$file" .sh) has no description" >&2
    return 1
  fi
  echo "$text"
}

# Prints the name and the description of the task of the given file
function taskLine() {
  local file="$1" description

  description=$(taskDescription "$file") || return 1
  printf '%-26s %s\n' "$(basename "$file" .sh)" "$description"
}

# Prints the kind of the usage entry with the given name
# The kind is argument for a name in angle brackets, environment for an environment variable, and requirement for any other name
function entryKind() {
  local name="$1"

  if [[ "$name" == "<"* ]]; then
    echo "argument"
  elif [[ "$name" =~ ^[A-Z][A-Z0-9_]*$ ]]; then
    echo "environment"
  else
    echo "requirement"
  fi
}

# Prints the given entry as a line of kind, name, level and text, separated by tabs, nothing when there is no name
function printEntry() {
  local name="$1" level="$2" text="$3"

  if [[ -n "$name" ]]; then
    printf '%s\t%s\t%s\t%s\n' "$(entryKind "$name")" "$name" "$level" "$text"
  fi
}

# Prints the entries of the given usage text as lines of kind, name, level and text, separated by tabs
# An entry is a line of the form NAME  required|optional  text, and the indented lines below it continue its text
function usageEntries() {
  local usage="$1" line name="" level="" text="" continuation
  local pattern='^([^ ]+( [^ ]+)*)  +(required|optional)  +(.*)$'

  while IFS= read -r line; do
    if [[ -z "$line" ]]; then
      continue
    elif [[ "$line" == " "* ]]; then
      if [[ -n "$name" ]]; then
        continuation="${line#"${line%%[! ]*}"}"
        text="$text $continuation"
      fi
    elif [[ "$line" =~ $pattern ]]; then
      printEntry "$name" "$level" "$text"
      name="${BASH_REMATCH[1]}"
      level="${BASH_REMATCH[3]}"
      text="${BASH_REMATCH[4]}"
    else
      echo "malformed usage line: $line" >&2
      return 1
    fi
  done <<< "$usage"
  printEntry "$name" "$level" "$text"
}

# Prints the usage line of the given task, with the arguments of the given entries
function usageLine() {
  local name="$1" entries="$2" synopsis kind argument level

  synopsis="task.sh $name"
  while IFS=$'\t' read -r kind argument level _; do
    [[ "$kind" == "argument" ]] || continue
    if [[ "$level" == "required" ]]; then
      synopsis+=" $argument"
    else
      synopsis+=" [$argument]"
    fi
  done <<< "$entries"
  echo "Usage: $synopsis"
}

# Prints the entries of the given kind under the given heading, with the text wrapped to 80 columns, nothing when there are none
function printEntries() {
  local entries="$1" kind="$2" heading="$3"
  local lines width=0 name level text prefix line first limit

  lines=$(awk -F "$(printf '\t')" -v kind="$kind" '$1 == kind' <<< "$entries")
  [[ -n "$lines" ]] || return 0
  while IFS=$'\t' read -r _ name _ _; do
    if (( ${#name} > width )); then
      width=${#name}
    fi
  done <<< "$lines"
  echo
  echo "$heading"
  while IFS=$'\t' read -r _ name level text; do
    prefix=$(printf '  %-*s  %-8s  ' "$width" "$name" "$level")
    limit=$(( 80 - ${#prefix} ))
    if (( limit < 20 )); then
      limit=20
    fi
    first=1
    while IFS= read -r line; do
      if (( first )); then
        printf '%s%s\n' "$prefix" "$line"
        first=0
      else
        printf '%*s%s\n' "${#prefix}" "" "$line"
      fi
    done < <(printf '%s\n' "$text" | fold -s -w "$limit" | sed 's/ *$//')
  done <<< "$lines"
}

# Prints the help of the task of the given file: its description, its usage line, and the sections of its usage
function taskHelp() {
  local file="$1" name description usage entries=""

  name=$(basename "$file" .sh)
  description=$(taskDescription "$file") || return 1
  usage=$(taskText "$file" usage) || return 1
  if [[ -n "$usage" ]]; then
    entries=$(usageEntries "$usage") || return 1
  fi
  echo "$description"
  echo
  usageLine "$name" "$entries"
  printEntries "$entries" argument "Arguments:"
  printEntries "$entries" environment "Environment variables:"
  printEntries "$entries" requirement "Requirements:"
}

# Prints every task with its description, or only the names with --names
function listTasks() {
  local mode="${1:-}" file status=0

  if [[ "$mode" == "--names" ]]; then
    taskNames
    return
  fi
  while IFS= read -r file; do
    taskLine "$file" || status=1
  done < <(taskFiles)
  return "$status"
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
function printUsage() {
  echo "Usage: task.sh <task> [arguments]"
  echo
  listTasks
  echo
  echo "Run 'task.sh help <task>' for the usage of a task."
}

# Prints the description and the usage of the given task, or how to use the dispatcher when there is no task
function helpTask() {
  local name="${1:-}"

  if [[ -z "$name" ]]; then
    printUsage
    return
  fi
  requireTask "$name"
  taskHelp "$(taskFile "$name")"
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
      printUsage >&2
      exit 2
      ;;
    -h | --help) printUsage ;;
    list) listTasks "${2:-}" ;;
    help) helpTask "${2:-}" ;;
    *)
      if [[ "${2:-}" == "--help" || "${2:-}" == "-h" ]]; then
        helpTask "$1"
      else
        runTask "$@"
      fi
      ;;
  esac
}

main "$@"
