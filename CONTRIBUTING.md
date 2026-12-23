# Contributing

Issues and pull requests are welcome. The maintainer (Fernando) approves merges.

## AI-assisted work must never go upstream

This repo accepts AI-assisted work. [cosmic-greeter](https://github.com/pop-os/cosmic-greeter) does not. Its pull request template requires these statements, among others:

> I have not included any LLM (also known as AI) generated content in this PR, including code, comments, and descriptions.

> I have read the [Developer Certificate of Origin](https://developercertificate.org/) and certify my contribution under its conditions.

So **never submit AI-assisted work from this repo upstream**, in whole or in part. Upstream PRs from this project are written by the maintainer, by hand.

In pull requests to this repo, say if you used AI.

## Making a change

1. Install the packages and run `just setup` (see the [README](README.md)).
2. Edit and commit in `upstream/`, on branch `cosmic-lockscreen`. One logical change per commit, no merge commits.
3. Run `just build`, `just test` and `just build-preview`. All must pass. The build check on pull requests runs the same three.
4. Run `just export`. It rewrites `patches/` from your commits.
5. Commit the result here and open a pull request. Say what you tested.

To remove the last patch, run `git -C upstream reset --hard HEAD~1`, then `just export`.

After a `git pull` that changes `patches/` or `upstream.pin`, run `just setup` again.

### When a script refuses

The scripts stop when they could lose work, and say why. `just setup --force` starts again: it deletes uncommitted changes in `upstream/`, but keeps commits on a `backup/...` branch there.

If a patch does not apply, `upstream/` stays in the middle of `git am`. Fix the conflict there, run `git am --continue` and `just export`. Or fix the patch file and run `just setup` again.

## Pre-commit hook

It refuses binaries, files over 512 KiB, and `AGENTS.md` or `STATE.md` over 4096 bytes. Enable it once per clone:

```sh
git config core.hooksPath .githooks
```

## Rules

- Do not change PAM, session-lock or login greeter behaviour. See [SECURITY.md](SECURITY.md).
- No binaries, secrets or personal data in git.
- Contributions are licensed under GPL-3.0-only. New scripts need an SPDX header.
- Record technical decisions in [DECISIONS.md](DECISIONS.md).
