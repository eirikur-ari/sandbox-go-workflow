# Scripts review

Review of the task scripts and their test setup, done by an Opus review agent on 2026-12-02 (branch `cut-up-scripts`). The review was read-only. The findings below are the agent's, and they have not all been re-checked independently. Items marked "unconfirmed" could not be proven on the review machine.

**Commands run:** `shellcheck -x` on all 58 script, helper and fake files gave no findings. `bats --recursive scripts/test .github/scripts/test` passed 223 of 223. `make scripts` passed. `bash scripts/task.sh list`, `help <task>`, `list --bogus` and `help build extra` all exit 0. `.github/scripts/task.sh list` matches the core list. The agent ran 10 mutation experiments and repros in a copy under `/tmp`, and changed nothing in the repo. There is no bash 3.2 or bsdtar binary on the review machine, so the macOS findings are reasoned from the code, not executed.

## 1. Bugs and correctness

1. **`scripts/tasks/build/build.sh:3` and `build-all.sh:3` say "Stamps RELEASE_VERSION into the binary when it is set", but nothing does.** `scripts/lib/build.sh:11` has the version variable commented out and `:14` passes only `-ldflags "-s -w"`. `build.yaml` sets `RELEASE_VERSION` for release builds, so release binaries come out unstamped, and no test notices. The commented module path (`github-workflow-sandbox/samples/...`) is not the `go.mod` module (`github.com/eirikur-ari/sandbox-go-workflow`), and there is no `releaseVersion` in the Go code. Fix: implement `-X <module>/...releaseVersion=$RELEASE_VERSION` and assert it in `build.bats`, or remove the claim from both descriptions.
2. **`scripts/lib/readme-lint.sh:33-41`: with a tag but no changelog release, the release-badge lint fails.** Repro: an `## [Unreleased]`-only changelog, tag `v1.0.0` and badge `v1.0.0` gives "no release found in the changelog", exit 1. Line 34 `|| return` aborts even though the tag version is valid. The friendly message at lines 38-40 is effectively dead code, reachable only with `RELEASE_VERSION=" "` (confirmed). Fix: `changelog_version=$(...) || changelog_version=""` and let the emptiness check decide. The test at `readme-lint-release-badge.bats:67-74` currently pins the wrong message.
3. **`scripts/lib/package.sh:24` ships extra files in every archive.** `mkdir -p "$PACKAGE_DIR/docs"` (the `cp` is commented out at line 26) puts an empty `docs/` in each archive. `createArchive` then tars `*` of a staging directory that is never cleaned, so stale files go out too. Repro: a `build/package/old-binary` left over produced an archive with `CHANGELOG.md docs/ dummy LICENSE old-binary README.md`. A related inconsistency: `THIRD_PARTY_LICENSES` is shipped only if `licenses` happened to run earlier and `clean` has not run since. `licenses` is not a prerequisite of `package` or `package-all`, and CI never runs it. Fix: recreate a fresh staging directory per target (`rm -rf "${PACKAGE_DIR:?}"; mkdir -p`) and either make licenses part of packaging or drop it.
4. **`scripts/lib/package.sh:17`: an absolute `DIST_DIR` breaks packaging.** `archivePath` always prefixes `$WORKSPACE_FOLDER/`. Repro: `DIST_DIR=/tmp/dist.X` gives `tar: /tmp/pk.X//tmp/dist.X/...: Cannot open`, exit 2. `scripts/tasks/quality/acceptance-test.sh:42` has the same problem with `BIN_DIR`. `config.sh` says every value can be overridden. Fix: prefix only when the path is relative, or document "relative to workspace" and reject absolute values.
5. **`scripts/tasks/quality/acceptance-test.sh:36-37,50`: a relative `APP_BINARY` fails.** It passes the `-x` check (cwd is the workspace), but `go test` runs `cmd/main_acceptance_test.go`, and its `exec.Command(binary)` resolves relative to `cmd/`, so the binary is not found. Confirmed by reading, not executed. Fix: make the path absolute in `binaryUnderTest`.
6. **`scripts/tasks/dev/dev-copy.sh:11` with `scripts/task.sh:81`: relative paths resolve against the workspace, not the caller's directory**, because the dispatcher `cd`s before running the task. Repro (temp copy): from `cmd/`, `bash ../scripts/task.sh dev-copy main.go` gives "does not exist: main.go", exit 2. Fix: make `SOURCE` absolute in the dispatcher or task (for example export the caller's `PWD` as `CALLER_DIR`), or document it.
7. **`scripts/task.sh:22`: `list` order depends on the locale.** It uses `sort` without `LC_ALL=C` and sorts names that still have `.sh` on them. Confirmed: C and `en_US.UTF-8` place `checksums` and `coverage-summary` differently, so macOS and Linux output differ. Fix: `sed 's#\.sh$##' | LC_ALL=C sort`.
8. **`scripts/task.sh:92-93`: extra or unknown arguments are silently accepted.** `list --bogus` prints the full list with exit 0, and `help build extra` exits 0, against the exit-2 usage convention. `list` and `help` also could not be run as task names if a task were ever called that (not enforced). Fix: reject unknown options or extra arguments with exit 2, and add a layers check for reserved names.
9. **`scripts/tasks/build/checksums.sh:10`**: `> checksums.txt` truncates or creates the file before `shasum` fails on a missing glob, leaving an empty `checksums.txt`. Fix: write to a temp file and `mv`, or check the glob first.
10. **`Makefile:11`, `all:`**: under `make -j`, `clean` runs concurrently with `build` and `package`. List order is only honoured serially. Fix: add `.NOTPARALLEL:` and extend the Makefile-shape regex in `layers.bats:50` to allow it.
11. **`scripts/task.sh:72`: `help <task>` prints only line 2**, so the "Requires RELEASE_VERSION" and arguments lines cannot be discovered without opening the file. Covered by the redesign in section 5.
12. FYI: `README.md` has no badges, so `readme-lint-go-badge` fails on this repo today (ran it, exit 1). These tasks are not wired into CI.

## 2. macOS bash 3.2 and BSD compatibility

1. **The tests use GNU `sha256sum`**: `scripts/test/fakes/shasum:3` and `checksums.bats:12` (`sha256sum --check --quiet`). It is not part of older macOS base systems; whether the latest macOS ships it is unconfirmed. The fake also replaces the real `shasum`, which exists on both macOS and Ubuntu runners as a perl script. Fix: delete the fake and verify with `shasum -a 256 -c checksums.txt`.
2. **Bats assertions on bash older than 4.1 (unconfirmed, no 3.2 binary on the review machine).** Bash 4.1 NEWS says "[[ and (( are now subject to set -e". Under bash 3.2, the 75 bare `[[ ... ]]` assertions that are not the last line of a test cannot fail it (for example `task.bats:17-18`, `dev-copy.bats:8`). If bats runs under `/bin/bash` on macOS, much of the suite silently weakens. Fix: append `|| false`, use `[ ]`, or document and require bats under bash 4.1 or newer.
3. **Darwin-only branches never run anywhere**: `package.sh:36-37` (`COPYFILE_DISABLE`, `--no-xattrs`, `--exclude`) and `devcontainer.sh:61-63`. Mutations of `--no-xattrs` to `--no-such-flag`, and removing `export COPYFILE_DISABLE=1`, both pass the suite. Fix: a fake `uname` printing Darwin plus a tar-args assertion, and/or a `macos-latest` leg in the pipeline `scripts` job running the scripts with `/bin/bash`.
4. **`resolve-version.sh:32` `sort -V` and `fakes/git:10` `sort -rV` (unconfirmed)**: BSD sort on current macOS supports `-V`; the old GNU 5.93 sort shipped on early macOS did not. Low risk, but only a macOS CI run would prove it. The same applies to bwk-awk handling of `[^]]` in the changelog awk scripts (unconfirmed, believed fine).
5. Looked at and believed fine for 3.2 and BSD (reasoning only): `+=` arrays, `${#missing[@]}` under `set -u` (never expands an empty `"${arr[@]}"`), `${!name}`, `${*: -1}`, `"${!args[@]}"`, here-strings, process substitution, unquoted `=~` regexes, `find -mindepth/-maxdepth/-quit`, `sed -n '/re/{s///p;q;}'`, `wc -l` padding inside `[ -eq ]`, `tar -C`/`-O`/`--`, `mktemp -d`, GNU make 3.81 `target: ; @cmd`. No `local x=$(...)` masking exists anywhere. Errexit inside `$(...)` is off in both 3.2 and 5.x (no `inherit_errexit`); every function used in `$(...)` or `if`/`||` contexts already uses explicit `|| return` or `|| exit`, which is correct.

## 3. Security

1. **`scripts/tasks/build/clean.sh:11` with `scripts/lib/config.sh:6`: `clean` can delete outside the repo.** Repro: `WORKSPACE_FOLDER=/tmp/victim make clean` removed `/tmp/victim/build` and `/tmp/victim/bin`. `make clean WORKSPACE_FOLDER=$V/ws BUILD_DIR=../outside` deleted `$V/outside`. `WORKSPACE_FOLDER` is a generic name inherited from any environment, and nested `bash scripts/task.sh ...` calls then run the other directory's dispatcher. `${VAR:?}` only guards against empty, and `:=` already turns empty into the default. Fix: in `config.sh`, check that `WORKSPACE_FOLDER` contains `scripts/task.sh` (or `go.mod`); in `clean`, refuse absolute paths or `..` in `BIN_DIR` and `BUILD_DIR`.
2. Workflows: no untrusted `${{ }}` is interpolated into `run:` in any step that calls scripts. `inputs.version` and step outputs reach scripts via `env:` (`REQUESTED_VERSION`, `RELEASE_VERSION`). The resolve-version adapter cannot inject extra `GITHUB_OUTPUT` lines, because `version` must equal a single-line changelog header. The scratchpad expressions evaluate to booleans or a sha. Actions are SHA-pinned and `persist-credentials: false` is set, except the codecov job's checkout in `quality.yaml` (not script related).

## 4. Test-suite weaknesses (each mutation confirmed in a temp copy)

1. **`fakes/git` `tag` ignores its arguments and always sorts newest first.** Removing `--sort=-v:refname` or `--merged HEAD` from `resolve-version.sh`: not caught. Real git without `--sort` lists alphabetically (`v1.10.0` before `v1.9.0`), so the "compared by number" test cannot protect this. Fix: the fake should return tags in the given order unless `--sort=-v:refname` is present, and a test should assert the exact `git tag ...` line in `git.log`.
2. **`fakes/git` `rev-parse` ignores its argument.** Changing `--is-shallow-repository` to `--is-bare-repository`: not caught. Assert the call in `git.log`.
3. **`fakes/shasum` drops two arguments blindly.** `-a 256` to `-a 1`: not caught. See section 2, item 1.
4. **The license-order test only works under some locales.** Removing `LC_ALL=C` from `licenses.sh` is caught under `en_US.UTF-8` but not caught under C or C.UTF-8, which is the GitHub runner default, so it can never fail in CI. Fix: run that test with `LC_ALL=en_US.UTF-8` (skip if `locale -a` lacks it).
5. **Package tests only check that expected entries exist.** Adding junk to the staging directory: not caught, which is how the `docs/` and stale-file bug in 1.3 goes unnoticed. Fix: compare the full sorted `tar -tzf` listing.
6. **Adapter tests start with empty `GITHUB_OUTPUT` and `GITHUB_STEP_SUMMARY`.** `>>` to `>`: not caught. Pre-seed a line and assert it survives.
7. Darwin branches are untested (section 2, item 3).
8. Missing cases:
   - release badge with a tag only (bug 1.2)
   - relative `APP_BINARY`
   - `dev-copy` from a subdirectory
   - `list --bogus` and `help a b` exit 2
   - absolute `DIST_DIR` and `BIN_DIR`
   - `RELEASE_VERSION` stamping
   - `check-changelog` "no Unreleased section" asserts only status 1, the same status as "has entries"; assert the message
   - a test that `list` and `help` never execute a task (needed once descriptions become code)
9. Fragile but currently fine: `! grep ...` at `dev-stop.bats:12`, `dev-destroy.bats:12` and `scripts-lint.bats:15` only works because it is the last line, since `!` is exempt from errexit. Use `run ! grep` or `|| false`.

## 5. Usage-description redesign

The owner's idea: stop using a comment on line 2 for a task's usage description, and provide it through functions inside the task scripts.

**Recommended design:** a conventional `description` function, an optional `usage` function, and a source guard as the last line. Each task stays a `main`-driven script, so tasks can be sourced to ask for their text without running them.

Sketch for `scripts/tasks/release/check-tag.sh` (a prototype applied to all 36 tasks in `/tmp` passed shellcheck):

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

- Use `!= ... ||` (or an `if` block), not `[[ == ]] && main`. With `&&`, sourcing returns 1, which under the task's own `set -e` kills the sourcing shell and makes `source f && description` skip. Verified: with the `||` form, sourcing returns 0 and executing still runs `main` with its exit status. `BASH_SOURCE` and `$0` behave the same in bash 3.2.
- **Dispatcher:**
  - `help <task>`: `bash -c 'source "$1" && description && { ! declare -F usage >/dev/null || usage; }' _ "$file"`.
  - `list`: one child bash that sources each file in its own subshell: `bash -c 'for f; do (source "$f" && printf "%-26s %s\n" "$(basename "$f" .sh)" "$(description)"); done' _ "${files[@]}"`. Build the array from a single `find` with a `while read` loop (bash 3.2 has no `mapfile`); today's `list` runs one `find` per task.
  - The subshell per task is required because tasks and libs define generic names (`setup`, `start`, `stop`, `copy`, `status`, `run`).
  - `make help` and `.github/scripts/task.sh list` need no change; they already delegate.
- **Cost (measured on the review machine):**

  | Approach | Time |
  |---|---|
  | Current `list` | 0.27 s |
  | One `bash -c` per task | 0.40 s |
  | One child with a subshell per task | 0.12 s |
  | Plain sed of line 2 | 0.06 s |

  macOS bash startup is slower, so use the single-child form.
- **Why not `--describe`:** it shares the argument space with tasks that take positional arguments (`dev-copy`), every task needs parsing boilerplate before `main`, and the dispatcher still executes the file. An environment flag (`TASK_DESCRIBE=1`) avoids the collision but keeps the boilerplate. The guard keeps `main` as the only entry point. As a bonus, tests can source a task and unit-test small functions (`branchOf`, `isNewerThanLatestTag`).
- **Main risk:** `list` and `help` now run each file's top level. Today that is harmless: `source` of libs, `config`'s `cd`/`pwd` subshell, and `LABEL_FILTER`. Enforce it with tests.
- **`layers.bats` changes:**
  - Replace "describes itself on its second line" with: for each task, `run bash -c 'source "$1" && description' _ "$file"`, then expect status 0, exactly one line, matching `^[A-Z].+\.$`.
  - Add "the last line of every task is the guard".
  - Add "the top level of a task holds only the shebang, comments, `set`, `source` and function definitions": a `grep -vE` shape check like the Makefile one.
  - Add "sourcing a task runs nothing": source with the fakes on `PATH` and assert no fake log files appear and no output.
  - Drop the line-2 comment, or keep it as an unparsed header; keeping it invites drift.
- **`task.bats` changes:** `add_task` writes a `description` function plus the guard. The "second line" test becomes "the description is what `description` prints". Add "list and help do not run the task" (a task whose `main` touches a marker; assert it is absent) and "help prints usage when the task has one".
- **Requirements and arguments:** yes, carry them in `usage` as structured lines: `NAME  required|optional  text` for environment variables, `<arg>  optional  text` for arguments. They can be validated:
  - Statically: every `requireEnv X` in a task file must appear as `X required` in its usage, and every `required` line must have a `requireEnv`. This is exact once `release-notes-content.sh:7-12` is switched to `requireEnv`.
  - At runtime: for each `required` variable, run the task with it unset (fakes on `PATH`) and expect exit 2 naming it. This works generically because every task calls `requireEnv` before any side effect.
  - Optional variables (`DC_SHELL`, `APP_BINARY`, `SOURCE`/`DESTINATION`, `RELEASE_VERSION` in readme-lint and package) are often read in libs, so a grep-based parity check would be approximate. Document them, and test only the required ones.
  - The `.github` adapters (`GITHUB_REF`, `GITHUB_OUTPUT`) can follow the same convention.
- **Trade-offs:**
  - Gains: the text lives in code, it is testable, it can carry structured requirements that are checked against `requireEnv`, and tasks can be sourced for unit tests.
  - Costs: about 8 lines of boilerplate per task across 36 files; the "call `main` at the bottom" rule becomes a guarded call; `list` runs code; one more convention to enforce.
- **Cheaper alternative**, if the only goal were showing lines 3 and later: have `help` print the whole leading comment block with sed. It costs nothing, but it cannot be validated.

## 6. Other improvements

- (small) `taskFile` (`scripts/task.sh:12-18`) and `adapterFile` (`.github/scripts/task.sh:8-15`) duplicate the find-unique logic and the name regex; move them to a shared lib function.
- (medium) There are two `latestTagVersion` functions with different meanings. `readme-lint.sh:18` uses `git describe` (nearest reachable tag); `resolve-version.sh:13` uses the highest merged version, with a shallow check. They can disagree; pick one in a lib.
- (small) The `COPYFILE_DISABLE` Darwin handling is duplicated in `package.sh:36` and `devcontainer.sh:61`, and `setup` (cd plus mkdir) is duplicated in `package.sh:9` and `licenses.sh:10`.
- (small) `release-notes-content.sh:7-12` does its own environment check with a different message instead of `requireEnv`.
- (small) Inconsistent cwd handling: about 15 tasks `cd "$WORKSPACE_FOLDER"` although the dispatcher already does, while others (`fmt-lint`, `test`, `vet`, `changelog-*`, `check-*`, `resolve-version`) rely on the dispatcher, and the nested `bash scripts/task.sh` calls need it. Pick one rule.
- (small) `changelog-unreleased` and `release-notes-content` duplicate the awk helpers `isVersionHeader` and `isLinkReference`. They could share an `awk -f` lib; optional.
- (small) The `.github` adapters silently ignore arguments passed to them.
- (small) `awk -v version="$RELEASE_VERSION"` interprets backslash escapes; `ENVIRON["RELEASE_VERSION"]` avoids that.
- (small, known open item) `pipeline.yaml:84-90` duplicates `scripts-lint` and `scripts-test`. The job also has no `pull_request` trigger and no macOS leg; a macOS leg is the only way to prove the bash 3.2 and BSD requirement.
- (aside, not script code) `build.yaml`'s `test` job has no `setup-go`, so it uses the runner's preinstalled Go and not the `go.mod` version.

## 7. Looked at and fine

The dispatcher's name validation and unknown-name handling are sound: path traversal, spaces, uppercase, `-x`, duplicate names and loose files are all rejected with exit 2 and tested. Exit statuses propagate through both dispatchers and the adapters. `requireEnv` is correct. `check-tag` distinguishes a missing tag from a git error. `resolve-version`'s error paths are correct inside `if`/`elif` and `$(...)` (explicit `|| exit`). The changelog awk parsing (Unreleased, link references, literal version match) is well covered. `clean` already guards empty values. The fakes for `go`, `docker`, `devcontainer`, `gofmt`, `bats` and `shellcheck` are faithful enough, and the fake `docker exec` actually runs `tar`. Workflows call scripts only through `.github/scripts/task.sh`, apart from the `pipeline.yaml` exception. Makefile `.PHONY`, target and task parity, and prerequisite checks are enforced by `layers.bats`, and command-line variables do reach tasks as environment (verified). `.gitignore`'s `!scripts/**/build` correctly keeps the `build` group folders tracked. No test depends on `TZ` or the date.

## 8. New features and improvements: a reusable build setup

Goal: use this setup as a reusable build script setup for different Go projects, either through shared workflows plus a distributable package, or by adding it to the relevant repos. The design philosophy is **conventions over configuration, but provide a way to configure if needed**: every value gets a default derived from the project, and a documented override.

### 8.1 Separate the scripts from the project (blocking)

`WORKSPACE_FOLDER` is derived from where the scripts live (`scripts/lib/config.sh` goes up two levels), and the tasks call `bash scripts/task.sh ...` by relative path. That only works when the scripts sit at `<repo>/scripts`. A fetched or installed package needs two separate things:

- **Project root:** the git top-level directory, or the current directory, with `WORKSPACE_FOLDER` as the override.
- **Scripts location:** where the package is, used for nested task calls and for locating `lib/`.

The `.github` dispatcher and the adapters have the same coupling: they hardcode `$ROOT/scripts/task.sh` and `../../../../scripts/lib/env.sh`.

### 8.2 Replace project-specific values with derived defaults

| Today | Convention | Override |
|---|---|---|
| `BINARY_NAME` defaults to `dummy` (`config.sh:8`) | the last segment of the module path on the `module` line of `go.mod`, with a trailing `/vN` stripped; a main package in `cmd/<name>` uses `<name>` | `BINARY_NAME` |
| `./cmd` hardcoded in `lib/build.sh` and `tasks/build/licenses.sh` | `./cmd` if it exists, else `.` | `MAIN_PACKAGE` |
| `--ignore github.com/eirikur-ari/sandbox-go-workflow` in `licenses.sh:19` | the module line of `go.mod` | none needed |
| version stamping commented out, with a stale module path (see 1.1) | `-X main.version=$RELEASE_VERSION` | `VERSION_VAR` |
| tags `integration` and `acceptance`, and `-run TestAcceptance` | the same names | `TEST_TAGS`, `ACCEPTANCE_TAGS`, `ACCEPTANCE_RUN` |
| `cp ... LICENSE README.md CHANGELOG.md` fails when one is missing, plus a stray `docs/` (see 1.3) | ship whichever of those exist | `PACKAGE_FILES` |
| `TARGETS` is a bash array in `config.sh`, which cannot be set from the environment | the same four platforms | `TARGETS` as a space-separated string |
| `check-branch` allows `master` or a release branch | the default branch of the repo (`main` or `master`) | `DEFAULT_BRANCH` |
| `/home/sandbox/tmp` in `dev-copy` | the home directory of the container | `DESTINATION` |
| `go-licenses` version pinned inline | the same pin | `GO_LICENSES_VERSION` |

**Why the module path for the binary name.** The `module` line is in `go.mod`, so it is the same on every machine and in CI, needs no network or git remote, and matches how `go install` names binaries. It can differ from the repository name (for example a vanity path like `example.com/tools/foo`), and the binary name is a product name, so `BINARY_NAME` overrides it. The git repo name is not used because it needs a remote URL, which a fresh `git init` lacks. The workspace directory name is only a last-resort fallback when `go.mod` is missing or has no `module` line, because it depends on where someone cloned the repo (`/workspace` would give a binary called `workspace`).

Also assumed today, to be documented as conventions: Keep-a-Changelog format, `v*` tags, shields.io badges, and a single module with a single binary. Multi-binary or monorepo support would be a deliberate extension, for example a list in `MAIN_PACKAGE`.

### 8.3 Layered configuration

Order of precedence: package defaults, then a repo file such as `.tasks.env`, then the environment, then make variables. Two small additions help adopters:

- a `config` task that prints the effective values and where each came from
- a `doctor` task that checks the tools (go, git, tar, shasum, shellcheck, bats, docker) and the bash version, with actionable messages

The `usage` functions from section 5 would list each task's variables, defaults and whether they are required.

### 8.4 Extension without forking

- **Local tasks:** let the dispatcher also search a project folder such as `scripts/tasks.local/<group>/`, so a repo can add tasks.
- **Overriding a shared task:** decide whether a local task of the same name wins. Today duplicate names are errors, so that rule would have to change on purpose.
- **Optional groups:** `dev` (devcontainer) and `release` (changelog and tags) assume things that many Go repos don't have, so they should be opt-in. With a copied or fetched package, "installed" can simply mean that the folder is present.

### 8.5 Distribution

- **Scripts:**
  - **Decided:** a dedicated repo with semver releases. Consumers pin a version in a file such as `.tasks-version`. A small bootstrap (about 20 lines) downloads the tarball, verifies its checksum, and runs from a cache directory.
  - The simpler alternative is to copy `scripts/` into each repo with an update command, but the copies will drift.
- **Workflows:**
  - Reusable `workflow_call` workflows in the shared repo, such as `build.yaml`, `candidate.yaml` and `quality.yaml`, referenced as `uses: org/repo/.github/workflows/build.yaml@v1`.
  - They need inputs for things like the Go version file, and they must fetch the same pinned scripts. A composite action `setup-tasks` that installs the pinned version is the cleanest way.
  - Today they call `bash .github/scripts/task.sh` from the caller's own checkout, which stops working once the scripts are not in the caller's repo.
- **Make (decided):** an optional front end. Ship the Makefile as an includable fragment. The dispatcher (`task.sh <task>`) stays the real interface, so repos without Make still work.
- **Scope (decided):** one binary per repo, found as `./cmd` or the repo root. Multi-binary is a deliberate extension later.
- **`init`:** a scaffold task that writes the Makefile include, the workflow stubs and `.tasks-version`.

### 8.6 Define the contract

Once other repos depend on this, a rename breaks them. Document the public surface and version it:

- task names
- environment variables
- exit codes (0, 1, and 2 for usage errors)
- output files (`build/dist/*`, `checksums.txt`, `release-notes.md`)
- the `GITHUB_OUTPUT` keys

Renaming a task or variable is a major version bump, and the package keeps its own changelog.

### 8.7 Fix these findings from sections 1 to 4 first

They matter more once other teams use the scripts:

- the `clean` guard: it can delete outside the repo when `WORKSPACE_FOLDER` is set wrongly (3.1)
- absolute `DIST_DIR`, `BIN_DIR` and `APP_BINARY`, and `dev-copy` resolving relative paths against the repo root (1.4, 1.5, 1.6)
- packaging: the staging directory is not cleaned, so stale files end up in archives (1.3)
- version stamping claims to work and does not (1.1)
- the macOS and bash 3.2 gaps, including `sha256sum` in the tests (2.1 to 2.3)
- the fakes for `git` and `shasum` ignore their arguments, so wrong calls go unnoticed (4.1 to 4.3)

### 8.8 Testing a shared package

Keep the bats and fakes suite, which is a strength. Add two things:

- an end-to-end test against a tiny sample Go module that uses the real `go`
- a macOS leg in CI

The fakes can drift from the real tools, and only a real run proves the scripts work on other projects.

### 8.9 Suggested order

1. Separate the scripts from the project, and remove the hardcoded values (8.1, 8.2).
2. Add layered configuration, the `config` task and the `doctor` task (8.3).
3. Fix the findings listed in 8.7.
4. Make the `dev` and `release` groups opt-in (8.4).
5. Add the end-to-end sample test and the macOS CI leg (8.8).
6. Pick the final distribution model, write the contract, and add reusable workflows and `init` (8.5, 8.6).
