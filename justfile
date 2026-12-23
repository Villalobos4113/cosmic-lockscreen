# SPDX-License-Identifier: GPL-3.0-only
# There is no install recipe on purpose: nothing here is ready to install.

upstream := justfile_directory() / 'upstream'

# An upstream dependency URL ends in "//". GitHub answers 404 to cargo's built-in
# git client for it, but the git command works.
export CARGO_NET_GIT_FETCH_WITH_CLI := 'true'

# List the recipes
default:
    @just --list

# Clone upstream at the pin and apply patches/ (--force discards work in upstream/)
setup *args:
    scripts/setup-upstream.sh {{args}}

# Write the commits in upstream/ back to patches/
export:
    scripts/export-patches.sh

# Release build of upstream/ as it is now
build:
    just --justfile {{quote(upstream / 'justfile')}} --working-directory {{quote(upstream)}} build-release --locked

# Build the login screen preview, for scripts/preview.sh --login
build-preview:
    cd {{quote(upstream)}} && cargo build --release --locked --example preview
