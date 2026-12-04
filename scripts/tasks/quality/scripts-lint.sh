#!/usr/bin/env bash
set -euo pipefail

# Prints the description of the task
function description() {
  echo "Runs shellcheck on every shell script, library, test helper and fake executable."
}

# Lints the files of scripts and .github/scripts that are named *.sh or *.bash, or are fakes, which have no extension
function main() {
  find scripts .github/scripts -type f \( -name '*.sh' -o -name '*.bash' -o -path '*/fakes/*' \) -exec shellcheck -x {} +
}

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main
