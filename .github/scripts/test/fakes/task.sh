#!/usr/bin/env bash
echo "core args=$* cwd=$PWD" >> "$TEST_TMP/calls.log"
echo "branch=${RELEASE_BRANCH:-} requested=${REQUESTED_VERSION:-}" >> "$TEST_TMP/env.log"
[[ -z "${FAKE_TASK_OUTPUT:-}" ]] || printf '%s\n' "$FAKE_TASK_OUTPUT"
exit "${FAKE_SCRIPT_EXIT:-0}"
