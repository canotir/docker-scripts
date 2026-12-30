# AGENTS.md

Guidance for coding agents working in this repository.

## Project

Docker Helper Scripts - three Bash utilities for managing local Docker Compose projects:

- `src/docker-refresh.sh` - pull, stop, remove, and recreate one Compose project (`-d DIR`)
- `src/docker-bake.sh` - build an image with buildx (dated tag + `latest`) and restart the stack (`-d DIR -r REPO -t TAG`)
- `src/docker-updater.sh` - scan all running Compose services, pull latest images, compare digests, recreate only updated services (options `-h -d -c -D -v -u -p -P`)
- `install.sh` - install the three scripts system-wide as extensionless, root-owned copies (`sudo ./install.sh`, default destination `/usr/local/bin`)

See `README.md` for usage and `DEPENDENCIES.md` for runtime requirements (Bash, Docker Engine + Compose/buildx plugins, root/sudo).

## Conventions

- Bash with `getopts` option parsing; reject stray non-option arguments.
- Root-privilege check (`$EUID -ne 0`) placed after option parsing, so `-h` works without sudo.
- Uniform `#---------------------------------------------` section banners.
- Wrap external commands, file names, and color codes in dedicated variables (see the `FN_*` variables in `docker-updater.sh`).
- Scripts exit 0 on success; errors go to stderr with exit code 1 (`docker-updater.sh` uses 3 for stray arguments).

## Verification

- Behavior tests: run `tests/setup-fixtures.sh` once, then `tests/run.sh check` after every change - all 30 cases must PASS (see `tests/README.md`).
- For script changes also: `bash -n <script>`, `./<script> -h` without root, and `shellcheck -S warning <script>` (must be clean).
- Only run the scripts against real Docker services on a disposable host.

## Documentation rules (required)

- Any change to the scripts' external dependencies or expected input files must also update `DEPENDENCIES.md`.
- Any user-facing change must add an entry to `CHANGELOG.md` under `[Unreleased]` (Keep a Changelog format); releases are tagged `vX.Y.Z`.
- Keep the repository-structure listing in `README.md` in sync with the root directory.
