# Build group refactor review

## About this review

Claude reviewed the build task group and its tests on 2026-12-30 (branch `cut-up-scripts`), after the tests of the group were migrated to the new test style.

- The review was read-only.
- The group is `scripts/lib/{config,platform,build,package}.sh`, `scripts/tasks/build/*.sh` and their bats tests.
- The findings come from reading the code. One was also checked by a mutation run: removing `LC_ALL=C` from the licenses sort makes the byte-order test fail under `en_US.utf8`, and it still passes under `C.UTF-8`.
- Nothing was run on macOS. Items that depend on macOS are marked **unconfirmed**.
- This file complements [scripts-review.md](scripts-review.md). It does not repeat what that file already says, and it links to it where the two overlap.

### State of the tests

- Every test of the build group uses the new test_helper style, with Given / When / Then and descriptions that start with "will".
- Tests of the group: `lib/{config,platform,build,package}.bats` and `tasks/build/{build,build-all,checksums,clean,licenses,package,package-all}.bats`.
- The whole suite passed when this was written: 203 `ok`, no `not ok`.

### At a glance

| ID | Effort | Finding | Where |
|---|---|---|---|
| R1 | small | The comment of `removeArtifacts` says `clean` follows `BIN_DIR` and `BUILD_DIR`; the code does not, by design | `tasks/build/clean.sh` |
| R2 | small | The library `setup` has the same name as the bats `setup` hook | `lib/package.sh`, `test/lib/package.bats` |
| R3 | small | `cd "$WORKSPACE_DIR"` is repeated in six tasks, and `setup` is duplicated | `tasks/build/*.sh`, `lib/package.sh` |
| R4 | medium | `lib/package.sh` relies on `set -e`, `lib/build.sh` uses `|| return` | `lib/package.sh`, `lib/build.sh` |
| R5 | small | `CONFIG_OVERRIDABLE_NAMES` is kept in step with the defaults by hand | `lib/config.sh` |
| R6 | small | Small leftovers in `lib/build.sh` | `lib/build.sh` |
| R7 | small | `checksums.bats` uses `sha256sum`, which macOS does not ship (**unconfirmed**) | `test/tasks/build/checksums.bats`, `test/fakes/shasum` |
| R8 | small | The same Given is repeated in three checksums tests | `test/tasks/build/checksums.bats` |
| R9 | small | Task tests repeat what the lib tests prove, and `build-all.bats` checks only a count | `test/tasks/build/build*.bats` |
| R10 | small | Test conventions that are not applied everywhere | `test/lib/build.bats`, `config.bats`, `platform.bats` |
| R11 | medium | The fake `go` is configured through inconsistently named variables (deferred) | `test/fakes/go` |
| R12 | small | A stale `THIRD_PARTY_LICENSES` stays in place when there are no licenses (deferred) | `tasks/build/licenses.sh` |
| R13 | small | Missing package tests for stale staging, the empty `docs/` entry and an absolute `DIST_DIR` | `test/lib/package.bats` |

---

## Code

### R1 The comment of `removeArtifacts` contradicts the code

- **Where:** `scripts/tasks/build/clean.sh`
- **Problem:**
  - The comment reads "Removes the bin and build directories, whatever BIN_DIR and BUILD_DIR are set to". The code is `rm -rf -- bin build`.
  - That is deliberate. [Review item 3.1](scripts-review.md#-31-clean-could-delete-outside-the-repo) made `clean` ignore both variables so that an override cannot reach another directory.
  - The comment can be read two ways. "Whatever they are set to" says the variables have no effect, but it reads as if the task cleans whatever they point at.
- **Suggestion:** reword the comment so it states the design, that the fixed directories are removed even when the variables point elsewhere.
- **Note:** the consequence is that a build with `BUILD_DIR=stuff` is not cleaned. 3.1 records that, and the tests deliberately do not cover it.

### R2 The library `setup` has the name of the bats hook

- **Where:** `scripts/lib/package.sh:9`, and every `setup` call in `scripts/test/lib/package.bats`
- **Problem:**
  - `lib/package.bats` sources the library inside its own `setup()` hook. The library's `setup` (move to the workspace, create the output directory) then replaces the hook of that name.
  - The tests call `setup` and mean the library function. A reader cannot tell which one a line refers to.
  - `tasks/build/licenses.sh` has a second `setup` with the same two lines and a different directory, and `tasks/release/release-notes-content.sh` has a third, which does something else.
- **Suggestion:** give the library function a name that says what it does. The name is the owner's choice.

### R3 `cd "$WORKSPACE_DIR"` is repeated in six tasks

- **Where:**
  - `main` in `build.sh`, `build-all.sh`, `clean.sh` and `checksums.sh`
  - `setup` in `lib/package.sh` and `tasks/build/licenses.sh`
- **Problem:**
  - The same line appears six times. [Item 6 of the main review](scripts-review.md#6-other-improvements) says that about 15 tasks do this while the dispatcher already does it, and asks for one rule.
  - The tests run the scripts directly with `run_script` from outside the workspace, so the `cd` is what they exercise.
- **Suggestion:** decide the rule first, then clean up `setup`. The `mkdir -p` in `setup` stays: `createArchive` fails when the output directory is missing, and `licenses.sh` needs the package directory.

### R4 Error handling differs between the two libraries

- **Where:** `scripts/lib/package.sh` (`packageTarget`, `packageAll`) against `scripts/lib/build.sh` (`buildHost`, `buildAll`)
- **Problem:**
  - `lib/build.sh` stops with `|| return`.
  - `packageTarget` runs `stagePackage` and then `createArchive` with no `|| return`. It stops only because the tasks run under `set -e`.
  - Called without `set -e`, as the lib tests do, a failed `stagePackage` does not stop `createArchive`. It would archive whatever is in the staging directory. That is the stale-files bug of [item 1.3](scripts-review.md#13-archives-contain-extra-files) in another form.
- **Suggestion:** use one style in both libraries, and cover it with a lib test that calls `packageTarget` without `set -e`.

### R5 `CONFIG_OVERRIDABLE_NAMES` is kept in step by hand

- **Where:** `scripts/lib/config.sh`
- **Problem:**
  - The list of overridable names and the defaults below it must match. The file comment says so, and nothing checks it besides the config tests.
  - [Item 8](scripts-review.md#8-new-features-and-improvements-a-reusable-build-setup) already discusses this file for the reusable setup.
- **Suggestion:** derive the list from the defaults, or add a test that compares the two.

### R6 Small leftovers in `lib/build.sh`

- `gobuild` is the only function in the file without a comment.
- There are two blank lines before `buildHost`.
- `./cmd` is hardcoded here and in `licenses.sh` (the item 8 table lists it).

---

## Tests

### R7 `checksums.bats` depends on `sha256sum` (unconfirmed)

- **Where:** `scripts/test/tasks/build/checksums.bats:47`, `scripts/test/fakes/shasum`
- **Problem:**
  - The fake `shasum` forwards to `sha256sum`, and the test runs `sha256sum --check`.
  - macOS has no `sha256sum` unless coreutils is installed. On a Mac without it these tests fail, and macOS is the platform the scripts are developed on.
  - **Unconfirmed:** it is not known whether the owner's machine has `sha256sum`.
- **Suggestion:** use `shasum -a 256 --check` in the test, which both platforms have. The fake could then call whichever tool exists.

### R8 The same Given appears in three checksums tests

- **Where:** `scripts/test/tasks/build/checksums.bats`
- **Problem:** three tests create the same `$DIST_DIR` with `a.tar.gz` and `b.tar.gz`.
- **Suggestion:** a seed helper in the style of the `_seed_dummy_*` helpers, or the same lines in `setup`. The tests for the missing directory and for no archives must not use it.

### R9 Task tests repeat the lib tests

- **Where:** `scripts/test/tasks/build/build.bats`, `build-all.bats`, `scripts/test/lib/build.bats`
- **Problem:**
  - "Will build binary for current platform" and "will build binary for every platform type" exist at both levels, with the same failure tests.
  - What only the task level proves is that the script moves into the workspace first. The tests start outside it and look at `$WORKSPACE_DIR/bin`.
  - `build-all.bats` asserts only `assert_file_count 4`, not which four binaries exist. `package-all.bats` had the same gap and now checks every name.
- **Suggestion:** keep one task-level test per task for the success path, make it check the binary paths, and keep the failure case that shows propagation.

### R10 Conventions not applied everywhere

| File | Item |
|---|---|
| `test/lib/build.bats` | `local` declarations sit in Then, not Given |
| `test/lib/config.bats` | test names do not start with "will", one has a stray comma, and an `assert_equal` calls `$(cd ... && pwd)` in the assertion |
| `test/lib/platform.bats` | the typo "overrite", and `<os>-<arch>` placeholders in a name, against the rule that names are plain sentences |
| several | "platform type" is used where "platform" is meant |

### R11 The fake `go` is configured through inconsistent variables (deferred)

- **Where:** `scripts/test/fakes/go`, and every test that sets one of its variables
- **Problem:**
  - The variables are `FAKE_GOOS`, `FAKE_GOARCH`, `GO_ENV_FAIL`, `GO_RUN_FAIL`, `GO_BUILD_FAIL`, `GO_BUILD_FAIL_FOR`, `GO_VET_FAIL` and `GO_TEST_FAIL`. The prefixes differ and nothing in `test_helper` documents them. The old `helpers.bash` documented them in a header.
  - Licenses used to be configured the same way, through `FAKE_LICENSE_FILES`. They now work like `goroot`: a test seeds files under `$TEST_TMP/go-licenses` and the fake copies them to the save path.
- **Suggestion:** one prefix, and one place that documents the variables. The owner has decided to do this in the refactor phase.

### R12 A stale `THIRD_PARTY_LICENSES` stays in place (deferred)

- **Where:** `scripts/tasks/build/licenses.sh`, `writeLicensesIfAny`
- **Problem:** when there are no third-party licenses, the script prints "nothing to write" and returns. A file written by an earlier run stays and would be packaged. No test pins either behavior.
- **Suggestion:** decide whether the script removes the old file, then add the test. It is related to [item 1.3](scripts-review.md#13-archives-contain-extra-files).

### R13 Missing package tests

- **Where:** `scripts/test/lib/package.bats`
- **Problem:** there is no test for stale files in the staging directory, for the empty `docs/` entry ([item 1.3](scripts-review.md#13-archives-contain-extra-files)), or for an absolute `DIST_DIR` ([item 1.4](scripts-review.md#14-an-absolute-dist_dir-or-bin_dir-breaks-packaging)).
- **Suggestion:** write them first, see them fail, then fix the code.

---

## Suggested order

1. R13 and R4, with 1.3 and 1.4: failing tests first, then the fixes.
2. R3 and R2: decide the `cd` rule, then rename and merge the `setup` functions.
3. R1, R5 and R6: small cleanups that do not change behavior.
4. R7 to R10: test cleanups, in any order. R7 first if the suite is run on macOS without coreutils.
5. R11 and R12: the deferred items, once the rest is in place.

## Already done in the test migration

- Test descriptions start with "will" and use plain sentences, without variable names.
- Assertions that called functions or built their expected text were simplified in `licenses.bats`. The expected `THIRD_PARTY_LICENSES` is the fixture `fixtures/THIRD_PARTY_LICENSES`.
- The shared seed helpers are in `test_helper/common-setup.bash`: `_seed_dummy_packaged_files`, `_seed_dummy_binary` and `_seed_dummy_binaries`. `_seed_dummy_workspace` is local to `lib/package.bats`, and `_seed_third_party_license_file` is local to `licenses.bats`.
- `skip_test_unless_os_is` is in `common-setup.bash`. The new assertions `assert_file_not_exists` and `assert_contains_in_order` are in `assertions.bash`.
- The macOS-only tests of `createArchive` for `.DS_Store` and extended attributes exist, and they skip elsewhere.
