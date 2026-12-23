# State

What is true now. No history: that is in git.

## Now

- Both screens are written, as three patches in `patches/`: the lock screen with the settings, the login screen, and the login screen preview. They do not change PAM or how the session is locked, unlocked or started.
- Both follow the approved designs, `docs/mockup.html` and `docs/mockup-login.html`. The field is white at 0.10, with no blur, border or lock icon. The eye shows once something is typed.
- `/etc/cosmic-lockscreen.conf` turns buttons on and off, on both screens. `cosmic-lockscreen.conf.example` has the names and the defaults.
- `scripts/preview.sh` shows the lock screen in a window, and with `--login` the login screen.
- `scripts/login.sh` installs the login screen next to the stock one: `try`, then `keep` (decision 10). Before greetd, the service runs `check` and starts the stock setup if something is missing or changed. So a changed file shows after a restart of the service or a reboot, a changed package version also after a log out. `INSTALL.md` covers both screens.
- Upstream is pinned to cosmic-greeter 1.12.0, commit `55719f95d277c1b2b00aee866dd4aa7ef2fb193e`.
- `main` has only an older lock screen patch. It takes squash-merged pull requests, and the `build` check must pass.

## Tested

On a Pop!_OS 26.04 laptop, by the maintainer, with the older lock screen patch from `main`: preview, per-user install, lock and unlock, suspend and wake, log out and in, reboot.

On a Pop!_OS 26.04 laptop, by the maintainer, with the login screen of this branch: preview, login and `sudo` on the text console, `try`, a login, `keep`. So a real graphics card and Pop!_OS's own packages are covered, on one laptop.

With software rendering only:

- Lock screen, in headless sway: passwords, PAM prompts, settings, sizes, scales, two screens. The compositor stays locked when the lock screen is killed.
- Login screen, in headless sway with fakes: in 20 scenarios, the same requests to greetd as stock (nothing more was compared); menus, settings, messages, sizes, two screens.
- `login.sh`, in an Ubuntu 26.04 container with real greetd, `sudo` and `cosmic-comp` and home-made packages: try, keep, undo, revert, refusals, crashes, restarts, a package update, missing and changed files.
- Both previews, in a real `cosmic-comp`.
- The unit tests of the settings pass.

## Not verified

- The login screen on a real computer: its undo, a reboot after `keep`, suspend and wake, the restart and shut down buttons, two screens, menus and sizes in detail, stock after a crash or an apt update.
- The new field and settings of the lock screen on a real computer. Also its undo, the last resort, typing after switching layouts, two screens.
- The `build` check now also runs the unit tests and builds the login screen preview. It has not run on GitHub with these steps. In a local Ubuntu 26.04 container, the steps up to `just build` have passed; the two new ones have not finished yet.
- Why the wallpaper was grey in the preview, and once on the desktop after logging in. A reboot fixed the desktop.

## Known limits, accepted

- The on-screen keyboard covers the password field.
- Text is faint on light wallpapers, in the field too (about 2:1).
- A frozen or blank login screen, or a failure of the graphics, the compositor or greetd, is not handled: undo from the text console.
- `README.md` has the full list.

## Next actions

1. The login screen pull request is open: the maintainer merges it.
2. The fingerprint button for the lock screen: its design and its implementation plan are approved. The code starts after the login screen is merged. So far only the mockup and decision 11 exist, on branch `fingerprint`.
3. When `cosmic-greeter` updates: move the pin, then build, preview and install again.
4. Optional, for a later build: hide the password text again when the field is emptied, on both screens.
