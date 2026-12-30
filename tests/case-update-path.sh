#!/bin/bash
# Self-contained update-path test for docker-updater.sh:
# a temporary compose service with pull_policy: never whose image tag is
# moved to a new local image; the updater must detect the digest mismatch and
# rebuild the service. Cleans up all docker state afterwards, so repeated
# runs produce identical output.
set -u
UPDATER="$1"
HERE="$(cd "$(dirname "$0")" && pwd)"
FIX=/tmp/bt-pullnever
IMG=bt-fixture-pull:latest

cleanup() {
    sudo docker compose -f "$FIX/docker-compose.yml" down >/dev/null 2>&1
    rm -rf "$FIX" /tmp/bt-base.tar /tmp/bt-alt.tar /tmp/bt-alt
    sudo docker rmi bt-fixture-pull-alt:latest >/dev/null 2>&1
    sudo docker tag bt-fixture-pull-base:latest "$IMG" >/dev/null 2>&1
    sudo docker rmi bt-fixture-pull-base:latest >/dev/null 2>&1
    sudo docker image prune -f >/dev/null 2>&1
}
trap cleanup EXIT

# base image (contains /bin/bash so the container can run)
tar -C "$HERE/fixtures/localbuild/rootfs" -cf /tmp/bt-base.tar .
sudo docker import /tmp/bt-base.tar bt-fixture-pull-base >/dev/null
sudo docker tag bt-fixture-pull-base:latest "$IMG"

# start the temporary service on the base image
mkdir -p "$FIX"
cat > "$FIX/docker-compose.yml" <<EOF
services:
  web:
    image: $IMG
    pull_policy: never
    entrypoint: ["/bin/bash", "-c", "while :; do :; done"]
EOF
sudo docker compose -f "$FIX/docker-compose.yml" up -d >/dev/null

# move the tag to a different image -> digest mismatch
mkdir -p /tmp/bt-alt
cp -r "$HERE/fixtures/localbuild/rootfs" /tmp/bt-alt/rootfs
echo alt > /tmp/bt-alt/rootfs/marker
tar -C /tmp/bt-alt/rootfs -cf /tmp/bt-alt.tar .
sudo docker import /tmp/bt-alt.tar bt-fixture-pull-alt >/dev/null
sudo docker tag bt-fixture-pull-alt:latest "$IMG"

# run the updater (verbose, real run) - this is the captured output
sudo "$UPDATER" -v
