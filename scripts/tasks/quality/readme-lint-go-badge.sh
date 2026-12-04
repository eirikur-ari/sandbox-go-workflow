#!/usr/bin/env bash
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/readme-lint.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/readme-lint.sh"

# Prints the description of the task
function description() {
  echo "Fails when the Go version badge of the readme does not match go.mod."
}

# Fails when the Go version badge of the readme does not match the go version in go.mod
function main() {
  goBadge
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
