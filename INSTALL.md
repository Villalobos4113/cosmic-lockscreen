# Install on Pop!_OS 26.04

For one user only. The login screen stays stock, and installing needs no `sudo`. Read the whole page before you start.

**The preview and the install have worked on one laptop. The undo has not been confirmed on a real computer.** See [What is untested](#what-is-untested).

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

The preview differs from the real lock screen. The reasons given come from the source code:

- It always runs at 100% scale, so everything looks smaller on a HiDPI screen (half the size at 200%).
- There are no Wi-Fi, battery or suspend icons, and fingerprint does not work, because the preview has no system bus.
- The on-screen keyboard button does nothing, because the preview does not start the keyboard.
- The background can be plain grey instead of your wallpaper. We do not know why.

Known limit: on the real lock screen, the on-screen keyboard covers the password field. A physical keyboard still works.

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

If the desktop wallpaper is grey after you log in, reboot. This happened once, after the first log out and in. The cause is not known.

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

Worked on one Pop!_OS 26.04 laptop, with a 4K screen and a binary built on Ubuntu 26.04: the preview, the install, lock and unlock, suspend and wake (still locked, then unlocks), log out and in, and a reboot. The login screen looks stock.

Not confirmed on a real computer:

- the undo, the last resort and logging in on the text console
- typing after switching to another keyboard layout
- two screens
- how the blur behind the password field looks

Tested only in headless desktops, on Debian: a crash of the lock screen (the compositor stays locked) and, not in COSMIC, two screens and changing the size or scale of the screen while locked.
