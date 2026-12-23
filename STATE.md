# State

What is true now. No history: that is in git.

## Now

- The lock screen patch is written and merged (pull request 3): one patch in `patches/`, only in `src/locker.rs`. PAM, locking, unlocking and the login screen are unchanged.
- The design in `docs/mockup.html` is approved: field always visible at the bottom, gradients at half strength. The clock follows COSMIC's own 12 h or 24 h setting.
- The login screen will get the same look; its behaviour stays as upstream (decision 9). The design, `docs/mockup-login.html`, waits for the maintainer's approval. No login screen code is written.
- `scripts/preview.sh` shows the lock screen in a window. `INSTALL.md` covers build, preview, install and undo.
- Upstream is pinned to cosmic-greeter 1.12.0, commit `55719f95d277c1b2b00aee866dd4aa7ef2fb193e`.
- `main` only takes squash-merged pull requests, and the `build` check must pass. Private vulnerability reporting is on.

## Tested

On a Pop!_OS 26.04 laptop with a 4K screen, as reported by the maintainer:

- The preview, the per-user install, lock and unlock, suspend and wake, log out and in, and a reboot. The size matches the design, the wallpaper and the Wi-Fi, battery and suspend icons show, and the login screen looks stock.

The `build` check passes on Ubuntu 26.04 with the patch.

In headless desktops with software rendering, on Debian 13:

- In sway: wrong and right password, extra PAM prompts and messages, Caps Lock, layout menu, several sizes and scales, two screens, light and dark theme. The compositor stays locked when the lock screen is killed.
- In a real `cosmic-comp`, through the preview script: wrong and right password, Ctrl+C.
- An independent review of the patch and the script found no security problem. Its findings are fixed or listed as known limits, except one: the active password field has no highlight, as in the approved design.

## Not verified

- On a real computer: the undo, the last resort, logging in on the text console, typing after switching layouts, two screens, and how the blur behind the field looks.
- Why the wallpaper was grey in the preview, and once on the desktop after logging in. A reboot fixed the desktop.

## Known limits, accepted

- The on-screen keyboard covers the password field.
- Text is faint on light wallpapers.
- `README.md` has the full list.

## Next actions

1. The maintainer approves the login screen mockup or asks for changes, and picks the bottom buttons: left and right, or all in one row.
2. After approval: write the patch for the view in `upstream/src/greeter.rs`.
3. When `cosmic-greeter` updates: move the pin and build again, or undo the install (`INSTALL.md`).
