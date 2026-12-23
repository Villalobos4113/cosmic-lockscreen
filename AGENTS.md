# Cosmic Lockscreen: guide for agents

A macOS-style lock screen for COSMIC on Pop!_OS 26.04, kept as a patch series on a pinned commit of pop-os/cosmic-greeter. Public repo, GPL-3.0-only. `CLAUDE.md` is a symlink to this file.

Read `STATE.md` first: it says what is true now and what comes next.

## Map

- `STATE.md`: current state and next actions, no history
- `DECISIONS.md`: technical decisions and why
- `docs/`: `mockup.html`, the design reference for the lock screen; `mockup-login.html`, the design for the login screen; both are approved
- `INSTALL.md`: build, preview, install and undo of both screens, for users
- `cosmic-lockscreen.conf.example`: the settings, with their defaults
- `upstream.pin`: upstream URL and full commit hash
- `patches/`: the patch series; written by `just export`, not by hand. `0001`: the lock screen, the shared drawing code and the settings (`src/settings.rs`). `0002`: the login screen. `0003`: the login screen preview, an example program, not in the installed binary
- `scripts/`: `setup-upstream.sh`, `export-patches.sh`, `preview.sh` (the lock screen, or with `--login` the login screen, in a window), `login.sh` (installs the login screen: `try`, `keep`), shared `lib.sh`
- `scripts/login/`: files that `login.sh` installs: `check`, which the service runs before greetd and which decides between ours and stock; `cosmic-greeter`, the wrapper that falls back to stock; and `undo`
- `justfile`: `setup`, `export`, `build`, `test` (the unit tests), `build-preview`
- `packages.txt`: build packages, also used by CI
- `.github/workflows/build.yml`: CI on Ubuntu 26.04: `setup`, `build`, `test`, `build-preview`
- `.githooks/pre-commit`: size caps and no binaries
- `upstream/`: generated clone, not in git; the lock screen is `src/locker.rs`, the login screen is `src/greeter.rs`, the settings are `src/settings.rs`

## Rules

1. **Never submit AI-assisted work upstream.** Upstream's pull request template requires "I have not included any LLM (also known as AI) generated content in this PR". Do not open upstream PRs, issues or comments, and do not prepare text or patches for them. The maintainer writes upstream PRs by hand.
2. **Never weaken security.** Do not change PAM or session-lock behaviour. A crash or error must leave the session locked. See `SECURITY.md`.
3. The same binary is the login greeter. You may change how the login screen looks, not how it behaves.
4. Agents never install a build or run upstream's `just install`. The maintainer may install one after a good preview. A broken greeter can lock people out.
5. The maintainer (Fernando) approves merges.
6. Technical decisions go in `DECISIONS.md`: context, decision, why, consequence.
7. Everything here is public. No secrets, personal data, private names or local paths, in files or commit messages.
8. No binaries, clones or build output in git.
9. Do not copy code from other projects without the maintainer's approval, a compatible license and credit.

## How to work

1. `just setup` puts `upstream/` at the pin with the patches applied. It refuses if there is work it could lose; do not use `--force` unless that work is disposable.
2. Commit in `upstream/` on branch `cosmic-lockscreen`: one logical change per commit, no merges.
3. `just build`, `just test` and `just build-preview` must pass.
4. `just export`, then review and commit the diff in `patches/`.
5. Update `STATE.md` when the state or next actions change.

`AGENTS.md` and `STATE.md` have a limit of 4096 bytes each. Write plain, brief English. New scripts need an SPDX header (`GPL-3.0-only`). Say what you tested and what you did not.
