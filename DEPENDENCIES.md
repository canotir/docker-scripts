# Dependencies

External dependencies of the three helper scripts (located in `src/`).
Bash builtins (`cd`, `echo`, `getopts`, `printf`, `pwd`, `read`, `shift`, `test`) are not listed separately - they only require Bash itself.

## Common requirements (all scripts)

| Requirement | Why |
| --- | --- |
| Bash | Shebang `#!/bin/bash`; scripts use arrays, `[[ ]]`, and `getopts`. |
| Root privileges (run via `sudo`) | All scripts abort with exit code 1 when `$EUID -ne 0`. |
| Docker Engine (running daemon) | All `docker` commands talk to the local daemon. |
| `docker` CLI | Base command for every Docker operation. |

## Docker CLI plugins

| Plugin | Commands used | Required by |
| --- | --- | --- |
| Compose plugin | `docker compose pull`, `stop`, `rm`, `up`, `ls`, `images` | All three scripts |
| buildx plugin | `docker buildx build` | `docker-bake.sh` only |

## External binaries per script

| Binary | Package (Debian/Ubuntu) | `docker-refresh.sh` | `docker-bake.sh` | `docker-updater.sh` |
| --- | --- | --- | --- | --- |
| `docker` | `docker-ce` / `docker.io` | yes | yes | yes |
| `basename` | `coreutils` | yes (usage text) | yes (usage text, default repo name) | yes (compose file name) |
| `date` | `coreutils` | - | yes (default image tag `YY.MM.DD`) | yes (elapsed-time tracking) |
| `dirname` | `coreutils` | - | - | yes (compose directory) |
| `head` | `coreutils` | - | - | yes (drop footer of prune output) |
| `tail` | `coreutils` | - | - | yes (drop header / fetch footer) |
| `tr` | `coreutils` | - | - | yes (separator line) |
| `grep` | `grep` | - | - | yes (count deleted images: one `deleted:` line per image in prune output) |
| `awk` | `gawk` / `mawk` | - | - | yes (elapsed-seconds computation) |

## Input files expected per script

| File | `docker-refresh.sh` | `docker-bake.sh` | `docker-updater.sh` |
| --- | --- | --- | --- |
| `docker-compose.yml` | Required in target directory | Required in target directory | Required per scanned service (first entry of the compose config path) |
| `Dockerfile` | - | Required in target directory | Presence in a service directory causes the service to be skipped (locally built images cannot be pulled) |
| `.docker-updater-ignore` | - | - | Presence in a service directory causes the service to be skipped |

## Notes

- GNU coreutils are assumed (`head -n -1`, `date +%s%N`, `realpath -m`, `readlink -f`); the documented target is Debian/Ubuntu.
- `install.sh` additionally uses `cp`, `chown`, `chmod`, `mkdir`, `realpath`, `readlink` (all `coreutils`) and, like the scripts, must run as root.
- `docker-updater.sh` discovers services via `docker compose ls`, so it manages every Compose project known to the daemon, not just the current directory.
- Minimal install on Debian/Ubuntu:

  ```shell
  sudo apt install bash coreutils gawk docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  ```
