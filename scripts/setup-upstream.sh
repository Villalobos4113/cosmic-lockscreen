#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Put upstream/ at the pinned commit and apply patches/ to it.
# Usage: scripts/setup-upstream.sh [--force]
# --force discards uncommitted changes in upstream/. Commits are kept on a backup branch.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

force=
case "$#:${1-}" in
    0:) ;;
    1:--force) force=1 ;;
    *) die "usage: scripts/setup-upstream.sh [--force]" ;;
esac

refuse() {
    die "$@" "Nothing was changed. To keep the work: commit it in upstream/ and run scripts/export-patches.sh." \
        "To drop it: run scripts/setup-upstream.sh --force."
}

read_pin
# Upstream keeps its fallback background in Git LFS and compiles it in. Without
# git-lfs the build succeeds but embeds a pointer file instead of the image.
git lfs version >/dev/null 2>&1 || die "git-lfs is not installed (see packages.txt)"
series=$(series_hash)

if [[ ! -e $up && ! -L $up ]]; then
    # Clone under another name, so an interrupted run never leaves a half-made upstream/.
    partial=$root/upstream.partial
    rm -rf "$partial"
    git clone --no-checkout "$url" "$partial"
    # LFS filters go in the clone's own config, never in this repo or the global one.
    git -C "$partial" lfs install --local --skip-repo >/dev/null
    git -C "$partial" cat-file -e "$pin^{commit}" 2>/dev/null || git -C "$partial" fetch "$url" "$pin"
    git -C "$partial" checkout -q --no-track -B "$branch" "$pin"
    mv "$partial" "$up"
else
    require_clone
    head=$(ug rev-parse HEAD)
    op=$(operation_in_progress)
    dirty=$(uncommitted)
    tip='' status='' old_pin='' old_series=''
    if [[ -f $state ]]; then
        tip=$(read_key "$state" tip)
        status=$(read_key "$state" status)
        old_pin=$(read_key "$state" pin)
        old_series=$(read_key "$state" series)
    fi
    ours=$(ug rev-parse -q --verify "refs/heads/$branch" || true)

    # A failed `git am` from an earlier run that nobody has touched since.
    leftover=
    if [[ $status == am-failed && $op == rebase-apply && $head == "$tip" && -z $dirty ]]; then
        leftover=1
    fi

    if [[ -z $force ]]; then
        [[ -z $op || -n $leftover ]] || refuse "upstream/ has an unfinished git operation ($op)"
        [[ -z $dirty ]] || refuse "upstream/ has uncommitted changes:" "$dirty"
        [[ -n $tip ]] || refuse "upstream/ was not set up by this script, or its setup was interrupted"
        [[ $head == "$tip" && $ours == "$tip" ]] ||
            refuse "upstream/ has commits or history changes that were not exported"
    fi

    if [[ $status == ok && -z $op && -z $dirty && $head == "$tip" && $ours == "$tip" &&
        $old_pin == "$pin" && $old_series == "$series" ]]; then
        echo "upstream/ is already up to date."
        exit 0
    fi

    # Get the pin first: if the network fails, upstream/ is still untouched.
    ug cat-file -e "$pin^{commit}" 2>/dev/null || ug fetch "$url" "$pin"

    if [[ -z $leftover ]]; then
        for c in "$head" $ours; do
            if [[ -n $(ug rev-list -n 1 "$c" --not "$pin" --remotes --branches='backup/*') ]]; then
                ug branch -f "backup/${c:0:12}" "$c"
                echo "The previous commits in upstream/ are kept on branch backup/${c:0:12}."
            fi
        done
    fi
    if [[ -n $op ]]; then
        for cmd in am rebase cherry-pick revert; do
            ug "$cmd" --quit >/dev/null 2>&1 || true
        done
    fi
    if [[ -n $force ]]; then
        ug reset -q --hard
        ug clean -fdq
    fi
    ug lfs install --local --skip-repo >/dev/null
    ug checkout -q --no-track -B "$branch" "$pin"
fi

files=("$patches"/*.patch)
if ((${#files[@]})); then
    # A fixed committer and date give the same commit hashes every time, and
    # need no git identity. The author still comes from each patch.
    if ! GIT_COMMITTER_NAME='cosmic-lockscreen setup' GIT_COMMITTER_EMAIL='setup@localhost' \
        git -C "$up" -c core.hooksPath=/dev/null am --quiet --no-3way --keep-cr --keep-non-patch \
        --no-scissors --whitespace=nowarn --no-gpg-sign --committer-date-is-author-date "${files[@]}"; then
        write_state am-failed "$series"
        die "a patch did not apply to $pin." \
            "upstream/ is stopped in the middle of 'git am'. Either:" \
            "- fix it there, run 'git am --continue', then scripts/export-patches.sh; or" \
            "- fix the file in patches/ and run scripts/setup-upstream.sh again."
    fi
fi
write_state ok "$series"
echo "upstream/ is at ${pin:0:12} with ${#files[@]} patch(es) applied."
