#!/bin/bash
# Behavior (characterization) tests for docker-refresh.sh, docker-bake.sh,
# docker-updater.sh.
#
#   run.sh capture   record golden outputs of the CURRENT scripts
#   run.sh check     re-run all cases and diff against golden/
#
# A case passes when stdout, stderr, and exit code all match the golden files.
# Empty streams are not stored (a missing golden file means "expected empty").
# Outputs are normalized before comparison (digests, container/image IDs,
# build step progress, elapsed time, IPs, repo/test paths, date tags).
set -u

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/.." && pwd)"
GOLDEN="$HERE/golden"
TMPD="$HERE/.tmp"
MODE="${1:-}"

[[ $MODE == capture || $MODE == check ]] || { echo "usage: $0 capture|check"; exit 2; }

SUDO="sudo -n"
FAILURES=0

mkdir -p "$TMPD"

normalize() {
    # stdin: raw output; stdout: normalized. Drops buildx progress lines
    # (except ERRORs) and masks anything machine- or run-specific.
    sed -E \
        -e 's/sha256:[0-9a-f]{64}/sha256:<DIGEST>/g' \
        -e '/sha256:<DIGEST>[[:space:]]*$/d' \
        -e 's/\b[0-9a-f]{64}\b/<SHA64>/g' \
        -e 's/\b[0-9a-f]{12}\b/<ID12>/g' \
        -e 's/Elapsed time: [0-9.]+ seconds/Elapsed time: <T> seconds/' \
        -e 's/(DONE|CACHED) [0-9.]+s/\1 <T>s/g' \
        -e 's/ [0-9]+\.[0-9]+s done/ done/g' \
        -e '/^#[0-9]+ / { /ERROR/!d }' \
        -e '/^ ?(Container|Network|Volume|Image) [^ ]+ (Pulling|Creating|Created|Starting|Started|Stopping|Stopped|Removing|Removed|Pulled) *$/ { /Error/!d }' \
        -e '/^[0-9]+ (Pulling|Creating|Created|Starting|Started|Stopping|Stopped|Removing|Removed|Pulled) *$/d' \
        -e 's/[0-9]{1,3}(\.[0-9]{1,3}){3}/<IP>/g' \
        -e 's#https\?://[^ "]*#<URL>#g' \
        -e 's/Total reclaimed space: .*/Total reclaimed space: <SIZE>/' \
        -e 's#/tmp/bt-[a-z-]*#<TMP>#g' \
        -e 's/localbuild:[0-9]{2}\.[0-9]{2}\.[0-9]{2}/localbuild:<DATE>/g' \
        -e "s#$REPO#<REPO>#g" \
        -e "s#$HERE#<TESTS>#g"
}

run_case() {
    local name="$1"; shift
    local rc
    "$@" >"$TMPD/out.raw" 2>"$TMPD/err.raw"; rc=$?
    normalize <"$TMPD/out.raw" >"$TMPD/out.norm"
    normalize <"$TMPD/err.raw" >"$TMPD/err.norm"

    if [[ $MODE == capture ]]; then
        local dir="$GOLDEN/$name"
        rm -rf "$dir"; mkdir -p "$dir"
        [[ -s "$TMPD/out.norm" ]] && cp "$TMPD/out.norm" "$dir/stdout"
        [[ -s "$TMPD/err.norm" ]] && cp "$TMPD/err.norm" "$dir/stderr"
        printf '%s\n' "$rc" > "$dir/exitcode"
        echo "captured $name (exit $rc)"
    else
        local ok=1 diffout="" g
        g="$GOLDEN/$name"
        # a missing golden stream file means "expected empty"
        local gout=$g/stdout gerr=$g/stderr
        [[ -f $gout ]] || gout=/dev/null
        [[ -f $gerr ]] || gerr=/dev/null
        diffout=$(diff -u "$gout" "$TMPD/out.norm"; diff -u "$gerr" "$TMPD/err.norm")
        [[ $(cat "$g/exitcode" 2>/dev/null) == "$rc" ]] || { diffout="$diffout\nexit code: golden=$(cat "$g/exitcode" 2>/dev/null) actual=$rc"; }
        [[ -z $diffout ]] || ok=0
        if (( ok )); then
            echo "PASS $name"
        else
            echo "FAIL $name"
            printf '%s\n' "$diffout"
            FAILURES=$((FAILURES + 1))
        fi
    fi
}

FIX="$HERE/fixtures"
R="$REPO/src/docker-refresh.sh"
B="$REPO/src/docker-bake.sh"
U="$REPO/src/docker-updater.sh"
I="$REPO/install.sh"

# ---- argument / help / privilege handling (no docker state needed) ----
run_case refresh-help-user        "$R" -h
run_case refresh-help-root        $SUDO "$R" -h
run_case refresh-badopt-user      "$R" -z
run_case refresh-nonroot          "$R" -d "$FIX/localimg"
run_case refresh-missing-root    $SUDO "$R" -d "$FIX/empty"
run_case refresh-stray-user      "$R" stray-arg
run_case refresh-localimg         $SUDO "$R" -d "$FIX/localimg"
run_case bake-help-user           "$B" -h
run_case bake-badopt-user         "$B" -z
run_case bake-nonroot             "$B" -d "$FIX/localbuild"
run_case bake-missing-dockerfile  $SUDO "$B" -d "$FIX/localimg"
run_case bake-stray-user         "$B" stray-arg
run_case bake-fixedtag            $SUDO "$B" -d "$FIX/localbuild" -t v0.0.0-test
run_case updater-help-user        "$U" -h
run_case updater-badopt-user      "$U" -z
run_case updater-stray-user       "$U" stray-arg
run_case updater-nonroot          "$U" -d

# ---- updater dry-run against the three running fixture services ----
run_case updater-dryrun           $SUDO "$U" -d
run_case updater-dryrun-verbose   $SUDO "$U" -d -v
run_case updater-dryrun-nocolor   $SUDO "$U" -d -v -c
run_case updater-dryrun-updates   $SUDO "$U" -d -u
run_case updater-dryrun-dockerout $SUDO "$U" -d -D

# ---- install.sh ----
run_case install-help-user       "$I" -h
run_case install-badopt-user     "$I" -z
run_case install-nonroot         "$I"
# install into /tmp (real filesystem - chown to root only works there, not on shared mounts)
run_case install-custom-dir      bash -c 'sudo -n rm -rf "$1"; sudo -n "$2" -d "$1"' _ /tmp/bt-install-prefix "$I"
run_case install-verify          bash -c 'p="$1"; for s in docker-refresh docker-bake docker-updater; do f="$p/$s"; [[ -f $f && ! -L $f && -x $f ]] || { echo "not a regular executable file: $f"; exit 1; }; [[ $(stat -c %U "$f") == root ]] || { echo "not root-owned: $f"; exit 1; }; done; echo "OK: 3 copies, root-owned, executable"' _ /tmp/bt-install-prefix

# ---- state-mutating cases (self-contained, deterministic) ----
# prune: create exactly 3 dangling images, then run the updater with -p -v
run_case updater-prune          bash -c 'for i in 1 2 3; do d=$(mktemp -d); echo p$i > "$d/f"; tar -C "$d" -cf "$d.tar" f; sudo docker import "$d.tar" >/dev/null; rm -rf "$d" "$d.tar"; done; sudo -n "$1" -p -v' _ "$U"
# prune in dry-run mode (-d -p -P): no changes, dummy output
run_case updater-prune-dryrun   $SUDO "$U" -d -p -P
# full update path: digest mismatch -> rebuild (uses pull_policy: never + local re-tag)
run_case updater-update-path    bash "$HERE/case-update-path.sh" "$U"

if [[ $MODE == check ]]; then
    echo "-----"
    if (( FAILURES )); then echo "$FAILURES case(s) FAILED"; exit 1; else echo "all cases PASS"; fi
fi
