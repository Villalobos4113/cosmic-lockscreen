# State

What is true now. No history: that is in git.

## Now

- The baseline is ready: docs, license, scripts, pre-commit hook and CI workflow.
- `patches/` is empty. There is no lock screen work yet, and nothing to install.
- Upstream is pinned to cosmic-greeter 1.12.0, commit `55719f95d277c1b2b00aee866dd4aa7ef2fb193e`.
- Unpatched upstream at the pin passes a full release build (`just build`, Rust 1.95) on Debian 13 and in an `ubuntu:26.04` container that follows the CI steps.
- `main` only takes squash-merged pull requests. Private vulnerability reporting is on.

## Not verified

- The workflow has not run on GitHub Actions yet.
- The built binary has not been run, on Pop!_OS or anywhere else.

## Next actions

1. Merge the baseline pull request once the Build workflow passes on GitHub, then make that check required on `main`.
2. Set up a Pop!_OS 26.04 virtual machine with snapshots for testing builds (decision 6).
3. Agree the scope of the first lock screen patch.
