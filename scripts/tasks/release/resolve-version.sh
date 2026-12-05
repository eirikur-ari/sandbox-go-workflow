#!/usr/bin/env bash
set -euo pipefail

# Prints the description of the task
function description() {
  echo "Prints the release version, whether it is releasable and why, with an empty version when there is none."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "REQUESTED_VERSION  optional  the version to release, which must be the latest in the changelog; without it, the latest changelog version is used when it is newer than the latest tag"
  echo "git history        required  the full history, a shallow clone is rejected"
}

# Prints the version of the latest release in the changelog
function changelogVersion() {
  bash scripts/task.sh changelog-version
}

# Prints the version of the latest release tag of the branch, nothing when there is none
function latestTagVersion() {
  local shallow tags tag

  shallow=$(git rev-parse --is-shallow-repository) || exit 1
  if [[ "$shallow" == "true" ]]; then
    printf '%s\n' "the full git history is needed to find the latest tag, but the repository is shallow" >&2
    exit 1
  fi
  tags=$(git tag --merged HEAD --list 'v*' --sort=-v:refname) || exit 1
  tag=$(sed -n '1p' <<< "$tags")
  echo "${tag#v}"
}

# Succeeds when the given version is newer than the latest release tag
function isNewerThanLatestTag() {
  local version="$1" tag_version

  tag_version=$(latestTagVersion) || exit 1
  [[ -z "$tag_version" ]] && return 0
  [[ "$version" != "$tag_version" && "$(printf '%s\n%s\n' "$version" "$tag_version" | LC_ALL=C sort -V | tail -n 1)" == "$version" ]]
}

# Prints the result as version, releasable and reason lines
function printResult() {
  local version="$1" releasable="$2" reason="$3"

  echo "version=$version"
  echo "releasable=$releasable"
  echo "reason=$reason"
}

# Resolves the requested version, which must be the latest in the changelog
function resolveRequested() {
  local changelog_version

  changelog_version=$(changelogVersion) || exit 1
  if [[ "$REQUESTED_VERSION" != "$changelog_version" ]]; then
    printf '%s\n' "version '$REQUESTED_VERSION' is not the latest version in the changelog, '$changelog_version'" >&2
    exit 1
  fi
  printResult "$REQUESTED_VERSION" true "requested version"
}

# Resolves the latest version in the changelog when it is newer than the latest tag
function resolveFromChangelog() {
  local changelog_version

  if ! changelog_version=$(changelogVersion); then
    printResult "" false "no release version found in the changelog"
  elif isNewerThanLatestTag "$changelog_version"; then
    printResult "$changelog_version" true "the changelog version is newer than the latest tag"
  else
    printResult "" false "the changelog version $changelog_version is not newer than the latest tag"
  fi
}

# Resolves the version from the request or else the changelog
function resolveVersion() {
  if [[ -n "${REQUESTED_VERSION:-}" ]]; then
    resolveRequested
  else
    resolveFromChangelog
  fi
}

# Prints the release version result
function main() {
  resolveVersion
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
