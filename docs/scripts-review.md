# Scripts review

## About this review

An Opus review agent reviewed the task scripts and their test setup on 2026-12-02 (branch `cut-up-scripts`).

- The review was read-only.
- The findings are the agent's, and they have not all been re-checked independently.
- Items marked **unconfirmed** could not be proven on the review machine.

### What was run

| Command | Result |
|---|---|
| `shellcheck -x` on all 58 script, helper and fake files | no findings |
| `bats --recursive scripts/test .github/scripts/test` | 223 of 223 passed |
| `make scripts` | passed |
| `bash scripts/task.sh list`, `help <task>`, `list --bogus`, `help build extra` | all exit 0 |
| `.github/scripts/task.sh list` | matches the core list |
| 10 mutation experiments and repros, in a copy under `/tmp` | nothing in the repo was changed |

There is no bash 3.2 or bsdtar binary on the review machine, so the macOS findings are reasoned from the code and were not executed by the agent.

**Update from the owner:** the test suite has been run on macOS (tested 2026-12-03) with bash 3.2, and it executes successfully there. The number of tests was not recorded. Section 2 says what this changes for each finding.

### Contents

1. [Bugs and correctness](#1-bugs-and-correctness)
2. [macOS bash 3.2 and BSD compatibility](#2-macos-bash-32-and-bsd-compatibility)
3. [Security](#3-security)
4. [Test-suite weaknesses](#4-test-suite-weaknesses)
5. [Usage-description redesign](#5-usage-description-redesign)
6. [Other improvements](#6-other-improvements)
7. [Looked at and fine](#7-looked-at-and-fine)
8. [New features and improvements: a reusable build setup](#8-new-features-and-improvements-a-reusable-build-setup)

### At a glance

| ID | Status | Finding | Where |
|---|---|---|---|
| 1.1 | ✅ Fixed | Version stamping was mentioned in comments but does not exist (fixed: the comments are removed) | `lib/build.sh`, `tasks/build/build.sh`, `build-all.sh` |
| 1.2 | Open | Release-badge lint fails with a tag but no changelog release | `lib/readme-lint.sh` |
| 1.3 | Open | Archives contain an empty `docs/` and stale staging files | `lib/package.sh` |
| 1.4 | Open | An absolute `DIST_DIR` or `BIN_DIR` breaks packaging and acceptance tests | `lib/package.sh`, `quality/acceptance-test.sh` |
| 1.5 | Open | A relative `APP_BINARY` is not found by `go test` | `quality/acceptance-test.sh` |
| 1.6 | Open | `dev-copy` resolves relative paths against the repo root | `dev/dev-copy.sh`, `scripts/task.sh` |
| 1.7 | Open | `list` order depends on the locale | `scripts/task.sh` |
| 1.8 | Open | Unknown or extra arguments to `list` and `help` are accepted | `scripts/task.sh` |
| 1.9 | Open | A failing `checksums` leaves an empty `checksums.txt` | `build/checksums.sh` |
| 1.10 | Open | `make -j all` runs `clean` concurrently with `build` | `Makefile` |
| 3.1 | ✅ Fixed | `clean` could delete outside the repo (fixed: it removes only `bin` and `build` of the project) | `build/clean.sh`, `lib/config.sh` |

---

## 1. Bugs and correctness

### ✅ 1.1 Version stamping was mentioned but does not exist

- ✅ **Status: FIXED.** The comments below were removed from the scripts.
- **Where it was:**
  - `scripts/tasks/build/build.sh:3` and `build-all.sh:3` said "Stamps RELEASE_VERSION into the binary when it is set".
  - `scripts/lib/build.sh:11` had a commented-out line naming a package path of another project.
- **Problem:**
  - The build does not stamp anything. It passes only `-ldflags "-s -w"`.
  - The comments promised a feature that does not exist.
- **Decision:** for now, version stamping is treated as a feature that does not exist. No script, comment or description mentions it.
- **If it is ever added:** it would be a new feature, designed generically with its own tests.

### 1.2 Release-badge lint fails with a tag but no changelog release

- **Where:** `scripts/lib/readme-lint.sh:33-41`
- **Problem:**
  - `|| return` on line 34 aborts even though the tag version is valid.
  - The friendly message at lines 38-40 is dead code. Only `RELEASE_VERSION=" "` reaches it (confirmed).
  - The test at `readme-lint-release-badge.bats:67-74` pins the wrong message.
- **Fix:** `changelog_version=$(...) || changelog_version=""`, and let the emptiness check decide.

<details>
<summary>Repro</summary>

```
CHANGELOG.md   contains only:  ## [Unreleased]
git tag        v1.0.0
README badge   release-v1.0.0

readme-lint-release-badge
→ no release found in the changelog   (exit 1)
```

</details>

### 1.3 Archives contain extra files

- **Where:** `scripts/lib/package.sh:24`
- **Problem:**
  - `mkdir -p "$PACKAGE_DIR/docs"` puts an empty `docs/` in each archive. The matching `cp` is commented out at line 26.
  - `createArchive` tars `*` of a staging directory that is never cleaned, so stale files go out too.
  - `THIRD_PARTY_LICENSES` ships only if `licenses` ran earlier and `clean` has not run since.
  - `licenses` is not a prerequisite of `package` or `package-all`, and CI never runs it.
- **Fix:**
  - Recreate a fresh staging directory per target: `rm -rf "${PACKAGE_DIR:?}"; mkdir -p`.
  - Either make licenses part of packaging, or drop it.

<details>
<summary>Repro</summary>

```
leftover file:  build/package/old-binary
archive holds:  CHANGELOG.md  docs/  dummy  LICENSE  old-binary  README.md
```

</details>

### 1.4 An absolute `DIST_DIR` or `BIN_DIR` breaks packaging

- **Where:**
  - `scripts/lib/package.sh:17`
  - `scripts/tasks/quality/acceptance-test.sh:42`, which has the same problem with `BIN_DIR`
- **Problem:**
  - `archivePath` always prefixes `$WORKSPACE_FOLDER/`.
  - `config.sh` says every value can be overridden, but an absolute path does not work.
- **Fix:**
  - Prefix only when the path is relative.
  - Or document "relative to workspace" and reject absolute values.

<details>
<summary>Repro</summary>

```
DIST_DIR=/tmp/dist.X
→ tar: /tmp/pk.X//tmp/dist.X/...: Cannot open   (exit 2)
```

</details>

### 1.5 A relative `APP_BINARY` fails

- **Where:** `scripts/tasks/quality/acceptance-test.sh:36-37,50`
- **Problem:**
  - The path passes the `-x` check, because the cwd is the workspace.
  - `go test` runs `cmd/main_acceptance_test.go`, and its `exec.Command(binary)` resolves relative to `cmd/`.
  - So the binary is not found.
- **Status:** confirmed by reading, not executed.
- **Fix:** make the path absolute in `binaryUnderTest`.

### 1.6 `dev-copy` resolves relative paths against the repo root

- **Where:** `scripts/tasks/dev/dev-copy.sh:11` with `scripts/task.sh:81`
- **Problem:**
  - The dispatcher `cd`s to the workspace before it runs the task.
  - So relative paths resolve against the workspace, not the caller's directory.
- **Fix:**
  - Make `SOURCE` absolute in the dispatcher or the task, for example by exporting the caller's `PWD` as `CALLER_DIR`.
  - Or document it.

<details>
<summary>Repro (temp copy)</summary>

```
cd cmd/
bash ../scripts/task.sh dev-copy main.go
→ does not exist: main.go   (exit 2)
```

</details>

### 1.7 `list` order depends on the locale

- **Where:** `scripts/task.sh:22`
- **Problem:**
  - It uses `sort` without `LC_ALL=C`.
  - It sorts names that still have `.sh` on them.
- **Status:** confirmed. C and `en_US.UTF-8` place `checksums` and `coverage-summary` differently, so macOS and Linux output differ.
- **Fix:** `sed 's#\.sh$##' | LC_ALL=C sort`

### 1.8 Unknown or extra arguments to `list` and `help` are accepted

- **Where:** `scripts/task.sh:92-93`
- **Problem:**
  - `list --bogus` prints the full list and exits 0.
  - `help build extra` exits 0.
  - Both go against the exit-2 usage convention.
  - `list` and `help` could not be run as task names if a task were ever called that. This is not enforced.
- **Fix:**
  - Reject unknown options or extra arguments with exit 2.
  - Add a dispatcher test for reserved names, in `scripts/test/task.bats`.

### 1.9 A failing `checksums` leaves an empty `checksums.txt`

- **Where:** `scripts/tasks/build/checksums.sh:10`
- **Problem:** `> checksums.txt` truncates or creates the file before `shasum` fails on a missing glob.
- **Fix:** write to a temp file and `mv`, or check the glob first.

### 1.10 `make -j all` runs `clean` concurrently with `build`

- **Where:** `Makefile:11`, the `all:` target
- **Problem:**
  - Under `make -j`, `clean` runs at the same time as `build` and `package`.
  - The order in the list is honoured only serially.
- **Fix:**
  - Add `.NOTPARALLEL:`. The Makefile is a consumer of the scripts, and the suite no longer checks it.

### ✅ 1.11 `help <task>` printed only line 2

- ✅ **Status: FIXED.** `help <task>` now prints the description, a usage line and the sections of the usage of the task. See [section 5.10](#510-what-was-implemented).
- **Where it was:** `scripts/task.sh:72`
- **Problem:** the "Requires RELEASE_VERSION" and arguments lines could not be discovered without opening the file.

### 1.12 For information: the readme badge lint fails on this repo

- `README.md` has no badges, so `readme-lint-go-badge` fails on this repo today (ran it, exit 1).
- These tasks are not wired into CI.

---

## 2. macOS bash 3.2 and BSD compatibility

**Owner update (2026-12-04):** the test suite was run on macOS on 2026-12-03 with bash 3.2, and it executes successfully there. The agent's findings below were reasoned from the code. Each one now has an **Update** line saying what the macOS run changes. None of them has been shown to fail on macOS. The run used bash 3.2, so 2.2 applies to this setup.

### 2.1 The tests use GNU `sha256sum`

- **Where:**
  - `scripts/test/fakes/shasum:3`
  - `checksums.bats:12` (`sha256sum --check --quiet`)
- **Problem:**
  - `sha256sum` is not part of older macOS base systems. Whether the latest macOS ships it is unconfirmed.
  - The fake replaces the real `shasum`, which exists on both macOS and Ubuntu runners as a perl script.
- **Update:**
  - The suite runs on the owner's macOS machine, so `sha256sum` was available there.
  - Which tool provided it, for example Homebrew coreutils, was not checked.
  - The dependency is still GNU-specific, so it is not blocking on that machine only.
- **Fix:** delete the fake, and verify with `shasum -a 256 -c checksums.txt`.

### 2.2 Bats assertions on bash older than 4.1

- **Status:** applies to this setup. The owner's macOS run used bash 3.2, which is older than 4.1. The agent could not run bash 3.2 itself, and the silent-pass behaviour has not been demonstrated yet (see the check below).
- **Problem:**
  - Bash 4.1 NEWS says "[[ and (( are now subject to set -e".
  - Under bash 3.2, the 75 bare `[[ ... ]]` assertions that are not the last line of a test cannot fail it. Examples are `task.bats:17-18` and `dev-copy.bats:8`.
  - On macOS under bash 3.2, much of the suite can therefore pass silently where it should fail.
- **Update:**
  - The macOS run used bash 3.2 and the suite passed. So the bats suite does run under a bash older than 4.1, which is the condition this finding depends on.
  - A passing run does not show whether any assertion is weakened. It would pass either way, so only the check below tells the two cases apart.
- **Check on the Mac:** save this as `check.bats` and run `bats check.bats`.

  ```bash
  @test "a failing [[ that is not the last line" {
    [[ 1 == 2 ]]
    true
  }
  ```

  - Under bash 3.2 the test passing shows the problem: the failed `[[` is ignored.
  - Under bash 4.1 or newer the test fails, as it should.
- **Fix:**
  - Append `|| false`, or use `[ ]`.
  - Or document and require bats under bash 4.1 or newer.

### 2.3 Darwin-only branches never run anywhere

- **Where:**
  - `package.sh:36-37` (`COPYFILE_DISABLE`, `--no-xattrs`, `--exclude`)
  - `devcontainer.sh:61-63`
- **Problem:** two mutations both pass the suite.
  - `--no-xattrs` changed to `--no-such-flag`
  - `export COPYFILE_DISABLE=1` removed
- **Update:**
  - The tests use the real `uname` and the real `tar`, so these branches presumably ran on the owner's Mac. That is inferred, not checked.
  - Linux CI never runs them, and no test asserts the tar arguments.
- **Fix:**
  - A fake `uname` that prints Darwin, plus a tar-args assertion.
  - And/or a `macos-latest` leg in the pipeline `scripts` job that runs the scripts with `/bin/bash`.

### 2.4 `sort -V`

- **Where:** `resolve-version.sh:32`, and `fakes/git:10` (`sort -rV`)
- **Problem:**
  - BSD sort on current macOS supports `-V`.
  - The old GNU 5.93 sort shipped on early macOS did not.
- **Update:**
  - `resolve-version.sh` runs the real `sort -V`, and its tests run on the owner's Mac, so it presumably works there.
  - Older macOS releases are still unchecked.
- **Risk:** low. A macOS CI run would keep proving it on every change.
- **Also unconfirmed:** bwk-awk handling of `[^]]` in the changelog awk scripts. It is believed to be fine, and the macOS run supports that.

### 2.5 Believed fine for bash 3.2 and BSD

<details>
<summary>Reasoned by the agent, and consistent with the suite running on macOS</summary>

- `+=` arrays
- `${#missing[@]}` under `set -u`, which never expands an empty `"${arr[@]}"`
- `${!name}`, `${*: -1}` and `"${!args[@]}"`
- here-strings and process substitution
- unquoted `=~` regexes
- `find -mindepth/-maxdepth/-quit`
- `sed -n '/re/{s///p;q;}'`
- `wc -l` padding inside `[ -eq ]`
- `tar -C`, `-O` and `--`
- `mktemp -d`
- GNU make 3.81 `target: ; @cmd`

No `local x=$(...)` masking exists anywhere.

Errexit inside `$(...)` is off in both 3.2 and 5.x, because neither has `inherit_errexit`. Every function used in `$(...)` or `if`/`||` contexts already uses an explicit `|| return` or `|| exit`, which is correct.

</details>

---

## 3. Security

### ✅ 3.1 `clean` could delete outside the repo

- ✅ **Status: FIXED.** `clean` now removes exactly `bin` and `build` in the project directory, and nothing else.
- **Where:** `scripts/tasks/build/clean.sh`, and `scripts/lib/config.sh:6` for `WORKSPACE_FOLDER`.
- **What changed:**
  - `clean` no longer reads `BIN_DIR` or `BUILD_DIR`. It runs `rm -rf -- bin build` from the project directory.
  - A `BUILD_DIR=../outside` can no longer reach another directory.
  - A `bin` that is a symlink is removed without touching what it points to.
  - The other tasks still use `BIN_DIR` and `BUILD_DIR`. A build that overrides them is not cleaned by `clean`.
- **Tests:** `clean.bats` checks that only `bin` and `build` go, that a symlinked `bin` is not followed, and that cleaning an empty workspace succeeds. There is deliberately no test that `BIN_DIR` and `BUILD_DIR` are ignored. Whether they exist is a design decision, and the tests only cover what `clean` does.
- **Still open:** `WORKSPACE_FOLDER` can still point at another directory, and then `clean` removes `bin` and `build` there. A check that it is a project (for example that it contains `scripts/task.sh` or `go.mod`) belongs with [8.1](#81-separate-the-scripts-from-the-project-blocking).

<details>
<summary>Problem before the fix</summary>

- `WORKSPACE_FOLDER` is a generic name inherited from any environment.
- Nested `bash scripts/task.sh ...` calls then run the other directory's dispatcher.
- `${VAR:?}` only guards against empty, and `:=` already turns empty into the default.
- `BIN_DIR` and `BUILD_DIR` accepted absolute paths and `..`.

</details>

<details>
<summary>Repro before the fix</summary>

```
WORKSPACE_FOLDER=/tmp/victim make clean
→ removed /tmp/victim/build and /tmp/victim/bin

make clean WORKSPACE_FOLDER=$V/ws BUILD_DIR=../outside
→ deleted $V/outside
```

The second case no longer happens. The first still removes `bin` and `build` of the directory it is given, which is now the only thing `clean` can remove.

</details>

### 3.2 Workflows are clean

<details>
<summary>What was checked</summary>

- No untrusted `${{ }}` is interpolated into `run:` in any step that calls scripts.
- `inputs.version` and step outputs reach scripts via `env:` (`REQUESTED_VERSION`, `RELEASE_VERSION`).
- The resolve-version adapter cannot inject extra `GITHUB_OUTPUT` lines, because `version` must equal a single-line changelog header.
- The scratchpad expressions evaluate to booleans or a sha.
- Actions are SHA-pinned and `persist-credentials: false` is set. The one exception is the codecov job's checkout in `quality.yaml`, which is not script related.

</details>

---

## 4. Test-suite weaknesses

Each mutation below was confirmed in a temp copy.

### 4.1 `fakes/git` `tag` ignores its arguments

- **Problem:**
  - The fake always sorts newest first.
  - Removing `--sort=-v:refname` or `--merged HEAD` from `resolve-version.sh` is **not caught**.
- **Why it matters:**
  - Real git without `--sort` lists alphabetically, so `v1.10.0` comes before `v1.9.0`.
  - So the "compared by number" test cannot protect this.
- **Fix:**
  - The fake should return tags in the given order unless `--sort=-v:refname` is present.
  - A test should assert the exact `git tag ...` line in `git.log`.

### 4.2 `fakes/git` `rev-parse` ignores its argument

- **Problem:** changing `--is-shallow-repository` to `--is-bare-repository` is **not caught**.
- **Fix:** assert the call in `git.log`.

### 4.3 `fakes/shasum` drops two arguments blindly

- **Problem:** changing `-a 256` to `-a 1` is **not caught**.
- **Fix:** see [2.1](#21-the-tests-use-gnu-sha256sum).

### 4.4 The license-order test only works under some locales

- **Problem:**
  - Removing `LC_ALL=C` from `licenses.sh` is caught under `en_US.UTF-8`.
  - It is **not caught** under C or C.UTF-8. C.UTF-8 is the GitHub runner default, so the test can never fail in CI.
- **Fix:** run that test with `LC_ALL=en_US.UTF-8`, and skip it if `locale -a` lacks it.

### 4.5 Package tests only check that expected entries exist

- **Problem:**
  - Adding junk to the staging directory is **not caught**.
  - That is how the bug in [1.3](#13-archives-contain-extra-files) goes unnoticed.
- **Fix:** compare the full sorted `tar -tzf` listing.

### 4.6 Adapter tests start with empty output files

- **Problem:**
  - The tests start with empty `GITHUB_OUTPUT` and `GITHUB_STEP_SUMMARY`.
  - Changing `>>` to `>` is **not caught**.
- **Fix:** pre-seed a line and assert it survives.

### 4.7 Darwin branches are untested

See [2.3](#23-darwin-only-branches-never-run-anywhere).

### 4.8 Missing cases

- Release badge with a tag only ([1.2](#12-release-badge-lint-fails-with-a-tag-but-no-changelog-release)).
- Relative `APP_BINARY`.
- `dev-copy` from a subdirectory.
- `list --bogus` and `help a b` exit 2.
- Absolute `DIST_DIR` and `BIN_DIR`.
- `check-changelog` "no Unreleased section":
  - It asserts only status 1, which is also the status for "has entries".
  - Assert the message too.
- A test that `list` and `help` never execute a task. This is needed once descriptions become code.

### 4.9 Fragile but currently fine

- **Where:** `! grep ...` at `dev-stop.bats:12`, `dev-destroy.bats:12` and `scripts-lint.bats:15`.
- **Problem:**
  - It only works because it is the last line of the test.
  - `!` is exempt from errexit.
- **Fix:** use `run ! grep` or `|| false`.

---

## 5. Usage-description redesign

**The idea:** stop using a comment on line 2 for a task's usage description, and provide it through functions inside the task scripts.

✅ **Status: IMPLEMENTED** on 2026-12-04. See [5.10](#510-what-was-implemented) for what was built and where it differs from the sketch below.

### 5.1 Recommended design

- A conventional `description` function.
- An optional `usage` function.
- A source guard as the last line.
- Each task stays a `main`-driven script, so tasks can be sourced to ask for their text without running them.

Sketch for `scripts/tasks/release/check-tag.sh`. A prototype applied to all 36 tasks in `/tmp` passed shellcheck.

```bash
# Prints the description of the task
function description() {
  echo "Fails when the tag of RELEASE_VERSION already exists."
}

# Prints the arguments and environment variables of the task, one per line
function usage() {
  echo "RELEASE_VERSION  required  the version whose tag v<version> must not exist yet"
  echo "                           the tags must have been fetched"
}
...
function main() { verifyTag; }

[[ "${BASH_SOURCE[0]}" != "$0" ]] || main "$@"
```

**The guard form matters.**
- Use `!= ... ||` (or an `if` block), not `[[ == ]] && main`.
- With `&&`, sourcing returns 1.
- Under the task's own `set -e`, that kills the sourcing shell and makes `source f && description` skip.
- Verified: with the `||` form, sourcing returns 0 and executing still runs `main` with its exit status.
- `BASH_SOURCE` and `$0` behave the same in bash 3.2.

### 5.2 How the dispatcher gets the text

`help <task>`:

```bash
bash -c 'source "$1" && description && { ! declare -F usage >/dev/null || usage; }' _ "$file"
```

`list`, with one child bash that sources each file in its own subshell:

```bash
bash -c 'for f; do (source "$f" && printf "%-26s %s\n" "$(basename "$f" .sh)" "$(description)"); done' _ "${files[@]}"
```

- Build the array from a single `find` with a `while read` loop, because bash 3.2 has no `mapfile`. Today's `list` runs one `find` per task.
- A subshell per task is required, because tasks and libs define generic names (`setup`, `start`, `stop`, `copy`, `status`, `run`).
- `make help` and `.github/scripts/task.sh list` need no change, because they already delegate.

### 5.3 Cost

Measured on the review machine:

| Approach | Time |
|---|---|
| Current `list` | 0.27 s |
| One `bash -c` per task | 0.40 s |
| One child with a subshell per task | 0.12 s |
| Plain sed of line 2 | 0.06 s |

macOS bash startup is slower, so use the single-child form.

### 5.4 Why not a `--describe` flag

- It shares the argument space with tasks that take positional arguments, such as `dev-copy`.
- Every task needs parsing boilerplate before `main`.
- The dispatcher still executes the file.
- An environment flag (`TASK_DESCRIBE=1`) avoids the collision but keeps the boilerplate.

The guard keeps `main` as the only entry point. As a bonus, tests can source a task and unit-test small functions such as `branchOf` and `isNewerThanLatestTag`.

### 5.5 Main risk

- `list` and `help` now run each file's top level.
- Today that is harmless: `source` of libs, `config`'s `cd`/`pwd` subshell, and `LABEL_FILTER`.
- Enforce it with tests (see 5.6).

### 5.6 Test changes

**`task.bats`**
- `add_task` writes a `description` function plus the guard.
- The "second line" test becomes "the description is what `description` prints".
- Add "list and help do not run the task": a task whose `main` touches a marker, and assert the marker is absent.
- Add "help prints usage when the task has one".
- Drop the line-2 comment, or keep it as an unparsed header. Keeping it invites drift.

The suite tests the functionality of the scripts. Repo-wide static checks, such as the format of the description, a guard on the last line, or the shape of a task's top level, are not part of it.

### 5.7 Requirements and arguments

`usage` can carry them as structured lines:
- `NAME  required|optional  text` for environment variables
- `<arg>  optional  text` for arguments

They can be validated at runtime:
- **Required variables:**
  - For each `required` variable, run the task with it unset (fakes on `PATH`) and expect exit 2 naming it.
  - This works generically, because every task calls `requireEnv` before any side effect.
- **Optional variables:**
  - `DC_SHELL`, `APP_BINARY`, `SOURCE`/`DESTINATION`, and `RELEASE_VERSION` in readme-lint and package are often read in libs.
  - Document them, and test only the required ones.

The `.github` adapters (`GITHUB_REF`, `GITHUB_OUTPUT`) can follow the same convention.

### 5.8 Trade-offs

| Gains | Costs |
|---|---|
| The text lives in code | About 8 lines of boilerplate per task across 36 files |
| It is testable | The "call `main` at the bottom" rule becomes a guarded call |
| It can carry structured requirements checked against `requireEnv` | `list` runs code |
| Tasks can be sourced for unit tests | One more convention to enforce |

### 5.9 Cheaper alternative

- If the only goal were showing lines 3 and later, have `help` print the whole leading comment block with sed.
- It costs nothing, but it cannot be validated.

### 5.10 What was implemented

- **Tasks:**
  - All 36 tasks have a `description` function, and the line-2 comment is gone.
  - 13 tasks have a `usage` function: the ones that take arguments or environment variables.
  - The last line of every task is `[[ "${BASH_SOURCE[0]}" != "$0" ]] || main`, with `"$@"` kept where the task takes arguments (`dev-copy`).
  - The text of a `usage` function is the information that was in the extra comment lines. Nothing new was documented.
- **Adapters:** both `.github` adapters follow the same convention. The `.github` dispatcher does not read them, because its `list` and `help` are answered by the core dispatcher.
- **Dispatcher (`scripts/task.sh`):**
  - `list` and `help <task>` source each task in a subshell of the dispatcher's own process and call its functions. No extra bash process is started.
  - `list --names` does not source anything.
  - The dispatcher's own `usage` function was renamed `printUsage`. A subshell inherits the dispatcher's functions, so the old name made every task look as if it had a `usage` function.
  - A task without a description makes `list` and `help` fail with "the task <name> has no description".
- **Help of a single task** (`task.sh help <task>`, and the alias `task.sh <task> --help` or `-h`):
  - It prints the description, a blank line, a `Usage: task.sh <task> [arguments]` line, and the sections of the usage.
  - The usage line shows the arguments: a required one as `<source>`, an optional one as `[<destination>]`.
  - The sections are Arguments, Environment variables and Requirements. A section with no entries is left out.
  - Each entry is `name`, `required` or `optional`, and the text. The text is wrapped to 80 columns, and the lines below the first are aligned with it.
  - A task without a `usage` function gets only the description and the usage line.
  - An example, for `dev-copy`:

    ```
    Copies a file, or the contents of a directory, into the running devcontainer.

    Usage: task.sh dev-copy <source> [<destination>]

    Arguments:
      <source>       required  the file or directory to copy; SOURCE is used when
                               there is no argument
      <destination>  optional  the directory in the devcontainer; DESTINATION is
                               used when there is no argument
    ```
- **Convention for the lines of a `usage` function:**
  - A line is `NAME  required|optional  text`, with two spaces between the parts. Indented lines below it continue its text.
  - A name in angle brackets is an argument, an upper-case name is an environment variable, and any other name, such as `git history` or `git tags`, is a requirement.
  - The dispatcher fails `help` on a line that does not fit, and names the line.
- **Overview and flags:**
  - `task.sh help`, `task.sh --help`, `task.sh -h` and `make help` print the tasks with their descriptions, and end with "Run 'task.sh help <task>' for the usage of a task."
  - The `.github` dispatcher hands `--help` and `-h` to the core dispatcher, so a task with an adapter shows its help instead of running the adapter.
- **Cost:** `list` takes about 0.11 s on this machine, against 0.27 s before. The old version started one `sed` per task.
- **Description change:** the `licenses` description absorbed its second comment line, "Writes the licenses ... to THIRD_PARTY_LICENSES, or nothing when there are no third-party modules." Every other description is word for word what it was.
- **Tests:**
  - `add_task` in `scripts/test/helpers.bash` writes a task with a `description` function, an optional `usage` function and the guard.
  - `scripts/test/task.bats` tests that:
    - the description comes from the function
    - `help` prints the usage line and the sections
    - a task without a usage function gets only the usage line
    - indented lines continue an entry
    - long text wraps to 80 columns
    - a malformed usage line fails `help`
    - `list` and `help` do not run the task
    - a task without a description fails both
    - `--help` and `-h` print the help instead of running the task, with and without a task
    - the overview ends with the pointer to `help <task>`
  - `.github/scripts/test/task.bats` tests that `--help` and `-h` reach the core dispatcher for a task with an adapter.
  - Breaking the wrapping, the `--help` alias, the order of the sections or the optional-argument brackets each fails a test.
  - Removing the guard from the helper fails four tests, including "list and help do not run the task".
- **Not done, on purpose:**
  - No repo-wide static checks of the description format, the guard on the last line, or the shape of a task's top level.
  - The runtime check of required variables from 5.7 is not implemented.

---

## 6. Other improvements

| Effort | Improvement | Where |
|---|---|---|
| small | `lookupTask` (formerly `taskFile` and `requireTask`) and `adapterFile` duplicate the find-unique logic and the name regex. Move them to a shared lib function. | `scripts/task.sh:12-18`, `.github/scripts/task.sh:8-15` |
| medium | There are two `latestTagVersion` functions with different meanings. One uses `git describe` (nearest reachable tag), the other the highest merged version with a shallow check. They can disagree. Pick one, in a lib. | `readme-lint.sh:18`, `resolve-version.sh:13` |
| small | The `COPYFILE_DISABLE` Darwin handling is duplicated, and `setup` (cd plus mkdir) is duplicated. | `package.sh:36` and `devcontainer.sh:61`; `package.sh:9` and `licenses.sh:10` |
| small | `release-notes-content` does its own environment check with a different message instead of `requireEnv`. | `release-notes-content.sh:7-12` |
| small | Inconsistent cwd handling. About 15 tasks `cd "$WORKSPACE_FOLDER"` although the dispatcher already does. Others (`fmt-lint`, `test`, `vet`, `changelog-*`, `check-*`, `resolve-version`) rely on the dispatcher, and the nested `bash scripts/task.sh` calls need it. Pick one rule. | `scripts/tasks/` |
| small | `changelog-unreleased` and `release-notes-content` duplicate the awk helpers `isVersionHeader` and `isLinkReference`. They could share an `awk -f` lib. Optional. | `scripts/tasks/release/` |
| small | The `.github` adapters silently ignore arguments passed to them. | `.github/scripts/tasks/release/` |
| small | `awk -v version="$RELEASE_VERSION"` interprets backslash escapes. `ENVIRON["RELEASE_VERSION"]` avoids that. | release tasks |
| small | Known open item: the shellcheck and bats commands in `pipeline.yaml` duplicate `scripts-lint` and `scripts-test`. The job also has no `pull_request` trigger and no macOS leg. The owner has run the suite on macOS by hand, and a macOS leg would repeat that on every change. | `pipeline.yaml:84-90` |
| aside | Not script code: the `test` job in `build.yaml` has no `setup-go`, so it uses the runner's preinstalled Go and not the `go.mod` version. | `build.yaml` |

---

## 7. Looked at and fine

<details>
<summary>Areas checked that are sound</summary>

- **Dispatcher name validation:** path traversal, spaces, uppercase, `-x`, duplicate names and loose files are all rejected with exit 2 and tested.
- **Exit statuses:** they propagate through both dispatchers and the adapters.
- **`requireEnv`:** correct.
- **`check-tag`:** it distinguishes a missing tag from a git error.
- **`resolve-version`:** its error paths are correct inside `if`/`elif` and `$(...)`, with explicit `|| exit`.
- **Changelog parsing:** the awk handling of Unreleased, link references and literal version matches is well covered.
- **`clean`:** it already guards empty values.
- **Fakes:**
  - Those for `go`, `docker`, `devcontainer`, `gofmt`, `bats` and `shellcheck` are faithful enough.
  - The fake `docker exec` actually runs `tar`.
- **Workflows:** they call scripts only through `.github/scripts/task.sh`, apart from the `pipeline.yaml` exception.
- **Makefile:** command-line variables do reach tasks as environment (verified). The Makefile is a consumer of the scripts, so the suite no longer checks its targets or shape.
- **`.gitignore`:** `!scripts/**/build` correctly keeps the `build` group folders tracked.
- **Dates and time zones:** no test depends on `TZ` or the date.

</details>

---

## 8. New features and improvements: a reusable build setup

**Goal:** use this setup as a reusable build script setup for different Go projects. It could be provided through shared workflows plus a distributable package, or added to the relevant repos.

**Design philosophy:** conventions over configuration, but provide a way to configure if needed. Every value gets a default derived from the project, and a documented override.

### 8.1 Separate the scripts from the project (blocking)

- **Today:**
  - `WORKSPACE_FOLDER` is derived from where the scripts live. `scripts/lib/config.sh` goes up two levels.
  - The tasks call `bash scripts/task.sh ...` by relative path.
  - That only works when the scripts sit at `<repo>/scripts`.
- **A fetched or installed package needs two separate things:**
  - **Project root:** the git top-level directory, or the current directory, with `WORKSPACE_FOLDER` as the override.
  - **Scripts location:** where the package is, used for nested task calls and for locating `lib/`.
- **Same coupling elsewhere:** the `.github` dispatcher and the adapters hardcode `$ROOT/scripts/task.sh` and `../../../../scripts/lib/env.sh`.

### 8.2 Replace project-specific values with derived defaults

| Today | Convention | Override |
|---|---|---|
| `BINARY_NAME` defaults to `dummy` (`config.sh:8`) | the last segment of the module path on the `module` line of `go.mod`, with a trailing `/vN` stripped; a main package in `cmd/<name>` uses `<name>` | `BINARY_NAME` |
| `./cmd` hardcoded in `lib/build.sh` and `tasks/build/licenses.sh` | `./cmd` if it exists, else `.` | `MAIN_PACKAGE` |
| `--ignore github.com/eirikur-ari/sandbox-go-workflow` in `licenses.sh:19` | the module line of `go.mod` | none needed |
| tags `integration` and `acceptance`, and `-run TestAcceptance` | the same names | `TEST_TAGS`, `ACCEPTANCE_TAGS`, `ACCEPTANCE_RUN` |
| `cp ... LICENSE README.md CHANGELOG.md` fails when one is missing, plus a stray `docs/` (see [1.3](#13-archives-contain-extra-files)) | ship whichever of those exist | `PACKAGE_FILES` |
| `TARGETS` is a bash array in `config.sh`, which cannot be set from the environment | the same four platforms | `TARGETS` as a space-separated string |
| `check-branch` allows `master` or a release branch | the default branch of the repo (`main` or `master`) | `DEFAULT_BRANCH` |
| `/home/sandbox/tmp` in `dev-copy` | the home directory of the container | `DESTINATION` |
| `go-licenses` version pinned inline | the same pin | `GO_LICENSES_VERSION` |

**Why the module path for the binary name**
- **Stable:** the `module` line is in `go.mod`, so it is the same on every machine and in CI.
- **No dependencies:** it needs no network or git remote.
- **Familiar:** it matches how `go install` names binaries.
- **Not always the repo name:**
  - A vanity path like `example.com/tools/foo` differs from the repository name.
  - The binary name is a product name, so `BINARY_NAME` overrides it.
- **Git repo name rejected:** it needs a remote URL, which a fresh `git init` lacks.
- **Directory name as a last resort:**
  - Use it only when `go.mod` is missing or has no `module` line.
  - It depends on where someone cloned the repo, and `/workspace` would give a binary called `workspace`.

**Also assumed today**, to be documented as conventions:
- Keep-a-Changelog format
- `v*` tags
- shields.io badges
- a single module with a single binary

Multi-binary or monorepo support would be a deliberate extension, for example a list in `MAIN_PACKAGE`.

### 8.3 Layered configuration

Order of precedence:

1. package defaults
2. a repo file such as `.tasks.env`
3. the environment
4. make variables

Two small additions help adopters:
- **`config` task:** prints the effective values and where each came from.
- **`doctor` task:** checks the tools (go, git, tar, shasum, shellcheck, bats, docker) and the bash version, with actionable messages.

The `usage` functions from [section 5](#5-usage-description-redesign) would list each task's variables, defaults and whether they are required.

### 8.4 Extension without forking

- **Local tasks:** let the dispatcher also search a project folder such as `scripts/tasks.local/<group>/`, so a repo can add tasks.
- **Overriding a shared task:**
  - Decide whether a local task of the same name wins.
  - Today duplicate names are errors, so that rule would have to change on purpose.
- **Optional groups:**
  - `dev` (devcontainer) and `release` (changelog and tags) assume things that many Go repos don't have, so they should be opt-in.
  - With a copied or fetched package, "installed" can simply mean that the folder is present.

### 8.5 Distribution

**Scripts**
- **Decided:** a dedicated repo with semver releases.
  - Consumers pin a version in a file such as `.tasks-version`.
  - A small bootstrap (about 20 lines) downloads the tarball, verifies its checksum, and runs from a cache directory.
- **Alternative:** copy `scripts/` into each repo with an update command. The copies will drift.

**Workflows**
- **Reusable workflows:**
  - Use `workflow_call` workflows in the shared repo, such as `build.yaml`, `candidate.yaml` and `quality.yaml`.
  - Reference them as `uses: org/repo/.github/workflows/build.yaml@v1`.
- **What they need:**
  - Inputs for things like the Go version file.
  - A way to fetch the same pinned scripts. A composite action `setup-tasks` that installs the pinned version is the cleanest.
- **Today's problem:** the workflows call `bash .github/scripts/task.sh` from the caller's own checkout, which stops working once the scripts are not in the caller's repo.

**Other decisions**
- **Make (decided):**
  - It is an optional front end.
  - Ship the Makefile as an includable fragment.
  - The dispatcher (`task.sh <task>`) stays the real interface, so repos without Make still work.
- **Scope (decided):**
  - One binary per repo, found as `./cmd` or the repo root.
  - Multi-binary is a deliberate extension later.
- **`init`:** a scaffold task that writes the Makefile include, the workflow stubs and `.tasks-version`.

### 8.6 Define the contract

Once other repos depend on this, a rename breaks them. Document the public surface and version it:

- task names
- environment variables
- exit codes (0, 1, and 2 for usage errors)
- output files (`build/dist/*`, `checksums.txt`, `release-notes.md`)
- the `GITHUB_OUTPUT` keys

Renaming a task or variable is a major version bump, and the package keeps its own changelog.

### 8.7 Fix these findings first

They matter more once other teams use the scripts:

| Finding | Reference |
|---|---|
| ✅ `clean` could delete outside the repo: fixed, it removes only `bin` and `build`. The check that `WORKSPACE_FOLDER` is a project remains, with 8.1 | [3.1](#-31-clean-could-delete-outside-the-repo) |
| absolute `DIST_DIR`, `BIN_DIR` and `APP_BINARY`, and `dev-copy` resolving relative paths against the repo root | 1.4, 1.5, 1.6 |
| packaging: the staging directory is not cleaned, so stale files end up in archives | [1.3](#13-archives-contain-extra-files) |
| the macOS and bash 3.2 gaps, including `sha256sum` in the tests | 2.1 to 2.3 |
| the fakes for `git` and `shasum` ignore their arguments, so wrong calls go unnoticed | 4.1 to 4.3 |

### 8.8 Testing a shared package

Keep the bats and fakes suite, which is a strength. Add two things:
- an end-to-end test against a tiny sample Go module that uses the real `go`
- a macOS leg in CI, because the suite has so far been run on macOS by hand (2026-12-03)

The fakes can drift from the real tools, and only a real run proves the scripts work on other projects.

### 8.9 Suggested order

1. Separate the scripts from the project, and remove the hardcoded values (8.1, 8.2).
2. Add layered configuration, the `config` task and the `doctor` task (8.3).
3. Fix the findings listed in 8.7.
4. Make the `dev` and `release` groups opt-in (8.4).
5. Add the end-to-end sample test and the macOS CI leg (8.8).
6. Pick the final distribution model, write the contract, and add reusable workflows and `init` (8.5, 8.6).
