# SPDX-License-Identifier: GPL-3.0-only
# There is no install recipe on purpose. INSTALL.md says how to install.

upstream := justfile_directory() / 'upstream'

# An upstream dependency URL ends in "//". GitHub answers 404 to cargo's built-in
# git client for it, but the git command works.
export CARGO_NET_GIT_FETCH_WITH_CLI := 'true'

# Recipes get their arguments as "$@", so that the shell does not interpret them.
set positional-arguments

# List the recipes
default:
    @just --list

# Clone upstream at the pin and apply patches/ (--force discards work in upstream/)
setup *args:
    scripts/setup-upstream.sh "$@"

# Write the commits in upstream/ back to patches/
export:
    scripts/export-patches.sh

# Release build of upstream/ as it is now
build:
    just --justfile {{quote(upstream / 'justfile')}} --working-directory {{quote(upstream)}} build-release --locked

# Run the unit tests of upstream/ as it is now
test:
    cd {{quote(upstream)}} && cargo test --locked --lib

# Build the login screen preview, for scripts/preview.sh --login
build-preview:
    cd {{quote(upstream)}} && cargo build --release --locked --example preview
