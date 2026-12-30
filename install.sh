#!/bin/bash


#---------------------------------------------
# Usage
#---------------------------------------------
USAGE="
Usage: $(basename "$0") [-h] [-d DIR]
  -h       Show this help
  -d DIR   Install destination (default: /usr/local/bin)
"


#---------------------------------------------
# Defaults
#---------------------------------------------
PREFIX=""

# directory containing the source scripts (src/ next to this script)
SRC_DIR="$(cd "$(dirname "$(readlink -f "$0")")/src" && pwd)"

readonly USAGE


#---------------------------------------------
# Parse options
#---------------------------------------------
while getopts ":hd:" opt; do
  case $opt in
    h) echo "$USAGE"; exit 0 ;;
    d) PREFIX=$OPTARG ;;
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
# Determine install destination
#---------------------------------------------
PREFIX=${PREFIX:-/usr/local/bin}


#---------------------------------------------
# Verify source scripts exist
#---------------------------------------------
SCRIPTS=(docker-refresh docker-bake docker-updater)

for s in "${SCRIPTS[@]}"; do
    if [[ ! -f "$SRC_DIR/$s.sh" ]]; then
        echo -e "\e[31mERROR:\e[0m source script not found: $SRC_DIR/$s.sh" >&2
        exit 1
    fi
done


#---------------------------------------------
# Create destination if needed
#---------------------------------------------
if [[ ! -d $PREFIX ]]; then
    echo "creating $PREFIX"
    if ! mkdir -p "$PREFIX"; then
        echo -e "\e[31mERROR:\e[0m cannot create $PREFIX" >&2
        exit 1
    fi
fi


#---------------------------------------------
# Install: copy (not link), root-owned, executable, without .sh extension
#---------------------------------------------
for s in "${SCRIPTS[@]}"; do
    if ! cp "$SRC_DIR/$s.sh" "$PREFIX/$s"; then
        echo -e "\e[31mERROR:\e[0m cannot copy $s to $PREFIX" >&2
        exit 1
    fi
    if ! chown root:root "$PREFIX/$s"; then
        echo -e "\e[31mERROR:\e[0m chown root:root failed for $PREFIX/$s (filesystem may not support it)" >&2
        exit 1
    fi
    if ! chmod 755 "$PREFIX/$s"; then
        echo -e "\e[31mERROR:\e[0m chmod 755 failed for $PREFIX/$s" >&2
        exit 1
    fi
    echo "installed $PREFIX/$s"
done


#---------------------------------------------
# Exit
#---------------------------------------------
echo "done - call them as: ${SCRIPTS[*]}"
exit 0
