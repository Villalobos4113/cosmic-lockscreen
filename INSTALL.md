# Install on Pop!_OS 26.04

For one user only. The login screen stays stock, and installing needs no `sudo`. Read the whole page before you start.

**None of this has been run on a real computer yet.** See [What is untested](#what-is-untested).

## 1. Packages

```sh
sudo apt update
sudo apt install --only-upgrade cosmic-greeter cosmic-greeter-daemon
sudo apt install $(grep -v '^#' packages.txt)
```

The second line brings the stock lock screen to the version we patch. If you have rustup from rustup.rs, leave the `rustup` package out.

## 2. Build

```sh
just setup && just build
```

## 3. Preview

This locks a second COSMIC in a window, not your session. Try the stock lock screen first: if that fails, the script is wrong, not the patch.

```sh
scripts/preview.sh /usr/bin/cosmic-greeter
scripts/preview.sh
```

Unlock with your real password. To leave without it, close the window or press Ctrl+C in the terminal. Check that:

- a wrong password shows the error and stays locked. This is a real failed attempt: it counts if your system limits failed attempts
- the right password unlocks, and the window closes
- the Caps Lock warning, the layout menu and the show-password button work

Network, battery, suspend and fingerprint do not work in the preview.

Known limit: the on-screen keyboard is expected to cover the password field in this layout. It appears over the stock lock screen on a real laptop, but this is still to be confirmed with this build. A physical keyboard still works.

## 4. Before installing

1. Save your work.
2. Press Ctrl+Alt+F3 and log in on the text console. Return with Ctrl+Alt+F1 (or F2). **If this fails, do not install:** it is your way back.
3. Check that your session looks in `~/.local/bin` first:

   ```sh
   tr '\0' '\n' </proc/$(pgrep -u "$USER" -x cosmic-session)/environ | grep ^PATH=
   ```

   `~/.local/bin` must come before `/usr/bin`. If it is missing, run `mkdir -p ~/.local/bin`, log out and in, and check again. If it is still missing, do not install.

## 5. Install

Close any preview. Do this while the session is unlocked. Never copy the file to `/usr/bin` or `/usr/local/bin`: the login screen could use it.

```sh
install -Dm755 upstream/target/release/cosmic-greeter ~/.local/bin/cosmic-greeter
~/.local/bin/cosmic-greeter --version    # must print 1.12.0 and a commit
pkill -u "$USER" -x cosmic-greeter       # cosmic-session starts it again
sleep 3; readlink /proc/$(pgrep -u "$USER" -x cosmic-greeter)/exe    # must show ~/.local/bin
```

If the last line does not show your copy, undo. Otherwise lock once and unlock.

It works because `cosmic-session` finds `cosmic-greeter` through `PATH`. The login screen runs as another user and does not see your copy.

## After an apt update

Your copy does not update with `cosmic-greeter`. After an update, remove it (see below), or move the pin and build again.

## Undo

From a terminal, or from the text console (Ctrl+Alt+F3) if you cannot unlock:

```sh
rm ~/.local/bin/cosmic-greeter
pkill -u "$USER" -x cosmic-greeter
```

Return with Ctrl+Alt+F1 (or F2). If the session was locked, the stock lock screen appears, still locked: use your password. After repeated crashes this can take up to 60 seconds.

If the lock screen crashes, the session stays locked: you see the wallpaper, but no windows.

Last resort. **It closes the session and loses unsaved work.** The login screen is stock, so you can log in again:

```sh
sudo systemctl restart cosmic-greeter
```

## What is untested

Tested only in a headless desktop with software rendering, on Debian: the preview script with the stock and the patched lock screen, a wrong and the right password, Ctrl+C, closing the window, and that the compositor stays locked after a crash.

Tested only in another headless compositor, not in COSMIC: changing the size and scale of the screen while locked, and two screens.

Not checked: how the blur behind the password field looks, the battery and Wi-Fi icons with real hardware, switching to another keyboard layout and typing with it, and the on-screen keyboard over this build.

Read in the source code, but not run: `cosmic-session` starting your copy, and starting it again after `pkill`.

Not run at all on a real computer: every step on this page, including the preview on a COSMIC desktop, the text console, the install, the undo and the last resort.
