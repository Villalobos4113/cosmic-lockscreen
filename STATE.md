# State

What is true now. No history: that is in git.

## Now

- The baseline is ready: docs, license, scripts, pre-commit hook and CI workflow.
- `patches/` is empty. There is no lock screen work yet, and nothing to install.
- Upstream is pinned to cosmic-greeter 1.12.0, commit `55719f95d277c1b2b00aee866dd4aa7ef2fb193e`.
- Unpatched upstream at the pin passes a full release build (`just build`, Rust 1.95) on Debian 13 and in an `ubuntu:26.04` container that follows the CI steps.

## Not verified

- The workflow has not run on GitHub Actions yet.
- The built binary has not been run, on Pop!_OS or anywhere else.
- The pin was not checked against the Pop!_OS apt repository.

## Next actions

1. Push, and check that the Build workflow passes on GitHub.
2. On Pop!_OS 26.04, confirm that `apt-cache policy cosmic-greeter` offers the pinned commit.
3. Maintainer: decide whether to enable private vulnerability reporting on GitHub. If enabled, simplify `SECURITY.md`.
4. Decide how to test a lock screen build safely, without replacing the installed greeter. Record it in `DECISIONS.md`.
5. Agree the scope of the first lock screen patch.
