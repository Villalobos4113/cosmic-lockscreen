# SPDX-License-Identifier: GPL-3.0-only
# shellcheck shell=bash disable=SC2034
# Shared by setup-upstream.sh and export-patches.sh. Source it, do not run it.

export LC_ALL=C
shopt -s nullglob

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
up=$root/upstream
patches=$root/patches
branch=cosmic-lockscreen
# Lives inside the clone, so it disappears together with it.
state=$up/.git/cosmic-lockscreen-state

# Git hooks and other callers may export these; they would redirect our git calls.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

die() {
    printf 'error: %s\n' "$@" >&2
    exit 1
}

ug() { git -C "$up" "$@"; }

read_key() { sed -n "s/^$2=//p" "$1" | head -n 1; }

read_pin() {
    url=$(read_key "$root/upstream.pin" url)
    pin=$(read_key "$root/upstream.pin" commit)
    [[ -n $url ]] || die "upstream.pin has no url"
    [[ $pin =~ ^[0-9a-f]{40}$ ]] || die "upstream.pin needs a full 40-character commit hash"
}

# Without this check, git would fall through to the repo around upstream/.
require_clone() {
    [[ -d $up/.git && ! -L $up/.git ]] || die "upstream/ exists but is not a git clone"
}

# One hash over the names and contents of the patch series.
series_hash() {
    [[ -d $patches ]] || die "patches/ is missing"
    (cd "$patches" && for f in *.patch; do sha256sum -- "$f" || exit 1; done) | sha256sum | cut -d ' ' -f 1
}

# write_state <ok|am-failed> <series hash>
write_state() {
    local head
    head=$(ug rev-parse HEAD)
    printf 'status=%s\npin=%s\ntip=%s\nseries=%s\n' "$1" "$pin" "$head" "$2" >"$state.tmp"
    mv "$state.tmp" "$state"
}

# Prints the unfinished git operation in upstream/, if there is one.
operation_in_progress() {
    local f
    for f in rebase-apply rebase-merge MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD sequencer; do
        if [[ -e $up/.git/$f ]]; then
            echo "$f"
            return
        fi
    done
}

uncommitted() { ug status --porcelain --untracked-files=normal; }
