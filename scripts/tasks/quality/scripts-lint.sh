#!/usr/bin/env bash
# Runs shellcheck on every shell script, library, test helper and fake executable.
set -euo pipefail

# Lints the files of scripts and .github/scripts that are named *.sh or *.bash, or are fakes, which have no extension
function main() {
  find scripts .github/scripts -type f \( -name '*.sh' -o -name '*.bash' -o -path '*/fakes/*' \) -exec shellcheck -x {} +
}

main
