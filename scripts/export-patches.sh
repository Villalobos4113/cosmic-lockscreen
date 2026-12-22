#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Write the commits after the pin in upstream/ to patches/, replacing the old series.
# Usage: scripts/export-patches.sh
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

refuse() { die "$@" "patches/ was not changed."; }

(($# == 0)) || die "usage: scripts/export-patches.sh"
read_pin
[[ -e $up ]] || refuse "upstream/ is missing. Run scripts/setup-upstream.sh first."
require_clone
[[ -f $state ]] || refuse "upstream/ was not set up by scripts/setup-upstream.sh"
[[ $(read_key "$state" pin) == "$pin" ]] ||
    refuse "upstream.pin changed since the last setup. Run scripts/setup-upstream.sh first."
op=$(operation_in_progress)
[[ -z $op ]] || refuse "upstream/ has an unfinished git operation ($op). Finish it first."
[[ $(ug symbolic-ref -q --short HEAD || true) == "$branch" ]] ||
    refuse "upstream/ is not on branch $branch. Run: git -C upstream checkout $branch"
ug merge-base --is-ancestor "$pin" HEAD || refuse "the commits in upstream/ are not based on the pin"
dirty=$(uncommitted)
[[ -z $dirty ]] || refuse "upstream/ has uncommitted changes. Commit or remove them first:" "$dirty"
[[ $(read_key "$state" series) == "$(series_hash)" ]] ||
    refuse "patches/ changed since the last setup or export (a git pull, for example)." \
        "Exporting now would overwrite that change." \
        "Run scripts/setup-upstream.sh --force: it applies the new series and keeps your commits on a backup branch."
[[ -z $(ug rev-list --merges "$pin..HEAD") ]] || refuse "upstream/ has merge commits. Rebase them into a plain series."

count=$(ug rev-list --count "$pin..HEAD")
old=("$patches"/*.patch)
if [[ $(read_key "$state" status) == am-failed ]] && ((count < ${#old[@]})); then
    refuse "the last setup failed and only $count of ${#old[@]} patches are in upstream/." \
        "Run scripts/setup-upstream.sh --force to start again. To drop a patch, delete its file first."
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/new"
# Every option that personal git config could change is set here, so the output
# is the same on every machine.
ug format-patch --quiet --output-directory "$tmp/new" \
    --no-numbered --subject-prefix=PATCH --suffix=.patch --filename-max-length=64 \
    --zero-commit --full-index --no-signature --no-stat --patch --binary --no-renames \
    --diff-algorithm=myers --unified=3 --inter-hunk-context=0 --src-prefix=a/ --dst-prefix=b/ \
    --no-ext-diff --no-textconv --no-color --no-attach --no-thread --no-cover-letter --no-base \
    --no-signoff --no-notes --no-from --no-to --no-cc --no-add-header --no-encode-email-headers \
    "$pin..HEAD"

# Prove that the new files rebuild HEAD before replacing the old ones.
new=("$tmp/new"/*.patch)
((${#new[@]} == count)) || refuse "$count commits gave ${#new[@]} patches. Is one of the commits empty?"
export GIT_INDEX_FILE=$tmp/index
ug read-tree "$pin"
for f in "${new[@]}"; do
    ug apply --cached --whitespace=nowarn "$f" || refuse "$(basename "$f") does not apply again"
done
[[ $(ug write-tree) == "$(ug rev-parse 'HEAD^{tree}')" ]] || refuse "the exported patches do not rebuild upstream/"
unset GIT_INDEX_FILE

for f in "${old[@]}"; do rm -- "$f"; done
for f in "${new[@]}"; do cp -- "$f" "$patches/"; done
write_state ok "$(series_hash)"
echo "Exported $count patch(es) to patches/."
