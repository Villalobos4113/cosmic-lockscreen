# Security

A lock screen protects a session while its owner is away, so we treat every change to it as security-sensitive.

## Rules for changes

- Never weaken or bypass PAM authentication.
- Never weaken session-lock behaviour. If the lock screen crashes or fails, the session must stay locked.
- Never log, store or display passwords.
- Do not show private content on the locked screen that upstream does not show.

## Reporting a vulnerability

Do not put details in a public issue or pull request.

1. Open the repo's **Security** tab. If there is a **Report a vulnerability** button, use it.
2. If there is no button, open an issue that only asks for a private channel. Do not include any details, not even which part is affected.

There are no releases yet, so only the `main` branch is supported.

If the problem is also in unmodified [cosmic-greeter](https://github.com/pop-os/cosmic-greeter), it belongs to upstream. Report it to them privately, and write that report yourself, without AI.
