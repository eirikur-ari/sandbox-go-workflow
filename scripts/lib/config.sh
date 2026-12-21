# shellcheck shell=bash

# The names of the variables a caller can set to override a default below.
# Keep this list in step with the defaults; the tests unset these names.
# shellcheck disable=SC2034 # used by test/test_helper/base.bash
CONFIG_OVERRIDABLE_NAMES=(
  WORKSPACE_DIR
  BINARY_NAME
  BUILD_DIR
  BIN_DIR
  DIST_DIR
  PACKAGE_DIR
)

: "${WORKSPACE_DIR:=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"

: "${BINARY_NAME:=dummy}"
: "${BUILD_DIR:=build}"
: "${BIN_DIR:=bin}"
: "${DIST_DIR:=$BUILD_DIR/dist}"
: "${PACKAGE_DIR:=$BUILD_DIR/package}"

# Platforms the release is built for
# shellcheck disable=SC2034 # used by the scripts that source this file
TARGETS=(linux/amd64 linux/arm64 darwin/amd64 darwin/arm64)
