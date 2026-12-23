# State

What is true now. No history: that is in git.

## Now

- The lock screen patch is written: one patch in `patches/`, only in `src/locker.rs`. PAM, locking, unlocking and the login greeter are unchanged.
- The design in `docs/mockup.html` is approved: field always visible at the bottom, gradients at half strength. The clock follows COSMIC's own 12 h or 24 h setting.
- `scripts/preview.sh` shows the lock screen in a window. `INSTALL.md` covers build, preview, install and undo.
- Upstream is pinned to cosmic-greeter 1.12.0, commit `55719f95d277c1b2b00aee866dd4aa7ef2fb193e`.
- `main` only takes squash-merged pull requests, and the `build` check must pass. Private vulnerability reporting is on.

## Tested

In headless desktops with software rendering, on Debian 13:

- In sway: wrong and right password, extra PAM prompts and messages, Caps Lock, layout menu, several sizes and scales, two screens, light and dark theme. The compositor stays locked when the lock screen is killed.
- In a real `cosmic-comp`, through the preview script: wrong and right password, Ctrl+C.
- An independent review of the patch and the script found no security problem. Its findings are fixed or listed as known limits, except one: the active password field has no highlight, as in the approved design.

## Not verified

- Nothing has run on a real COSMIC desktop: not the preview, the install or the undo.
- The CI build on Ubuntu 26.04 has not run with the patch.
- How the blur behind the field looks, the battery and Wi-Fi icons, and typing after switching layouts.

## Known limits, accepted

- The on-screen keyboard appears while locked, and is expected to cover the password field. To be confirmed with this build.
- Text is faint on light wallpapers.
- `README.md` has the full list.

## Next actions

1. The maintainer reviews the branch and approves the push and the pull request.
2. The maintainer builds on the laptop and runs the preview: the stock lock screen first, then ours (`INSTALL.md`, steps 1 to 3).
3. Only after a good preview, install for one user (`INSTALL.md`, steps 4 and 5).
