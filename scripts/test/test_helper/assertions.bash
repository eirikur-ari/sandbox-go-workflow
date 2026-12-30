# shellcheck shell=bash
# shellcheck disable=SC2154 # $status and $output are set by bats' run

assert_equal() {
  local expected="$1" actual="$2"
  if [[ "$actual" != "$expected" ]]; then
    echo "assert_equal: expected '$expected' but got '$actual'" >&2
    return 1
  fi
}

# assert_contains <expected> <actual>: the actual text contains the expected text
assert_contains() {
  local expected="$1" actual="$2"

  if [[ "$actual" != *"$expected"* ]]; then
    echo "assert_contains: expected '$actual' to contain '$expected'" >&2
    return 1
  fi
}

# assert_contains_in_order <actual> <expected>...: the actual text contains each expected text, in the given order
assert_contains_in_order() {
  local actual="$1" remaining="$1" expected

  shift
  for expected in "$@"; do
    if [[ "$remaining" != *"$expected"* ]]; then
      echo "assert_contains_in_order: expected '$expected' in order in '$actual'" >&2
      return 1
    fi
    remaining="${remaining#*"$expected"}"
  done
}

# assert_not_contains <unexpected> <actual>: the actual text does not contain the unexpected text
assert_not_contains() {
  local unexpected="$1" actual="$2"

  if [[ "$actual" == *"$unexpected"* ]]; then
    echo "assert_not_contains: expected '$actual' not to contain '$unexpected'" >&2
    return 1
  fi
}

# assert_file_exists <file>: the given file exists
assert_file_exists() {
  if [[ ! -f "$1" ]]; then
    echo "assert_file_exists: missing '$1'" >&2
    return 1
  fi
}

# assert_file_not_exists <file>: the given file does not exist
assert_file_not_exists() {
  if [[ -f "$1" ]]; then
    echo "assert_file_not_exists: '$1' still exists" >&2
    return 1
  fi
}

# assert_files_exist <file>...: each given file exists
assert_files_exist() {
  local file failed=0

  for file in "$@"; do
    assert_file_exists "$file" || failed=1
  done

  return "$failed"
}

# assert_file_count <count> <directory>: <directory> contains exactly <count> files (none if it doesn't exist)
assert_file_count() {
  local expected="$1" directory="$2" actual

  actual=$(find "$directory" -type f 2>/dev/null | wc -l | tr -d ' ')

  if [[ "$actual" != "$expected" ]]; then
    echo "assert_file_count: expected $expected files in '$directory' but found $actual" >&2
    return 1
  fi
}

# assert_dir_exists <dir>: the given directory exists
assert_dir_exists() {
  if [[ ! -d "$1" ]]; then
    echo "assert_dir_exists: missing '$1'" >&2
    return 1
  fi
}

# assert_dir_not_exists <dir>: neither a directory nor a link is left at the given path
assert_dir_not_exists() {
  if [[ -d "$1" || -L "$1" ]]; then
    echo "assert_dir_not_exists: '$1' still exists" >&2
    return 1
  fi
}

# assert_success: the last `run` exited with status 0
assert_success() {
  if [[ "$status" -ne 0 ]]; then
    echo "assert_success: expected status 0 but got $status, output: '$output'" >&2
    return 1
  fi
}

# assert_failure: the last `run` exited with a non-zero status
assert_failure() {
  if [[ "$status" -eq 0 ]]; then
    echo "assert_failure: expected a non-zero status but got 0, output: '$output'" >&2
    return 1
  fi
}
