#!/bin/bash
# Builds the local fixture images (no registry/network needed: a scratch
# image assembled from the host rootfs) and (re)starts the fixture compose
# projects in a deterministic state.
#
# Run once before `run.sh check`:   ./setup-fixtures.sh
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
FIX="$HERE/fixtures"

# Assemble a minimal rootfs (bash + loader + libs) from the host.
# Generated at runtime; excluded via .gitignore - never commit it.
# Arch-independent: loader and libs are taken from ldd output.
ROOTFS="$FIX/localbuild/rootfs"
rm -rf "$ROOTFS"
mkdir -p "$ROOTFS/bin"
cp /bin/bash "$ROOTFS/bin/bash"
ldd /bin/bash | awk '/=> \// {print $3} $1 ~ /^\// {print $1}' | while read -r lib; do
    mkdir -p "$ROOTFS$(dirname "$lib")"
    cp "$lib" "$ROOTFS$lib"
done

# bt-fixture:latest = scratch image with the minimal rootfs
TMP="$(mktemp -d)"
tar -C "$ROOTFS" -cf "$TMP/rootfs.tar" .
sudo docker import "$TMP/rootfs.tar" bt-fixture:latest >/dev/null
rm -rf "$TMP"

# localbuild:latest so the localbuild fixture can start
sudo docker build -q -t localbuild:latest "$FIX/localbuild" >/dev/null

# deterministic fixture state: exactly three running projects
mkdir -p "$FIX/empty"
for f in ignored localimg localbuild; do
    sudo docker compose -f "$FIX/$f/docker-compose.yml" down >/dev/null 2>&1
    sudo docker compose -f "$FIX/$f/docker-compose.yml" up -d >/dev/null 2>&1
done

echo "fixtures ready:"
sudo docker compose ls
