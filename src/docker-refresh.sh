#!/bin/bash


#---------------------------------------------
# Usage
#---------------------------------------------
USAGE="
Usage: $(basename "$0") [-h] [-d DIR]
  -h       Show this help
  -d DIR   Directory containing docker files (default: current dir)
"


#---------------------------------------------
# Defaults
#---------------------------------------------
TARGET_DIR=""

readonly USAGE


#---------------------------------------------
# Parse options
#---------------------------------------------
while getopts ":hd:" opt; do
  case $opt in
    h) echo "$USAGE"; exit 0 ;;
    d) TARGET_DIR=$OPTARG ;;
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
# Move there
#---------------------------------------------
if ! cd "$TARGET_DIR"; then
  echo -e "\e[31mERROR:\e[0m cannot cd to $TARGET_DIR" >&2
  exit 1
fi


#---------------------------------------------
# Verify compose file
#---------------------------------------------
if [[ ! -f ./docker-compose.yml ]]; then
  echo -e "\e[31mERROR:\e[0m docker-compose.yml not found in $TARGET_DIR" >&2
  exit 1
fi
echo "found docker-compose.yml"


#---------------------------------------------
# Refresh containers (abort on any failure - never tear down without a good image)
#---------------------------------------------
if ! docker compose pull; then
    echo -e "\e[31mERROR:\e[0m docker compose pull failed in $TARGET_DIR" >&2
    exit 1
fi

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