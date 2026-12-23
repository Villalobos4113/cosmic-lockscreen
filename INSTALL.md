# Install on Pop!_OS 26.04

There are two separate parts. Each works without the other:

- **The lock screen**: a copy for one user, without `sudo`. It cannot break login.
- **The login screen**: for the whole computer, with `sudo`. A mistake here can keep everybody out, so there is a trial first.

Read the whole page before you start. **Stop at the first error**, and do not go on to the next command.

**Both screens have run on one laptop only.** Not everything was tested there. See [What is untested](#what-is-untested).

## 1. Files and packages

```sh
sudo apt update && sudo apt install git
git clone https://github.com/Villalobos4113/cosmic-lockscreen.git
cd cosmic-lockscreen
ls scripts/login.sh
```

If you have the folder already, only do `cd` and the last line. If that finds no such file, you have a version without the login screen, and this page does not fit it. The login screen is on the branch `login-screen` until it is merged: `git fetch && git switch login-screen`. If git does not know that branch, it is not public yet: wait.

**Run all commands on this page from this folder.** After each login, open a terminal and go back to it with `cd`.

Bring the stock screens up to date, and compare their version with the one we patch:

```sh
sudo apt install --only-upgrade cosmic-greeter cosmic-greeter-daemon
dpkg-query -W cosmic-greeter
grep ^commit= upstream.pin
```

The version must end in `~` and the first 7 characters of the commit. If it does not, stop: do not build or install anything. If yours is newer, wait until this repo has moved to it.

```sh
sudo apt install $(grep -v '^#' packages.txt)
```

If you have rustup from rustup.rs, leave the `rustup` package out.

## 2. Build

```sh
just setup && just build && just build-preview
```

`just build` makes the program for both screens. `just build-preview` makes the login screen preview, which is never installed.

## 3. Settings (optional)

The settings say which buttons show. Without a settings file you get the defaults: the buttons for the on-screen keyboard, the keyboard layout and accessibility are off. **If somebody needs one of them to log in, turn it on.** On both real screens, the on-screen keyboard covers the password field. A physical keyboard still works.

Try settings in a preview first, with a file of your own. The first line keeps a file that is already there:

```sh
[ -e ~/lockscreen-test.conf ] || cp cosmic-lockscreen.conf.example ~/lockscreen-test.conf
nano ~/lockscreen-test.conf
scripts/preview.sh --login --conf ~/lockscreen-test.conf
```

Then make the real file, or change the one you have:

```sh
[ -e /etc/cosmic-lockscreen.conf ] || sudo install -m 644 cosmic-lockscreen.conf.example /etc/cosmic-lockscreen.conf
sudo nano /etc/cosmic-lockscreen.conf
```

- One file is for both screens. The comments in it explain each setting.
- The login screen shows a change the next time it starts, for example after you log out. The lock screen shows it after your next login.
- A wrong line is ignored. If the file cannot be read, the defaults apply.
- **If somebody uses an account that the login screen does not list, set `users = on`.** With one listed user, the button that holds "Enter name manually" is hidden by default, and that person could not log in.
- **Do not set `users = off` on a computer with several people.** Nobody can then choose another user, so only the one that is already selected can log in.

## The lock screen

### Preview the lock screen

This locks a second COSMIC in a window, not your session. Try the stock lock screen first. If that one fails, the problem is not our patch: stop.

```sh
scripts/preview.sh /usr/bin/cosmic-greeter
scripts/preview.sh
```

If it says that programs in `/tmp` do not run, set `TMPDIR` to another folder, for both:

```sh
TMPDIR=~/.cache scripts/preview.sh /usr/bin/cosmic-greeter
TMPDIR=~/.cache scripts/preview.sh
```

Unlock with your real password. To leave without it, close the window or press Ctrl+C in the terminal. Check that:

- the right password unlocks, and the window closes
- the Caps Lock warning works, and the show-password button, which appears once you type
- the layout menu works, if you set `layout = on` (add `--conf ~/lockscreen-test.conf` to use your test file)
- optional: a wrong password shows an error and stays locked. **It is a real failed attempt.** Skip it if you do not know how many your system allows and this is the only administrator account

The preview differs from the real lock screen:

- It shows at 100% scale, so everything looks smaller on a HiDPI screen (half the size at 200%).
- There are no Wi-Fi, battery or suspend icons, fingerprint does not work, and the on-screen keyboard button does nothing.
- The background can be plain grey instead of your wallpaper. We do not know why.

"Broken pipe" lines after you close the window are harmless.

### Before installing the lock screen

1. Save your work.
2. Press Ctrl+Alt+F3 and log in on the text console. **If this fails, do not install:** it is your way back.
3. Type `exit` there, and return with Ctrl+Alt+F1 (or F2). **Always log out of the text console like this.** Otherwise anybody at the computer can use it, even when your screen is locked.
4. Check that your session looks in `~/.local/bin` first:

   ```sh
   tr '\0' '\n' </proc/$(pgrep -u "$USER" -x cosmic-session)/environ | grep ^PATH=
   ```

   `~/.local/bin` must come before `/usr/bin`. If it is missing, run `mkdir -p ~/.local/bin`, log out and in, and check again. If it is still missing, do not install.

### Install the lock screen

Close any preview. Do this while the session is unlocked. It replaces an earlier copy of ours. Never copy the file to `/usr/bin` or `/usr/local/bin`: the login screen could use it.

```sh
install -Dm755 upstream/target/release/cosmic-greeter ~/.local/bin/cosmic-greeter && ~/.local/bin/cosmic-greeter --version
```

This must print `cosmic-greeter 1.12.0` and a commit. If not, run `rm ~/.local/bin/cosmic-greeter` and stop. Otherwise restart the lock screen program, and look which one runs:

```sh
pkill -u "$USER" -x cosmic-greeter
sleep 3; for p in $(pgrep -u "$USER" -x cosmic-greeter); do readlink /proc/$p/exe; done
```

This must print one line that ends in `/.local/bin/cosmic-greeter`. If it prints nothing, repeat the second line after a few seconds. If it still prints nothing, or anything else, undo. If it is right, lock once and unlock.

It works because `cosmic-session` finds `cosmic-greeter` through `PATH`. The login screen runs as another user and does not see your copy.

If the desktop wallpaper is grey after you log in, reboot. This happened once. The cause is not known.

### Update the lock screen

Your copy never changes by itself, and nothing warns you that it is old. After an apt update of `cosmic-greeter`, do one of these:

- Remove your copy (see the next section). The stock lock screen is then back, with System76's fixes.
- When this repo has moved to the new version: [update the repo](#update-the-repo), preview, and install it again as above.

### Undo the lock screen

From a terminal, or from the text console (Ctrl+Alt+F3) if you cannot unlock:

```sh
rm ~/.local/bin/cosmic-greeter && pkill -u "$USER" -x cosmic-greeter
sleep 3; for p in $(pgrep -u "$USER" -x cosmic-greeter); do readlink /proc/$p/exe; done
```

The second line must print `/usr/bin/cosmic-greeter`. After repeated crashes this can take up to 60 seconds: repeat that line. On the text console, type `exit` and return with Ctrl+Alt+F1 (or F2). If the session was locked, the stock lock screen appears, still locked: use your password.

If the lock screen crashes, the session stays locked: you see the wallpaper, but no windows.

Last resort. **It closes all desktop sessions and loses unsaved work.** It restarts the login screen that is installed, stock or ours. Then you can log in again:

```sh
sudo systemctl restart cosmic-greeter
```

The screen can switch by itself. If you used the text console, go back to it with Ctrl+Alt+F3 and type `exit`.

## The login screen

The new login screen goes in `/opt/cosmic-login`, next to the stock one. No packaged file changes.

**The stock one starts by itself** when a file of ours is missing or was changed (in the program itself, a change is not noticed), when the `cosmic-greeter` package or its greetd configuration changed, when the new one crashes, and after two starts in a row without a login. Our files and the greetd configuration are checked when the service starts: after a restart of the service or a reboot. The package version is also checked after each log out.

**Nothing helps by itself** when the new one is frozen or blank, when the graphics or the compositor do not work, or when greetd itself fails. Then you need the text console.

### Preview the login screen

```sh
scripts/preview.sh --login
scripts/preview.sh --login --one-user    # as on a computer with one user
```

If it says that programs in `/tmp` do not run, set `TMPDIR` to another folder: `TMPDIR=~/.cache scripts/preview.sh --login`.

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

- **It does not show who will be listed on the real one.** It lists you and an invented "Sam Example".
- It shows at 100% scale.
- There is no battery icon, and the network icon shows "disconnected".
- The screen reader is a stand-in that only prints a line.
- If your wallpaper is a plain colour, the default wallpaper shows.

### Before the trial

1. Press Ctrl+Alt+F3 and log in on the text console. **If this fails, stop here:** it is your way back.
2. Type `sudo true` there. It must accept your password.
3. Type `exit`, and return with Ctrl+Alt+F1 (or F2). Do this every time you have used the text console, also after a recovery.
4. **Write this on paper.** You may need it when no screen works:

   ```text
   Ctrl+Alt+F3, log in as: (your user name; the command whoami shows it)
   sudo /opt/cosmic-login/undo
   If that is missing or fails:
   sudo systemctl revert cosmic-greeter && sudo reboot
   Go back to Ctrl+Alt+F3 and type: exit
   ```

   Both ways close all sessions and lose unsaved work. The second one needs none of our files, but it removes **all** changes to that service, not only ours.

### Trial

1. In a terminal on the desktop:

   ```sh
   sudo scripts/login.sh try
   ```

   Nothing changes on the screen yet. If it ends with an error, stop: see [When the script refuses](#when-the-script-refuses).
2. **Everybody who is logged in saves their work and logs out.** The next step closes all desktop sessions.
3. Press Ctrl+Alt+F3, log in, and start the new login screen:

   ```sh
   sudo systemctl restart cosmic-greeter
   ```

4. The screen can switch by itself. Go back with Ctrl+Alt+F3, type `exit`, and press Ctrl+Alt+F1 (or F2). The new login screen shows.
5. Test it before you log in:
   - the size of everything, on each of your screens
   - the menus at the bottom left
   - what somebody here needs: "Enter name manually", keyboard layouts, accessibility
   - suspend, and wake up again
   - optional: a wrong password. It is a real failed attempt. Skip it if you do not know how many your system allows and this is the only administrator account. The preview shows the same without risk
6. Log in. Lock the screen and unlock it. Save your work, log out, and log in a second time.
7. If several people use the computer, each of them logs in once now, before you keep it.

**A trial ends with a reboot.** The stock login screen is then back. The files in `/opt/cosmic-login` stay, but nothing uses them.

If something is wrong, see [Problems with the login screen](#problems-with-the-login-screen).

### Test the undo once

Do this before you keep it, so that you know your way back works.

1. Everybody saves their work and logs out.
2. Press Ctrl+Alt+F3, log in and run:

   ```sh
   sudo /opt/cosmic-login/undo
   ```

3. Go back with Ctrl+Alt+F3 if the screen has switched, type `exit`, and press Ctrl+Alt+F1 (or F2). The stock login screen shows. Log in.

The undo also deletes the trial. To go on, do the [Trial](#trial) again from step 1.

### Keep

**From here on, a reboot does not bring the stock login screen back.** Check that you still have the paper from [Before the trial](#before-the-trial). If neither the login screen nor the text console works after this, you need a recovery system or a live USB system to repair the computer. If you could not do that, do not keep it.

Log in through the new login screen. Then, in a terminal on the desktop:

```sh
sudo scripts/login.sh keep
```

**Reboot only after it says "The new login screen is permanent".** At any error, stop: see [Problems with the login screen](#problems-with-the-login-screen). Everybody saves their work before the reboot. Then log in.

To install a new build later, start again at [Trial](#trial). `try` replaces the kept one with a trial, so run `keep` again after it.

### Undo the login screen

**This closes all desktop sessions and loses unsaved work.** Everybody saves first. It works from a terminal or from the text console (Ctrl+Alt+F3):

```sh
sudo /opt/cosmic-login/undo
```

It removes what `try` and `keep` installed, and starts the stock login screen. It does not remove `/etc/cosmic-lockscreen.conf`, which the stock screens do not read. If you used the text console, go back to it and type `exit`.

If the undo is missing or fails, use the second way. **It removes all changes to that service, not only ours, and reboots:**

```sh
sudo systemctl revert cosmic-greeter && sudo reboot
```

It leaves `/opt/cosmic-login`, which does nothing now. You can delete it, but only after you have logged in through the stock login screen. Look first:

```sh
ls -AR /opt/cosmic-login
```

Ours are `bin` with `cosmic-greeter` in it, `built-for`, `check`, `cosmic-greeter-macos`, `greetd.toml`, `id`, `sums` and `undo`. If there is nothing else: `sudo rm -r /opt/cosmic-login`.

### Apt updates and the login screen

- **An update of `cosmic-greeter` brings the stock login screen back** the next time the login screen starts, with System76's fixes. You need to do nothing. Our files stay until you run the undo.
- To get the new look back, wait until this repo has moved to the new version. Then [update the repo](#update-the-repo), preview, `try`, and `keep`.
- Updates of other packages do not switch it off. If the login screen misbehaves after one, use the undo.
- Before you remove the `cosmic-greeter` package, run the undo.
- The lock screen copy in `~/.local/bin` has no such check. See [Update the lock screen](#update-the-lock-screen).

## Update the repo

Run `git pull`, then repeat the version check in [part 1](#1-files-and-packages) and [the build](#2-build). `git pull` needs a branch that follows one on GitHub, as after `git clone`. If it says that there is no tracking information, or that the branch is gone, the login screen may be merged by now: run `git switch main`, and `git pull` again.

## Problems with the login screen

| What happens | What to do |
| --- | --- |
| Black or frozen screen | Press Ctrl+Alt+F3, log in, and use the paper. If the text console does not open either, hold the power button until the computer is off, and start it again. That ends a trial. After `keep` it does not: you need a recovery system or a live USB system |
| The stock one shows instead of the new one | Log in and run `sudo journalctl -b -t cosmic-login`. It says why. See the next three lines |
| ... because the package or a file changed | It stays stock, also after a reboot, until you run the undo or a new `try` |
| ... because the last two starts did not end well | The new one was started twice in a row without a login. After `keep`, a reboot brings it back. In a trial, run `try` again |
| ... and there are no entries | This does not prove that the new one started. Has the computer rebooted since `try`? Did you do step 3 of the trial? If that is not it, run `sudo systemctl status cosmic-greeter` and `sudo journalctl -b -u cosmic-greeter`. Press `q` to leave |
| "Authentication failed" shows on the stock one before you type | This can happen after a crash of the new one. Just log in |
| `keep`: "there is no trial from this boot" | The computer has rebooted. Start again at [Trial](#trial) |
| `keep`: "nobody has logged in through the new login screen" | Save your work, log out, and log in through the new one. If the stock one shows, do steps 2 to 4 of the trial. Then `keep` |
| `keep`: "its last start did not end with a login" | Save your work, log out, and log in through the new one. Then `keep`. If the stock one shows, run `try` again |
| Another error from `keep` | Read it. If it says "IS permanent", `keep` worked, and there is nothing to do: a reboot removes the file that is left. If not, and you came from a trial, nothing was made permanent, except when it says "MAY BE PERMANENT", or when `keep` was interrupted at its very end. Then, or if you are not sure, run the undo |
| The undo says that something else is in a folder | It is not ours, so the undo left it there. It can also have the name of one of our files, for example a folder with that name. If the undo does not report an error too, the stock login screen is back all the same |
| The undo: "this did not work completely" | The lines above it say what stayed. The login screen is restarted all the same, if `cosmic-greeter` is the one in use |

### When the script refuses

`login.sh` checks the following first. If something is wrong, it says so and the login screen stays as it was:

- The package `cosmic-greeter` is installed, and its version ends in the commit in `upstream.pin`.
- The files of that package are as packaged, as far as `dpkg --verify` can tell. Changes in its settings files are not reported, except in the lines that start greetd and the login screen.
- `cosmic-greeter` is the login screen in use, not another display manager.
- The service has no other changes ("drop-ins"). The name `cosmic-login.conf` is ours: a file with that name is replaced without a look at what is in it.
- `/opt/cosmic-login` holds only our files, and only root can write to it.
- The new program runs, and has the same version as the stock one.
- No other `try`, `keep` or undo is running.

Do not work around it. If `try` fails later than that, the login screen is stock.

## What is untested

**Login screen: it works on one Pop!_OS 26.04 laptop**, with its real graphics card and Pop!_OS's own packages: the preview, logging in and `sudo` on the text console, the trial, a login, suspend and wake, the test of the undo, `keep`, and a reboot after it.

Not confirmed on a real computer:

- the restart and shut down buttons
- the menus and the sizes in detail
- two screens
- the stock one taking over after a crash or an apt update

The rest was tested on software screens only. In an Ubuntu 26.04 container with the real greetd and `cosmic-comp`, but home-made packages: log in and out, try, keep, undo, `systemctl revert`, restarts of the container, a package update and crashes. With fakes for the rest: menus, settings, messages, sizes, two screens and the preview.

**Lock screen: an earlier version**, with another password field and no settings, worked on one Pop!_OS 26.04 laptop with a 4K screen and a binary built on Ubuntu 26.04: the preview, the install, lock and unlock, suspend and wake (still locked, then unlocks), log out and in, and a reboot. The version with the new password field is now installed on the same laptop. The details of the field and the settings were tested only on software screens.

Not confirmed on a real computer:

- the settings for the buttons
- the undo and the last resort
- typing after switching to another keyboard layout
- the on-screen keyboard as it is now
- two screens

Tested only in headless desktops, on Debian: a crash of the lock screen (the compositor stays locked) and, not in COSMIC, two screens and changing the size or scale of the screen while locked.
