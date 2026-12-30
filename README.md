# Docker Helper Scripts


A collection of utilities to manage Docker projects locally.


## AI assistance notice

Version ``1.0.0`` was written entirely by a human.
All changes up to the current tagged release (``v2.2.2``) were AI-assisted by Anthropic Claude; everything after that is AI-assisted by Mistral Vibe.
AI-generated content must be reviewed and tested by a human before it is relied upon or released.


## Repository Structure
```
/root
 ├─ .gitignore          # Ignores local plan/ folder and editor/OS artifacts
 ├─ install.sh          # Installs the scripts system-wide (no .sh extension, root-owned copies)
 ├─ src/
 │   ├─ docker-refresh.sh   # Stop, remove, pull and restart containers
 │   ├─ docker-bake.sh      # Build images, tag them, and restart containers
 │   └─ docker-updater.sh   # Update currently active docker services
 ├─ AGENTS.md           # Guidance for AI coding agents
 ├─ CHANGELOG.md        # Release history
 ├─ DEPENDENCIES.md     # External dependencies of the scripts
 ├─ tests/              # Behavior tests (golden outputs) for the scripts - see tests/README.md
 ├─ LICENSE             # MIT license
 └─ README.md           # Documentation
```


## Installation

`install.sh` copies the three scripts into `/usr/local/bin` (or a custom directory) without the `.sh` extension, as root-owned executables (copies, not links), so they can be called from any terminal:

```shell
sudo ./install.sh                 # install to /usr/local/bin
sudo ./install.sh -d /opt/bin      # custom destination
```

Afterwards the scripts are callable as ``docker-refresh``, ``docker-bake``, and ``docker-updater``.
To uninstall: ``sudo rm /usr/local/bin/docker-refresh /usr/local/bin/docker-bake /usr/local/bin/docker-updater``.


## Usage

All scripts abort with exit code 1 if a docker/build command fails (error on stderr); `docker-updater.sh` exits 1 when any scanned service failed.

### docker-refresh.sh

Pulls the latest images for the current Compose project, stops and removes the running containers, and brings the stack back up with ``docker compose up -d --force-recreate``.
An optional ``-d DIR`` flag selects the target directory.

```shell
# Run in the current folder
sudo ./src/docker-refresh.sh

# Or specify a folder
sudo ./src/docker-refresh.sh -d /path/to/project
```


### docker-bake.sh

This script automates rebuilding and redeploying a Docker Compose service.
It lets you specify a target directory, repository name, and image tag (defaulting to the current date).
The script operates on the current directory by default.
After validating that a ``Dockerfile`` and ``docker-compose.yml`` exist and that the script is run as root, it builds a new image (both a dated tag and a latest tag) with ``docker buildx``.
Finally, it stops the existing containers, removes them, and brings the stack back up with the freshly built images using ``docker compose up -d --force-recreate``.

```shell
# Build using the current folder name as repository, tag = today's date
sudo ./src/docker-bake.sh

# Custom directory, repository, or tag
sudo ./src/docker-bake.sh -d /path/to/project -r myrepo -t v1.2.3
```

Builds Docker images, tags them, and restarts the compose stack.


### docker-updater.sh

This script scans all Docker Compose services on the host, checks each service's current image digests, pulls the latest images, and automatically restarts any services whose images have been updated.
It supports a dry-run mode to report out-of-date services without restarting, and a quiet mode to suppress command output.
The presence of a ``.docker-updater-ignore`` file in a service's directory tells the script to skip that service during update checks.

```shell
# Normal mode - update services that have newer images
sudo ./src/docker-updater.sh

# Dry-run mode - detect updates but do NOT restart services
sudo ./src/docker-updater.sh -d
```

See help message (``-h``) of script for all available options and usage.


## Requirements
- Bash (standard on most Linux distributions)
- Docker Engine + Docker Compose plugin
- sudo privileges (the scripts abort if not run as root)


## Changelog

All notable changes are documented in [CHANGELOG.md](CHANGELOG.md).
The project follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/spec/v2.0.0.html); releases are tagged (``v1.0.0`` to ``v2.3.0``).


## License

This project is licensed under the MIT License - see [LICENSE](LICENSE).
