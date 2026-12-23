# Cosmic Lockscreen

A macOS-style lock screen for the [COSMIC desktop](https://github.com/pop-os/cosmic-epoch) on Pop!_OS 26.04, developed in the open.

This is an independent project. It is not affiliated with System76 or Apple.

## Status

Both screens are written and can be previewed in a window. [INSTALL.md](INSTALL.md) explains how to build, preview, install and undo each one.

- **Lock screen:** an earlier version works on one Pop!_OS 26.04 laptop, installed for one user. The version with the new password field is now installed there. The settings for its buttons and the undo have not been confirmed on a real computer.
- **Login screen:** works on one Pop!_OS 26.04 laptop, first as a trial, then kept, also after suspend and a reboot. The undo worked there too. The restart and shut down buttons and two screens are among the things not confirmed there. It installs next to the stock one, as a trial that ends with a reboot.

Some buttons are off by default: on-screen keyboard and keyboard layout on both screens, and accessibility on the login screen. You can turn them on in `/etc/cosmic-lockscreen.conf`. [cosmic-lockscreen.conf.example](cosmic-lockscreen.conf.example) has all the settings.

The approved designs are [docs/mockup.html](docs/mockup.html) and [docs/mockup-login.html](docs/mockup-login.html). See also [STATE.md](STATE.md).

### Known limits

- The on-screen keyboard covers the password field. A physical keyboard still works.
- The buttons for the on-screen keyboard, the keyboard layout and accessibility are off by default. Turn them on if somebody needs them to log in.
- Once shown, a password stays shown, also after you delete all of it, until you hide it again with the eye button. The button is not there while the field is empty.
- The eye button also works while the password is being checked, as on the stock screens.
- On screens lower than about 515 logical pixels, the avatar overlaps the clock.
- If a screen reports no size, or its size or scale changes at the very moment of locking, the lock screen can be laid out for another size until the next change or lock. Typing the password still unlocks.
- On light wallpapers, most text is below the usual contrast targets. The mockups have the numbers.
- Login screen: many long system messages can reach the clock. In a test, 12 long ones did at 1280x720.
- Login screen: after a burst of many display changes, it can show the old size for some seconds.
- Login screen: with a wallpaper file above about 9 MB, your picture and theme can be missing. The stock one has the same problem. Seen only in a test.
- Login screen: the stock one takes over after a crash, but not if the new one freezes or stays blank, or if the graphics, the compositor or greetd fail. Then the undo from a text console is the way back.
- Both screens were tested on one laptop only. [INSTALL.md](INSTALL.md#what-is-untested) lists what is not confirmed.

## How it works

The COSMIC lock screen is part of [cosmic-greeter](https://github.com/pop-os/cosmic-greeter), in `src/locker.rs`. The same binary is also the login greeter, in `src/greeter.rs`. This repo keeps a series of patches for one fixed upstream commit, not a copy or a fork:

- `upstream.pin`: the upstream commit
- `patches/`: our changes, one patch per commit
- `upstream/`: a local clone with the patches applied (not in git)

## Goals

- A macOS-style lock screen for COSMIC on Pop!_OS 26.04.
- The same look for the login screen.

## Non-goals

- Changing how the login screen behaves
- Changing authentication
- Sending AI-assisted work upstream (see [CONTRIBUTING.md](CONTRIBUTING.md))
- Prebuilt binaries in git

## Development quick start

On Ubuntu or Pop!_OS 26.04:

```sh
sudo apt-get install $(grep -v '^#' packages.txt)
just setup    # clone upstream at the pin and apply patches/
just build    # release build, in upstream/target/release/
just test     # the unit tests
just build-preview    # the login screen preview, for scripts/preview.sh --login
```

If you already have rustup from rustup.rs, leave the `rustup` package out. `just` has no install recipe on purpose: see [INSTALL.md](INSTALL.md). Do not run upstream's `just install`: it replaces your login greeter and lock screen.

To change the code, commit in `upstream/` and run `just export`. [CONTRIBUTING.md](CONTRIBUTING.md) has the details.

## Credits

- [pop-os/cosmic-greeter](https://github.com/pop-os/cosmic-greeter) by System76 and contributors: the code this project patches.
- [cityji/cosmic-lockscreen-mac](https://github.com/cityji/cosmic-lockscreen-mac) (GPL-3.0): earlier work on a macOS-style lock screen for COSMIC on Pop!_OS 24.04, and our visual reference. None of its code is included here.

## License

[GPL-3.0-only](LICENSE), the same as upstream.
