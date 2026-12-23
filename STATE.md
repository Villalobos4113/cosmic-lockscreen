# State

What is true now. No history: that is in git.

## Now

- The baseline is ready: docs, license, scripts, pre-commit hook and CI workflow.
- The design mockup is ready at `docs/mockup.html` and waits for the maintainer's approval. No Rust is written before that.
- `patches/` is empty. There is no lock screen work yet, and nothing to install.
- Upstream is pinned to cosmic-greeter 1.12.0, commit `55719f95d277c1b2b00aee866dd4aa7ef2fb193e`.
- Unpatched upstream at the pin passes a full release build (`just build`, Rust 1.95) on Debian 13 and on GitHub Actions in an `ubuntu:26.04` container.
- `main` only takes squash-merged pull requests, and the `build` check must pass. Private vulnerability reporting is on.

## Not verified

- The built binary has not been run, on Pop!_OS or anywhere else.
- The preview in a window (decision 7) has not been tried.
- The mockup was checked in Chromium only, not on a real phone or against a real COSMIC lock screen.

## Next actions

1. The maintainer reviews `docs/mockup.html` and approves it or asks for changes. Open points: the on-screen keyboard covers the password field, and whether the field is always visible.
2. Write the first patch to `src/locker.rs` from the approved mockup.
3. Find a way to preview the lock screen in a window on the laptop, without locking the session (decision 7).
4. Only after a good preview, install for one user in `~/.local/bin` (decision 7).
