---
description: "ChargeKeeper tests: assert-based self-checks of the pure logic, run by make check."
paths:
  - "Shared/**"
  - "Tests/**"
---

# Tests

- Runner: `make check` compiles `Shared/SharedConstants.swift`, `Shared/Model.swift`, the pure logic files of `Shared/` (`Logic.swift`, `HealthSeries.swift`, `KeepAwake.swift`, `HistoryText.swift`, `Schedule.swift`, `PowerSamples.swift`, `Layout.swift`, `PowerFlowLayout.swift`, `DiagnosticLog.swift`, `USBDeviceNames.swift`), `Shared/Client.swift` (socket client error messages), `App/Strings.swift` (French table), `App/SettingsIndex.swift` (settings search) and `Tests/LogicCheck.swift` with `swiftc` and runs it. Plain `assert`, no XCTest.
- Test the pure logic in those `Shared/` files (charge policy, schedule, health series, power samples, log). A new pure logic file joins the `make check` list in the `Makefile`. Hardware (SMC, PowerUI, IOKit) and SwiftUI views are not unit tested: keep logic out of them so it stays testable.
- One function per behavior, named after the behavior; no comment.
- Every bug fixed in `Shared/` → an assertion that fails without the fix. New non-trivial logic (branch, loop, date math) → at least one assertion. No test for a one-liner.
- UI changes: verify with a rendered snapshot or the local build, and measure CPU/memory with the menu closed. Draw the snapshot in an offscreen `NSHostingView` (borderless `NSWindow` never ordered in, `cacheDisplay(in:to:)`), as the kit's renderer does (kit ADR 0015): `ImageRenderer` draws a yellow placeholder over any `NSViewRepresentable` or AppKit-backed control, which the menu, Dashboard and Settings all hold (`WindowVisibility`, the menu's limit `TextField`). `ImageRenderer` suits only a view with no AppKit-backed part.

## Simulator

- Optional kit `chargekeeper-sim` (private repo `Vlor999/chargekeeper-sim`), kept outside this repo, at `${CHARGEKEEPER_SIM:-$HOME/dev/chargekeeper-sim}` (written `$SIM` below). The kit is absent when `$SIM/sim` is not an executable file: validate visible changes manually as before.
- Kit present but `sim` exits 2 (build, patch or scenario error, or a renderer failure such as "no window server session"): validate manually as when the kit is absent, and quote the error line `sim` printed in the hand-back and the PR body. A `sim: runner crashed (exit N)` line can be a ChargeKeeper crash under the scenario: examine it (run folder kept) before falling back.
- It copies a clone, patches the copy (the clone is never written), fakes the hardware below the service's real parsers (IORegistry, USB-C, SMC, MCL, sleep, `pmset`, IOPM, notifications, `powermetrics`) and drives the service in simulated time. It renders the menu, Dashboard and Settings with the app's own code (PNGs, EN/FR strings). No root, no real hardware call; the renderer needs a logged-in GUI session.
- `"$SIM"/sim run <clone> "$SIM"/scenarios/<name>.json`: one scenario → `$SIM/runs/<date>-<name>/report.md` (per step: state, recorded writes, notifications, history, headline; PNGs at snapshot steps). Exit 1 on a failed expectation, 2 on a build, patch or scenario error or a renderer failure (no GUI session; the run folder is kept).
- `"$SIM"/sim check <clone> [--ref <git-ref>]`: the selftest and every scenario of `$SIM/scenarios/`, summary in `$SIM/runs/<date>-check/summary.md`; `--ref` tests a commit through `git archive`. Exit 1 on a failed expectation or selftest, 2 on a build, patch or scenario error or a failed run. Scenarios marked as a known ChargeKeeper bug are listed, not failed; one that now passes fails with `fixed?` (remove its `knownBug`). With `fixedIn` (the fix's full sha) next to `knownBug`, the marker applies only to a tested commit (the `--ref`, or the clone's `HEAD`) that lacks the fix; on one that contains it, a failure prints `FAIL <scenario>: regression of <bug>, fixed in <sha7>` and fails (kit ADR 0018). A line with `fetch it` means the clone lacks the `fixedIn` commit, so the scenario was treated as a known bug: `git fetch` in the clone and run again.
- Keep the kit green on `origin/dev`: a ChargeKeeper change that makes `sim check` exit 2 (patch anchor, count or wiring contract) is followed by a kit PR before the next ChargeKeeper merge or release. A behaviour change no scenario covers gets a kit scenario that fails when the fix is reverted (kit PR, one per issue).
- A simulation report replaces a kind of manual check only once that kind has been confronted with reality on the owner's Mac (kit ADR 0008; so far: plug and unplug). The owner validates one report per PR.
- Stays manual (kit ADR 0010): the real charge curve over hours, real sleep and lid behaviour, the MagSafe LED colour, macOS publishing delays and the displayed percent as macOS publishes it, the views each report lists as drawn differently from the screen, subjective approval of charts and icons.
