#!/bin/bash


#---------------------------------------------
# Usage
#---------------------------------------------
USAGE="
Usage: $(basename "$0") [-h] [-d DIR] [-r REPO] [-t TAG]
  -h       Show this help
  -d DIR   Directory containing Dockerfile & compose (default: current dir)
  -r REPO  Docker repository name (default: basename of DIR)
  -t TAG   Image tag (default: YY.MM.DD)
"


#---------------------------------------------
# Defaults
#---------------------------------------------
REPO=""
TARGET_DIR=""

readonly USAGE


#---------------------------------------------
# Default tag
#---------------------------------------------
TAG=$(date +"%y.%m.%d")


#---------------------------------------------
# Parse options
#---------------------------------------------
while getopts ":hd:r:t:" opt; do
  case $opt in
    h) echo "$USAGE"; exit 0 ;;
    d) TARGET_DIR=$OPTARG ;;
    r) REPO=$OPTARG ;;
    t) TAG=$OPTARG ;;
    *) echo "$USAGE"; exit 1 ;;
  esac
done


#---------------------------------------------
# Handle stray input
#---------------------------------------------
shift $((OPTIND - 1))

if (( $# > 0 )); then
    echo "ERROR: Unexpected argument(s): $*" >&2
    echo "$USAGE"
    exit 3
fi


#---------------------------------------------
# Ensure script is run as root or via sudo
#---------------------------------------------
if [[ $EUID -ne 0 ]]; then
    echo -e "\e[31mERROR:\e[0m this script must be run as root (use sudo)." >&2
    exit 1
fi


#---------------------------------------------
# Verify docker CLI is available
#---------------------------------------------
if ! command -v docker >/dev/null 2>&1; then
    echo -e "\e[31mERROR:\e[0m docker CLI not found in PATH." >&2
    exit 1
fi


#---------------------------------------------
# Determine working directory
#---------------------------------------------
TARGET_DIR=${TARGET_DIR:-$(pwd)}


#---------------------------------------------
# Set repository name if not supplied
#---------------------------------------------
if [[ -z $REPO ]]; then
  REPO=$(basename "$(realpath -m "$TARGET_DIR")")
  echo "docker repository not defined, using: $REPO"
else
  echo "docker repository is user-defined: $REPO"
fi


#---------------------------------------------
# Move there
#---------------------------------------------
if ! cd "$TARGET_DIR"; then
  echo -e "\e[31mERROR:\e[0m cannot cd to $TARGET_DIR" >&2
  exit 1
fi


#---------------------------------------------
# Verify required files
#---------------------------------------------
# Dockerfile
if [[ ! -f ./Dockerfile ]]; then
  echo -e "\e[31mERROR:\e[0m Dockerfile not found in $TARGET_DIR" >&2
  exit 1
fi
echo "found Dockerfile"

# docker-compose.yml
if [[ ! -f ./docker-compose.yml ]]; then
  echo -e "\e[31mERROR:\e[0m docker-compose.yml not found in $TARGET_DIR" >&2
  exit 1
fi
echo "found docker-compose.yml"


#---------------------------------------------
# Build images (abort on failure - never restart the stack with a stale image)
#---------------------------------------------
if ! docker buildx build --no-cache -t "$REPO:$TAG" .; then
    echo -e "\e[31mERROR:\e[0m docker buildx build failed for $REPO:$TAG - running containers left untouched" >&2
    exit 1
fi

if ! docker buildx build -t "$REPO:latest" .; then
    echo -e "\e[31mERROR:\e[0m docker buildx build failed for $REPO:latest - running containers left untouched" >&2
    exit 1
fi


#---------------------------------------------
# Restart containers (abort on any failure)
#---------------------------------------------
if ! docker compose stop; then
    echo -e "\e[31mERROR:\e[0m docker compose stop failed in $TARGET_DIR" >&2
    exit 1
fi

if ! docker compose rm -f; then
    echo -e "\e[31mERROR:\e[0m docker compose rm failed in $TARGET_DIR" >&2
    exit 1
fi

if ! docker compose up -d --force-recreate; then
    echo -e "\e[31mERROR:\e[0m docker compose up failed - containers were removed, recreate them manually in $TARGET_DIR" >&2
    exit 1
fi


#---------------------------------------------
# Exit
#---------------------------------------------
exit 0