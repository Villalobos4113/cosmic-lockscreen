# State

What is true now. No history: that is in git.

## Now

- The lock screen patch is written and merged (pull request 3): one patch in `patches/`, only in `src/locker.rs`. PAM, locking, unlocking and the login screen are unchanged.
- Both designs are approved: `docs/mockup.html` (lock screen) and `docs/mockup-login.html` (login screen, with the bottom buttons left and right). Both have the field always visible at the bottom, gradients at half strength, and the new field: white fill at 0.16, white text, no border, no lock icon, the eye only once something is typed.
- The login screen keeps upstream's behaviour (decision 9).
- A setting for each bottom button will be in one file for both screens, `/etc/cosmic-lockscreen.conf`. If it is missing or broken, the defaults will apply. The mockups have the defaults. The names of the settings are still open.
- There is no code yet for the login screen, the new field or the settings. The lock screen patch still has the old field and always shows its buttons.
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
- Text is faint on light wallpapers, in the new field too (about 2:1).
- Small blurred corners may show around the new field: `src/common.rs` draws them at 16 px and is not changed.
- `README.md` has the full list.

## Next actions

1. Write the login screen patch: the view in `upstream/src/greeter.rs`, with the new field and the settings for both screens (`upstream/src/locker.rs` too). Choose the names of the settings.
2. When `cosmic-greeter` updates: move the pin and build again, or undo the install (`INSTALL.md`).
