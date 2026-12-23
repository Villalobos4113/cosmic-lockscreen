# Cosmic Lockscreen

A macOS-style lock screen for the [COSMIC desktop](https://github.com/pop-os/cosmic-epoch) on Pop!_OS 26.04, developed in the open.

This is an independent project. It is not affiliated with System76 or Apple.

## Status

**The patch works on one Pop!_OS 26.04 laptop, installed for one user.** The undo has not been confirmed on a real computer. [INSTALL.md](INSTALL.md) explains how to build it, preview it in a window, install it for one user and undo it. See also [STATE.md](STATE.md).

The approved design is in [docs/mockup.html](docs/mockup.html). It also shows a new password field and button settings that the patch does not have yet.

**The login screen is in progress.** It will get the same look. There is only an approved design so far, in [docs/mockup-login.html](docs/mockup-login.html), and no code: the login screen is still the stock one.

The accessibility button will be off by default on the login screen; it will be possible to turn it on in `/etc/cosmic-lockscreen.conf`.

### Known limits

- The on-screen keyboard covers the password field. A physical keyboard still works.
- On screens lower than about 515 logical pixels, the avatar overlaps the clock.
- If the screen size or scale changes at the very moment of locking, the layout can keep the old size until the next change or lock. Typing the password still unlocks.
- On light wallpapers, most text is below the usual contrast targets. The mockup has the numbers.
- Tested on one laptop only. [INSTALL.md](INSTALL.md#what-is-untested) lists what is not confirmed.

## How it works

The COSMIC lock screen is part of [cosmic-greeter](https://github.com/pop-os/cosmic-greeter), in `src/locker.rs`. The same binary is also the login greeter, in `src/greeter.rs`. This repo keeps a series of patches for one fixed upstream commit, not a copy or a fork:

- `upstream.pin`: the upstream commit
- `patches/`: our changes, one patch per commit
- `upstream/`: a local clone with the patches applied (not in git)

## Goals

- A macOS-style lock screen for COSMIC on Pop!_OS 26.04.
- The same look for the login screen (in progress).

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
```

If you already have rustup from rustup.rs, leave the `rustup` package out. `just` has no install recipe on purpose: see [INSTALL.md](INSTALL.md). Do not run upstream's `just install`: it replaces your login greeter and lock screen.

To change the code, commit in `upstream/` and run `just export`. [CONTRIBUTING.md](CONTRIBUTING.md) has the details.

## Credits

- [pop-os/cosmic-greeter](https://github.com/pop-os/cosmic-greeter) by System76 and contributors: the code this project patches.
- [cityji/cosmic-lockscreen-mac](https://github.com/cityji/cosmic-lockscreen-mac) (GPL-3.0): earlier work on a macOS-style lock screen for COSMIC on Pop!_OS 24.04, and our visual reference. None of its code is included here.

## License

[GPL-3.0-only](LICENSE), the same as upstream.
