# Cosmic Lockscreen

A macOS-style lock screen for the [COSMIC desktop](https://github.com/pop-os/cosmic-epoch) on Pop!_OS 26.04, developed in the open.

This is an independent project. It is not affiliated with System76 or Apple.

## Status

**There is nothing to install yet.** The repo has the tooling to fetch, patch and build upstream, but no lock screen changes. See [STATE.md](STATE.md).

## How it works

The COSMIC lock screen is part of [cosmic-greeter](https://github.com/pop-os/cosmic-greeter), in `src/locker.rs`. The same binary is also the login greeter. This repo keeps a series of patches for one fixed upstream commit, not a copy or a fork:

- `upstream.pin`: the upstream commit
- `patches/`: our changes, one patch per commit (empty for now)
- `upstream/`: a local clone with the patches applied (not in git)

## Goals

- A macOS-style lock screen for COSMIC on Pop!_OS 26.04.

## Non-goals

- Replacing the login greeter or changing how it behaves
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

If you already have rustup from rustup.rs, leave the `rustup` package out. Nothing here installs the result. Do not run upstream's `just install`: it replaces your login greeter and lock screen.

To change the code, commit in `upstream/` and run `just export`. [CONTRIBUTING.md](CONTRIBUTING.md) has the details.

## Credits

- [pop-os/cosmic-greeter](https://github.com/pop-os/cosmic-greeter) by System76 and contributors: the code this project patches.
- [cityji/cosmic-lockscreen-mac](https://github.com/cityji/cosmic-lockscreen-mac) (GPL-3.0): earlier work on a macOS-style lock screen for COSMIC on Pop!_OS 24.04. None of its code is included here.

## License

[GPL-3.0-only](LICENSE), the same as upstream.
