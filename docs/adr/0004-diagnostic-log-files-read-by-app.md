# 0004. Diagnostic log: daily files written by the service, read directly by the app

- Status: Accepted
- Date: 2026-11-03

## Context

The service logged to stdout, which launchd sends to `/var/log/jauge.log` with no size bound. Settings needed a Diagnostic pane (ported from PR Radar) with a log viewer and retention settings.

## Decision

- The service writes one file per UTC day in `/Library/Application Support/Jauge/Logs/` (`root 0644` files in a `root 0755` folder), one line per entry: `<ISO 8601 UTC> <level> <message>`.
- The app reads the files directly; the socket only gains the two settings fields (`logEnabled`, `logDays` clamped to 1–90 in `mutate`).
- Bounds: whole-day retention, 5 MB per day plus one notice line, a lasting SMC write failure logged once per key.
- File safety: root-owned folders not writable by group/other (`lstat`), `O_NOFOLLOW`, regular single-link files, purge only of names matching the date pattern.
- The viewer loads on open and on Reload only, with no polling.

## Alternatives considered

- Sending the log over the socket: not taken, reading the files keeps the protocol unchanged.
- PR Radar's 24 h / 7 days / custom retention picker: replaced by a stepper.

## Consequences

- `/var/log/jauge.log` now only gets early errors and crash output.
- A day-based purge needs no partial rewrite, so no temporary file to secure.

## Sources

- PR #27; `README.md` § How it works.
