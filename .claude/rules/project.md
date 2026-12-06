---
description: "ChargeKeeper project rules: branches, commits, PRs, validation, release, security."
---

# Project

## Branches

- `dev` = working branch (default). Small change: commit directly on `dev`. Otherwise branch `<type>/<slug>` from `origin/dev` → PR to `dev` (skill `worktree`).
- `main` only receives the `dev → main` PR, as a merge commit (no squash: `dev` and `main` would diverge). Enforced by the ruleset and the `source-branch` check.
- Merge to `main` = release when `VERSION` is new (`docs/release.md`). No manual tag. Bump `VERSION` on `dev` before opening the release PR.
- No force-push or deletion on `dev`/`main`. After a push, fix with a new commit, not `--amend`.

## Commits and PRs

- Conventional Commits (`feat`, `fix`, `perf`, `ci`, `chore`, `docs`, `refactor`, `test`), with the `Co-Authored-By` trailer.
- Atomic commits ordered by dependency: skill `logical-commit-sequencer`.
- PR body: `## Intent` / `## Choices and caveats`. No question in the body: an open decision is settled with the user before the PR is opened.
- Review: skill `mr-review`.

## Validation

- Green checks before any push (`CLAUDE.md` § Checks). Never `--no-verify`.
- Visible change: simulation report validated once by the user (`test.md` § Simulator), or a local demo validated by the user when the kit does not cover the change, before commit.
- Stay inside the requested scope: no refactor, no speculative feature. Simplicity first.
- Menu bar app: nothing may run while no window is open (no animation, no polling). Measure CPU and memory with the menu closed after a UI change.
  - Single exception, in the root service: it runs `powermetrics` continuously for the CPU, GPU and Neural Engine power history, at the interval the user sets in Settings > Diagnostic (1, 2, 5, 10 or 30 s, default 5 s), or not at all when turned off. Measured with the menu closed on M4 Pro / macOS 27.2: 0.68 % CPU, 5 MB RSS at 5 s; about 3.2 % CPU at 1 s (6 MB). The app still runs nothing while no window is open.
  - Exception in the app: a banner notification (heat, limit, calibration, adapter, keep awake on low battery) received with no window open makes one `.status` fetch to build the banner, throttled with `statusChanged` to one per second (`minSecondsBetweenStatusFetches`).
  - While keep awake is on (menu), the service also holds an IOPM PreventUserIdleSystemSleep assertion (and, with the lid closed option, SleepDisabled). Its end has a one-shot timer, and the battery threshold is checked on every tick (power source changes, the service's 30 s loop, `.status` requests). Ticks run only in full wake (`tickGate`): a check due during sleep or dark wake waits for the full wake.

## Security

- The service runs as root: every socket input is validated or clamped (`Daemon/Daemon.swift` `mutate`), the socket stays `root:admin 0660`, external commands use absolute paths and fixed arguments.
- Battery safety: on exit or crash recovery the service never leaves discharge on or sleep disabled.
- Keep awake: the `keepAwake` socket command only takes a duration from the closed `KeepAwakeDuration` list (other values fail to decode), and the battery threshold is clamped to 5–50 %. It is cleared on stop and on crash recovery, and kept only across a restart for an update (`updateRestart` marker). The lid closed option is allowed on battery (user decision), guarded by the battery threshold.
- `reenableSleepIfNotWanted` (socket name `resetSleep`) takes no argument and re-enables sleep only when the service's own `sleepDisabledWanted` is false.
- Never print or commit signing material or the Sparkle private key.
- GitHub workflows: actions pinned by SHA, minimal `permissions`, third-party code (XcodeGen, Sparkle) fetched and pinned before signing secrets are loaded, third-party-controlled values passed through `env`, never interpolated in `run`.
