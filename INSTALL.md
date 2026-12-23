# Install on Pop!_OS 26.04

There are two separate parts. Each works without the other:

- **The lock screen**: a copy for one user, without `sudo`. It cannot break login.
- **The login screen**: for the whole computer, with `sudo`. A mistake here can keep everybody out, so there is a trial first.

Read the whole page before you start.

**An earlier version of the lock screen has worked on one laptop. The login screen has never run on a real computer.** See [What is untested](#what-is-untested).

Run all commands from the folder of this repo, unless a step says otherwise.

## 1. Packages

```sh
sudo apt update
sudo apt install --only-upgrade cosmic-greeter cosmic-greeter-daemon
sudo apt install $(grep -v '^#' packages.txt)
```

The second line brings the stock screens to the version we patch. If you have rustup from rustup.rs, leave the `rustup` package out.

## 2. Build

```sh
just setup && just build && just build-preview
```

`just build` makes the program for both screens. `just build-preview` makes the login screen preview, which is never installed.

## 3. Settings (optional)

The settings say which buttons show. Without a settings file you get the defaults, so make one only to change something:

```sh
sudo install -m 644 cosmic-lockscreen.conf.example /etc/cosmic-lockscreen.conf
sudo nano /etc/cosmic-lockscreen.conf
```

- One file is for both screens. The comments in it explain each setting.
- It is read when a screen starts. The login screen shows a change the next time it starts, for example after you log out. The lock screen shows it after your next login.
- A wrong line is ignored. If the file cannot be read, the defaults apply.
- **If somebody uses an account that the login screen does not list, set `users = on`.** With one listed user, the button that holds "Enter name manually" is hidden by default, and that person could not log in.

To try settings in a preview first, copy the example to a file of your own and name it with `--conf`:

```sh
cp cosmic-lockscreen.conf.example ~/lockscreen-test.conf
scripts/preview.sh --login --conf ~/lockscreen-test.conf
```

## The lock screen

### Preview the lock screen

This locks a second COSMIC in a window, not your session. Try the stock lock screen first: if that fails, the script is wrong, not the patch.

```sh
scripts/preview.sh /usr/bin/cosmic-greeter
scripts/preview.sh
```

Unlock with your real password. To leave without it, close the window or press Ctrl+C in the terminal. Check that:

- a wrong password shows the error and stays locked. This is a real failed attempt: it counts if your system limits failed attempts
- the right password unlocks, and the window closes
- the Caps Lock warning works, and the show-password button, which appears once you type
- the layout menu works, if you set `layout = on`

The preview differs from the real lock screen. The reasons given come from the source code:

- It always runs at 100% scale, so everything looks smaller on a HiDPI screen (half the size at 200%).
- There are no Wi-Fi, battery or suspend icons, and fingerprint does not work, because the preview has no system bus.
- The on-screen keyboard button, if you turn it on, does nothing, because the preview does not start the keyboard.
- The background can be plain grey instead of your wallpaper. We do not know why.

"Broken pipe" lines after you close the window are harmless.

Known limit: on the real lock screen, the on-screen keyboard covers the password field. A physical keyboard still works.

### Before installing the lock screen

1. Save your work.
2. Press Ctrl+Alt+F3 and log in on the text console. Return with Ctrl+Alt+F1 (or F2). **If this fails, do not install:** it is your way back.
3. Check that your session looks in `~/.local/bin` first:

   ```sh
   tr '\0' '\n' </proc/$(pgrep -u "$USER" -x cosmic-session)/environ | grep ^PATH=
   ```

   `~/.local/bin` must come before `/usr/bin`. If it is missing, run `mkdir -p ~/.local/bin`, log out and in, and check again. If it is still missing, do not install.

### Install the lock screen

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

### Update the lock screen

Your copy never changes by itself, and nothing warns you that it is old. After an apt update of `cosmic-greeter`, do one of these:

- Remove your copy (see the next section). The stock lock screen is then back, with System76's fixes.
- When this repo has moved to the new version: `git pull`, repeat [the build](#2-build), preview, and install it again as above.

### Undo the lock screen

From a terminal, or from the text console (Ctrl+Alt+F3) if you cannot unlock:

```sh
rm ~/.local/bin/cosmic-greeter
pkill -u "$USER" -x cosmic-greeter
```

Return with Ctrl+Alt+F1 (or F2). If the session was locked, the stock lock screen appears, still locked: use your password. After repeated crashes this can take up to 60 seconds.

If the lock screen crashes, the session stays locked: you see the wallpaper, but no windows.

Last resort. **It closes the session and loses unsaved work.** You can then log in again:

```sh
sudo systemctl restart cosmic-greeter
```

## The login screen

The new login screen goes in `/opt/cosmic-login`, next to the stock one. No packaged file changes. If the new one crashes, the stock one takes over. A freeze is not detected.

### Preview the login screen

```sh
scripts/preview.sh --login
scripts/preview.sh --login --one-user    # as on a computer with one user
```

Nothing real is behind it: it checks no real password, starts no session and never turns the computer off. Type one of these words in the password field:

| Word | What happens |
| --- | --- |
| `password` | logs in, which ends the preview |
| `code` | asks for a one-time code: `123456` |
| `info` | shows a message, then asks again |
| `long` | the same, with a long message |
| `error` | shows an error message |
| `locked` | locks the account for 30 seconds |
| `slow` | takes 8 seconds, then fails |
| anything else | is a wrong password |

Suspend, restart and shut down only print a line in the terminal. To leave, close the window or press Ctrl+C in the terminal. "Broken pipe" lines after you close the window are harmless.

The preview differs from the real login screen:

- It always runs at 100% scale.
- There is no battery icon, and the network icon shows "disconnected".
- The screen reader is a stand-in that only prints a line.
- The second user, "Sam Example", is invented.
- If your wallpaper is a plain colour, the default wallpaper shows.

As on the real one, the on-screen keyboard covers the password field.

### Before the trial

1. Press Ctrl+Alt+F3 and log in on the text console. **If this fails, stop here:** it is your way back.
2. Type `sudo true` there. It must accept your password.
3. Log out there with `exit`, and return with Ctrl+Alt+F1 (or F2).
4. Write this command on paper, or have it on a phone. It brings the stock login screen back:

   ```sh
   sudo /opt/cosmic-login/undo
   ```

### Trial

1. In a terminal on the desktop:

   ```sh
   sudo scripts/login.sh try
   ```

   Nothing changes on the screen yet. If it refuses, it says why. See [When the script refuses](#when-the-script-refuses).
2. Save your work and log out. The next step closes all desktop sessions.
3. Press Ctrl+Alt+F3, log in, and start the new login screen:

   ```sh
   sudo systemctl restart cosmic-greeter
   ```

4. Press Ctrl+Alt+F1 (or F2). The new login screen shows.
5. Test it:
   - a wrong password first, then the right one
   - log out and in again
   - the menus at the bottom left
   - suspend, and wake up again
   - the size of everything on each of your screens
   - after logging in: lock and unlock

**A trial ends with a reboot.** The stock login screen is then back. The files in `/opt/cosmic-login` stay, but nothing uses them.

#### If something goes wrong in the trial

- **Black or frozen screen:** press Ctrl+Alt+F3, log in and run `sudo /opt/cosmic-login/undo`. If the text console does not open either, hold the power button until the computer is off, and start it again.
- **The stock login screen shows instead of the new one:** log in and ask why:

  ```sh
  sudo journalctl -b -t cosmic-login
  ```

  If it prints no entries, the new one was not started: the computer has rebooted since `try`, or step 3 is missing.

- **You restarted the new login screen twice in a row without logging in:** then the stock one shows. This is a safety rule: two starts in a row did not end with a login. Run `sudo scripts/login.sh try` again and repeat from step 2.
- **"Authentication failed" shows on the stock screen before you type:** this can happen after a crash of the new one. Just log in.

### Test the undo once

Do this before you keep it, so that you know your way back works.

1. Save your work and log out.
2. Press Ctrl+Alt+F3, log in and run:

   ```sh
   sudo /opt/cosmic-login/undo
   ```

3. Press Ctrl+Alt+F1 (or F2). The stock login screen shows. Log in.

The undo also deletes the trial. To go on, do the [Trial](#trial) again from step 1.

### Keep

Log in through the new login screen. Then, in a terminal on the desktop:

```sh
sudo scripts/login.sh keep
```

It refuses if nobody has logged in through the new login screen since the last `try`. Then reboot once and log in.

From now on:

- **A reboot does not bring the stock login screen back.** If the new one is frozen or blank, nothing detects it. The way out is the undo, from the text console.
- **Never delete `/opt/cosmic-login` by hand.** The login screen would not start. Use the undo.
- To install a new build, start again at [Trial](#trial). `try` replaces the kept one with a trial, so run `keep` again after it.
- If the stock one shows after two starts without a login, a reboot is enough to get the new one back.

### Undo the login screen

**This closes all desktop sessions and loses unsaved work.** Save first. It works from a terminal or from the text console (Ctrl+Alt+F3):

```sh
sudo /opt/cosmic-login/undo
```

It removes everything that `try` and `keep` installed, and starts the stock login screen. It does not remove `/etc/cosmic-lockscreen.conf`, which the stock screens do not read.

If the undo command is missing or fails, use this. It needs none of our files:

```sh
sudo systemctl revert cosmic-greeter
sudo reboot
```

It removes every change to that service, not only ours. It leaves `/opt/cosmic-login`. After the reboot you can delete that folder: `sudo rm -r /opt/cosmic-login`.

### Apt updates and the login screen

- **An update of `cosmic-greeter` brings the stock login screen back** the next time the login screen starts, with System76's fixes. You need to do nothing.
- To get the new look back, wait until this repo has moved to the new version. Then `git pull`, repeat [the build](#2-build), preview, `try`, and `keep`.
- Updates of other packages do not switch it off. If the login screen misbehaves after one, use the undo.
- Before you remove the `cosmic-greeter` package, run the undo.
- The lock screen copy in `~/.local/bin` has no such check. See [Update the lock screen](#update-the-lock-screen).

### When the script refuses

`login.sh` changes nothing and says why if:

- `cosmic-greeter` is not the version that this repo patches. `dpkg-query -W cosmic-greeter` shows yours. It must end in the first 7 characters of the commit in `upstream.pin`
- a file of that package was changed
- the service `cosmic-greeter` has other changes ("drop-ins"), made by you or another program

Do not work around it.

## What is untested

**Login screen: nothing has run on a real computer.** Not tested: a real graphics card, the switch to a text console, Pop!_OS's own packages, `sudo`, two real screens, and real suspend, restart and shut down.

It was tested on software screens only. In an Ubuntu 26.04 container with the real greetd and `cosmic-comp`, but home-made packages: log in and out, try, keep, undo, `systemctl revert`, restarts of the container, a package update and crashes. With fakes for the rest: menus, settings, messages, sizes, two screens and the preview.

**Lock screen: an earlier version**, with another password field and no settings, worked on one Pop!_OS 26.04 laptop with a 4K screen and a binary built on Ubuntu 26.04: the preview, the install, lock and unlock, suspend and wake (still locked, then unlocks), log out and in, and a reboot. The new field and the settings were tested only on software screens.

Not confirmed on a real computer:

- the lock screen's undo, the last resort and logging in on the text console
- typing after switching to another keyboard layout
- two screens

Tested only in headless desktops, on Debian: a crash of the lock screen (the compositor stays locked) and, not in COSMIC, two screens and changing the size or scale of the screen while locked.
