#!/usr/bin/env bash
set -euo pipefail

# Prints the description of the task
function description() {
  echo "Runs go vet on every package."
}

# Vets every package, including the ones behind the integration and acceptance build tags
function main() {
  go vet -tags "integration acceptance" ./...
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
