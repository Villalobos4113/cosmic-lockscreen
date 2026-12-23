# Decisions

Newest last. Add a new entry when a decision changes; do not rewrite old ones.

## 1. License: GPL-3.0-only

- **Context:** the patches are derived from cosmic-greeter, whose sources are marked GPL-3.0-only.
- **Decision:** the whole repo is GPL-3.0-only. `LICENSE` is upstream's file, byte for byte.
- **Why:** patches to GPL code must stay under the GPL, and one license is simpler than two.
- **Consequence:** scripts carry SPDX headers. Imported code must be compatible with GPL-3.0-only.

## 2. A patch series, not a fork or a copy

- **Context:** we change a small part of a project that keeps moving.
- **Decision:** keep `git format-patch` files in `patches/`. Scripts clone upstream into `upstream/` (not in git), apply the series with `git am`, and export commits back.
- **Why:** our changes stay small and easy to review, and moving to a new upstream version is explicit.
- **Consequence:** contributors work in `upstream/` and must run `just export`. The scripts refuse to run when they could lose work.

## 3. Pin upstream to 55719f95d277c1b2b00aee866dd4aa7ef2fb193e

- **Context:** the target is Pop!_OS 26.04, whose apt candidate was reported as version 1.12.0 at this commit. Many installs still have `4a3a434efc25e4131f2e305323588d762afcdb96`.
- **Decision:** pin the newer commit, by full hash, in `upstream.pin`.
- **Why:** it adds `355fa9047a2cc5300a4addf2e76c5803d54a2cc2`, which clears the password prompt on unlock. The only other changes between the two are translations.
- **Consequence:** builds are repeatable. Changing the pin is a reviewed change: edit `upstream.pin`, run `just setup`, fix what fails, build, export.

## 4. No AI-assisted work goes upstream

- **Context:** this repo accepts AI-assisted work. Upstream's pull request template requires "I have not included any LLM (also known as AI) generated content in this PR, including code, comments, and descriptions", and certification of the Developer Certificate of Origin.
- **Decision:** nothing AI-assisted from this repo is ever submitted upstream. The maintainer writes upstream PRs by hand.
- **Why:** submitting it would break upstream's rules and make a false statement.
- **Consequence:** changes here may never reach upstream, so we carry the patches ourselves.

## 5. Build with git-lfs and the git command

- **Context:** upstream keeps `res/background.png` in Git LFS and compiles it into the binary. Without git-lfs the build passes but embeds a small text file instead of the image. Also, a dependency URL in upstream ends in `//`, and GitHub answers 404 to cargo's built-in git client for it.
- **Decision:** setup requires git-lfs and enables it only in the config of the `upstream/` clone. `just build` sets `CARGO_NET_GIT_FETCH_WITH_CLI=true`.
- **Why:** both problems are upstream's, and this avoids patching the source.
- **Consequence:** building in `upstream/` without `just build` needs that variable too.

## 6. Test builds in a virtual machine first

- **Context:** the lock screen and the login greeter are the same binary, so a bad build can lock people out.
- **Decision:** run builds in a Pop!_OS 26.04 virtual machine with snapshots before trying them on a real computer.
- **Why:** a snapshot undoes a broken login or lock screen.
- **Consequence:** the virtual machine must exist before feature work starts.

## 7. Install per user, and preview in a window first

- **Context:** this replaces decision 6. The lock screen and the login greeter are the same binary, but a copy installed for one user is only used by that user's own session. A bad build there cannot break login.
- **Decision:** install per user in `~/.local/bin`. The login screen stays stock. Before any install, preview the lock screen in a window on the laptop. The virtual machine step is dropped.
- **Why:** it keeps the login screen out of reach of our changes, and a preview is quicker than keeping a virtual machine.
- **Consequence:** the system binary is never replaced. A bad build can still break the user's own lock screen, so the preview comes first. The preview and the install have worked on a laptop.

## 8. One small layout patch, with two accepted limits

- **Context:** the lock screen protects a session, and the patch must be carried over to every upstream update.
- **Decision:** one patch, only in `src/locker.rs`: the view, and the code that sizes its surface. Upstream's widgets, PAM text and messages stay. The surface covers the whole screen and follows size changes while locked. Only the password field is marked for blur. The picture for users without one is drawn in the code, because COSMIC's icon theme has none.
- **Why:** a small patch is easier to review and to move to a new upstream version. Marking the whole surface would blur the whole wallpaper.
- **Consequence:** the maintainer accepts two limits: text is faint on light wallpapers, because the gradients are at half strength, and the on-screen keyboard covers the password field, because it stays at the bottom.

## 9. The login screen may change its look, not its behaviour

- **Context:** this updates decision 7, which kept the login screen stock. The lock screen patch works on a laptop, and the login screen, in the same binary, still looks different.
- **Decision:** the login screen gets the look of the lock screen. How it behaves stays as upstream. The maintainer approves a mockup, `docs/mockup-login.html`, before any code is written. Agents never install a build; the maintainer may, after a good preview.
- **Why:** both screens should look alike. A broken login screen can lock people out, so its behaviour stays untouched and a person decides about every install.
- **Consequence:** rules 3 and 4 in `AGENTS.md` change. Patches may touch the view in `src/greeter.rs`. Until such a patch exists and is installed, the login screen stays stock.

## 10. The login screen: install next to the stock one, trial first

- **Context:** decision 9 allows a new look for the login screen. A broken login screen keeps everybody out, a trial must be easy to leave, and updates of the package must keep working. Both screens also need the same settings and the same drawing code.
- **Decision, install:** `scripts/login.sh` puts the files in `/opt/cosmic-login`. One drop-in file for `cosmic-greeter.service` makes the service use them. No packaged file changes. `try` puts the drop-in in `/run`, so a reboot ends the trial. `keep` puts it in `/etc`, and only after a login through the new screen.
- **Decision, back to stock:** the service runs `/opt/cosmic-login/check` before greetd. If a file is missing or changed (the program itself is only checked for being there, to start fast), or the user of the login screen cannot read and run a program, or the package version or the packaged greetd configuration is not the one it was installed for, the service starts the stock setup. The wrapper checks the package version again at each start of the login screen. So a changed file or configuration is noticed after a restart of the service or a reboot, a changed package version also after a log out. Ours starts only when `check` says "ok". For the stock setup, the service runs the start command that the packaged unit has at that moment, and the command we know only if that one cannot be used. After that, a small wrapper starts the stock login screen when the patched one crashes, and after two starts in a row that did not end with a login. The marks of starts and logins carry the id of the install, so an old login screen that still runs says nothing about a new install. `undo` removes only our own files.
- **Why:** a way back must not need a working login screen. The check comes before greetd, so the stock setup is complete, and deleting `/opt/cosmic-login` by hand also gives stock. Not `/usr/local/bin`: programs there are found before the packaged ones, for every user. The copy would also become everybody's lock screen, a reboot would not remove it, and after an update it would hide the new packaged version. One bad start is allowed, because a restart of the service from outside looks the same as a crash.
- **Decision, settings:** `/etc/cosmic-lockscreen.conf` has one `key = value` per line. A bad line is ignored. A file that is missing or cannot be used means the defaults. It is read once, when a screen starts. The code is a new module, `src/settings.rs`, in patch `0001`.
- **Why:** this format needs no new dependency, and a wrong line or an unreadable file cannot stop the login screen from starting. A valid setting can still keep people out: with `users = off` nobody can choose another user or enter a name, and with `auto` and one listed user, people who are not listed cannot log in. Only when no user is listed does the button always show. `INSTALL.md` warns about both. Reading once needs no code that watches the file, and the buttons never change under the user. Both screens need the module, so it is in the first patch. It is not in `src/common.rs`, because upstream's shared code must not change.
- **Decision, drawing:** the shared drawing code stays in `src/locker.rs`, and `src/greeter.rs` uses it. The surface of the login screen covers the whole output, as on the lock screen. The fields on both screens are white at 0.10 with no blur behind them. This changes decision 8, which marked the password field for blur and kept the patch in one file.
- **Why:** moving the code to a file of its own would make the patches bigger and harder to carry over. The buttons and the clock are at the edges of the screen, so upstream's smaller surface has no room for them. The maintainer chose the field without blur. Menus are still blurred, but `src/common.rs` only blurs a menu when a second rectangle is there. So the code tracks a point of half a pixel, which gives no blur itself.
- **Decision, preview:** patch `0003` adds an example program that runs the real login screen code with fakes around it. `scripts/preview.sh --login` starts it.
- **Why:** the login screen cannot run in a window without greetd. As an example, the program is never a part of the installed binary.
- **Consequence:** an update of `cosmic-greeter` brings the stock login screen back until the pin moves and someone installs again. Nothing notices a login screen that is frozen or blank, and stock does not help when the graphics, the compositor or greetd itself fail: then a person has to run the undo from a text console. If that does not work either, a kept install needs a recovery or live USB system. The shell reads the packaged start command, not systemd, so an unusual line in a future package (specifiers like `%i`, escapes) could be read wrongly. The undo removes our part. The lock screen copy in `~/.local/bin` has no such checks.
