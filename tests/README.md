# Behavior tests

Characterization ("golden") tests for `src/docker-refresh.sh`, `src/docker-bake.sh`, and
`src/docker-updater.sh`. They capture the scripts' stdout, stderr, and exit codes and
compare them against the recorded golden files, so that refactoring or hardening
changes can be proven behavior-preserving: **all cases must PASS after every change**.

## Layout

```
tests/
 ├─ run.sh                 # the test harness (capture / check)
 ├─ setup-fixtures.sh      # builds fixture images and starts fixture services
 ├─ golden/                # recorded stdout/stderr/exitcode per case
 └─ fixtures/
     ├─ ignored/           # compose service with .docker-updater-ignore
     ├─ localimg/          # compose service using a local-only image
     ├─ localbuild/        # compose service with a Dockerfile (COPY rootfs/ /)
     └─ empty/             # created by setup; used for the missing-compose-file case
```

The fixtures need **no registry access**: `setup-fixtures.sh` assembles a scratch
image from the host rootfs (bash + loader + libs). Generated artifacts are excluded
via `.gitignore` and never committed: `fixtures/localbuild/rootfs/` (assembled at
runtime) and `.tmp/` (harness scratch files). Everything else under `tests/`,
including all of `golden/`, is source and belongs in the repo.

## Usage

```shell
# one-time (or after reboot): build images and start the three fixture services
sudo ./tests/setup-fixtures.sh        # or: cd tests && ./setup-fixtures.sh

# record golden outputs of the CURRENT scripts (only when behavior intentionally changes)
./tests/run.sh capture

# run all cases and diff against golden/  -> must print "all cases PASS"
./tests/run.sh check
```

`run.sh` needs passwordless sudo (it invokes the scripts with `sudo` for the
root-required cases).

## Cases run automatically (30)

| Case | Runs |
| --- | --- |
| `refresh-help-user` / `refresh-help-root` | `src/docker-refresh.sh -h` as user / as root |
| `refresh-badopt-user` | `src/docker-refresh.sh -z` (usage, exit 1) |
| `refresh-nonroot` | `src/docker-refresh.sh -d <localimg fixture>` without sudo (exit 1) |
| `refresh-missing-root` | `src/docker-refresh.sh -d <empty dir>` as root (missing compose file, exit 1) |
| `refresh-localimg` | `src/docker-refresh.sh -d <localimg fixture>` as root (full pull/stop/rm/up) |
| `bake-help-user` | `src/docker-bake.sh -h` as user |
| `bake-badopt-user` | `src/docker-bake.sh -z` (usage, exit 1) |
| `bake-nonroot` | `src/docker-bake.sh -d <localbuild fixture>` without sudo (exit 1) |
| `bake-missing-dockerfile` | `src/docker-bake.sh -d <localimg fixture>` as root (no Dockerfile, exit 1) |
| `bake-fixedtag` | `src/docker-bake.sh -d <localbuild fixture> -t v0.0.0-test` as root (full build + restart) |
| `updater-help-user` | `src/docker-updater.sh -h` as user |
| `updater-badopt-user` | `src/docker-updater.sh -z` (usage, exit 1) |
| `updater-stray-user` | `src/docker-updater.sh stray-arg` (error + usage, exit 3) |
| `updater-nonroot` | `src/docker-updater.sh -d` without sudo (exit 1) |
| `updater-dryrun` | `src/docker-updater.sh -d` as root, all three fixtures running |
| `updater-dryrun-verbose` | `src/docker-updater.sh -d -v` |
| `updater-dryrun-nocolor` | `src/docker-updater.sh -d -v -c` |
| `updater-dryrun-updates` | `src/docker-updater.sh -d -u` |
| `updater-dryrun-dockerout` | `src/docker-updater.sh -d -D` |
| `install-help-user` | `install.sh -h` as user |
| `install-badopt-user` | `install.sh -z` (usage, exit 1) |
| `install-nonroot` | `install.sh` without sudo (exit 1) |
| `install-custom-dir` | `install.sh -d /tmp/bt-install-prefix` as root into a fresh dir (on /tmp, since chown to root only works on real filesystems) |
| `install-verify` | checks the installed files: regular files (not symlinks), executable, root-owned |
| `refresh-stray-user` / `bake-stray-user` | stray argument (error on stderr + usage, exit 3) |
| `updater-prune` | creates 3 dangling images, runs `src/docker-updater.sh -p -v`, expects `Deleted images: 3` |
| `updater-prune-dryrun` | `src/docker-updater.sh -d -p -P` (dry-run prune output) |
| `updater-update-path` | `case-update-path.sh`: temp `pull_policy: never` service, tag moved to a new local image -> updater must detect and rebuild |

The five updater dry-run cases scan the running fixtures, covering all three
service outcomes: skipped via `.docker-updater-ignore` (`ignored`), skipped via
`Dockerfile` (`localbuild`), and digest-compared after a pull (`localimg` - the pull
fails in this offline fixture setup, which also covers the failed-pull path).
`updater-prune` / `updater-prune-dryrun` cover the prune block (including the
`Deleted images` count), and `updater-update-path` covers a real digest-mismatch
rebuild via a temporary `pull_policy: never` service (`case-update-path.sh`).

## Normalization

Before comparison, output is normalized so goldens are machine-independent:
sha256 digests, 64/12-char hex IDs, build step durations (`DONE/CACHED x.xs`),
elapsed time, buildx progress lines, IPs, date-based image tags, and the repo/test
paths, reclaimed-space amounts, and `/tmp/bt-*` fixture paths are masked (`<DIGEST>`,
`<ID12>`, `<T>`, `<IP>`, `<URL>`, `<SIZE>`, `<TMP>`, `<DATE>`, `<REPO>`, `<TESTS>`).
Note: the failure-path goldens (`refresh-localimg`, `updater-dryrun-dockerout`) embed the
pull error text; URLs are masked, but if the network policy changes which hosts are
reachable, re-capture with `run.sh capture`.
Only non-empty streams are stored per case (`stdout`, `stderr`) plus always
`exitcode`; a missing stream file means "expected empty output on that stream".

## Updating goldens

Only re-run `capture` when a behavior change is **intended** (e.g. the failure
detection fixes change error paths), and review the resulting diff case by case.
