#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/env.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/env.sh"

# Prints the description of the task
function description() {
  echo "Fails when the tag of RELEASE_VERSION already exists."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "RELEASE_VERSION  required  the version whose tag v<version> must not exist yet"
  echo "git tags         required  the tags must have been fetched"
}

# Succeeds when the release tag exists
function tagExists() {
  local status=0

  git show-ref --verify --quiet "refs/tags/v$RELEASE_VERSION" || status=$?
  case "$status" in
    0) return 0 ;;
    1) return 1 ;;
    *)
      printf '%s\n' "git could not look up the tag v$RELEASE_VERSION" >&2
      exit 1
      ;;
  esac
}

# Fails when the release tag already exists
function verifyTag() {
  requireEnv RELEASE_VERSION
  if tagExists; then
    printf '%s\n' "tag v$RELEASE_VERSION already exists"
    exit 1
  fi
}

# Checks that the release tag does not exist
function main() {
  verifyTag
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
