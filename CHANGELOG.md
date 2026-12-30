# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.3.0] - 2026-02-27

### Added
- `CHANGELOG.md`: release history in Keep a Changelog format, covering tags `v1.0.0` to `v2.2.2`.
- `DEPENDENCIES.md`: per-script listing of external binaries, Docker CLI plugins, and expected input files.
- `AGENTS.md`: guidance for AI coding agents, including the rule that `DEPENDENCIES.md` and `CHANGELOG.md` must be updated with every dependency or user-facing change.
- `README.md`: AI assistance notice at the top (v1.0.0 human-written, up to `v2.2.2` Anthropic Claude, afterwards Mistral Vibe).
- `.gitignore`: excludes the local `plan/` folder, environment files (`.env`), logs, backup/swap files, editor/IDE settings, and OS artifacts.
- `plan/`: local-only planning folder, ignored via `.gitignore`.
- `tests/`: behavior (golden) test suite for the three scripts and `install.sh` - see `tests/README.md`. Run `tests/run.sh check` after any script change; all cases must pass.
- `install.sh`: installs the three scripts as extensionless, root-owned copies (no symlinks) into `/usr/local/bin` by default (`-d DIR` for a custom destination), so they are callable from any terminal as `docker-refresh`, `docker-bake`, `docker-updater`.

### Changed
- The three scripts moved from the repository root into `src/`.
- `README.md`: hand-maintained version-history table replaced by a link to `CHANGELOG.md`; repository-structure listing extended with the new root files; license section added.
- All scripts: hardened with no change to the success path - quoted variable/array expansions, `readonly` constants, initialized option variables; all three are now clean under `shellcheck -S warning`.
- `docker-refresh.sh`, `docker-bake.sh`: abort with exit 1 when the `docker` CLI is missing or any of `compose pull` / `buildx build` / `stop` / `rm` / `up` fails; a failed build no longer restarts the stack with a stale image.
- `docker-updater.sh`: failures are now detected and reported instead of being silently treated as success - failed `compose ls` (e.g. daemon down) aborts with exit 1, failed `pull` / `images` / digest inspection / rebuild steps / `image prune` print an error and count the service in the `failed` statistic; empty digests are treated as unknown and never trigger a rebuild; relative compose paths are anchored to the starting directory.
- `src/docker-refresh.sh`, `src/docker-bake.sh`: error messages are now written to stderr instead of stdout (output text unchanged); stray non-option arguments are now rejected with exit code 3 (as in `docker-updater.sh` and `install.sh`).
- `src/docker-updater.sh`, `install.sh`: all `ERROR` messages now go to stderr.
- `src/docker-updater.sh`: exits with code 1 when any service failed or image pruning failed during the run (previously always 0 unless the docker daemon was unreachable), so callers like cron can detect partial failures.
- `src/docker-bake.sh`: the default repository name is now resolved via `realpath`, so `-d .` no longer produces the invalid tag `.`.

### Fixed
- `src/docker-updater.sh`: `Deleted images` count after pruning was roughly 2x too high - the prune output contains two lines per image (`untagged:` and `deleted:`) and the count was a raw line count. It now counts one `deleted:` line per image.

## [2.2.2] - 2026-02-27

### Changed
- `docker-bake.sh`, `docker-refresh.sh`: the root-privilege check now runs after option parsing, so the help message (`-h`) can be displayed without sudo.

## [2.2.1] - 2026-02-21

### Fixed
- `docker-updater.sh`: the statistics summary now also prints in normal (non-verbose) mode when no updates were performed.

## [2.2.0] - 2026-02-17

### Added
- `LICENSE`: MIT license.
- `docker-updater.sh`: `-u` option for minimalistic output - only prints when updates have been performed or are available, images have been pruned, or errors have occurred.

## [2.1.0] - 2026-02-14

### Added
- `docker-updater.sh`: new script that scans all running Docker Compose services on the host, pulls the latest images, compares image digests, and recreates only the services whose images changed.
  - `-d` dry-run: detect updates without restarting services or pruning images.
  - `-v` verbose output: per-container status, image references, old/new digests, statistics, elapsed time.
  - `-D` show terminal output of docker commands (quiet mode is the default).
  - `-c` disable colored terminal output.
  - `-p` prune dangling images and `-P` prune all unused images after service updates.
  - Stray non-option arguments are rejected with an error (exit code 3).
- Skip rules in `docker-updater.sh`: a service is skipped when its directory contains a `.docker-updater-ignore` file or a `Dockerfile` (locally built images cannot be pulled).
- Statistics summary (scanned / updated / ignored / failed) printed after each run.

### Changed
- `docker-bake.sh`, `docker-refresh.sh`: root-privilege check moved to the top of the script, colored error messages, uniform section comments; scripts are now executable.
- `docker-updater.sh`: colored, sectioned terminal output in verbose and non-quiet modes; plain output in quiet non-verbose mode.
- `docker-updater.sh`: container counter added, service/container counters right-aligned.
- External command names, file names, and color codes wrapped in dedicated variables for easier maintenance.

### Fixed
- `docker-updater.sh`: image digest retrieval and comparison logic (out-of-date detection).
- `docker-updater.sh`: service and container iteration logic.
- `docker-updater.sh`: missing line-break in terminal output.

## [2.0.1] - 2026-02-08

### Fixed
- `README.md`: removed non-ASCII characters.

## [2.0.0] - 2026-02-08

### Changed
- Repository restructured to a root-directory layout.
- All scripts abort with an error when not run as root (sudo required).
- Refined usage messages.

## [1.0.0] - 2026-02-08

### Added
- Initial working version: `docker-refresh.sh`, `docker-bake.sh`, and `README.md`.
