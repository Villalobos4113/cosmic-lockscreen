# patches/

The patch series on top of the commit in [`upstream.pin`](../upstream.pin), applied in file name order.

- `0001`: the macOS-style lock screen, the drawing code that both screens share, and the settings (`src/settings.rs`).
- `0002`: the login screen in the same style (`src/greeter.rs`).
- `0003`: a preview of the login screen, an example program (`examples/preview.rs`). It is not in the installed binary.

Do not edit these files by hand. Commit in `upstream/`, then run `just export`.
