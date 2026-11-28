# 0011. CPU, GPU and Neural Engine power from powermetrics running continuously in the root service

- Status: Accepted (sampling interval amended by [0012](0012-fixed-power-sampling-intervals.md))
- Date: 2026-11-08

## Context

The user asked for CPU, GPU and Neural Engine power, in the spirit of asitop/mxtop and Watt, which read `powermetrics` as root. The project rule says nothing runs while no window is open. The user then wanted a continuous 5 min history already filled when the menu opens.

## Decision

- The root service spawns `/usr/bin/powermetrics` at launch and keeps it running (one sample every 5 s at first), keeping a 5 min history in memory, lost on service restart.
- This is an explicit exception to the closed-window rule, written in `.claude/rules/project.md` with its measured cost (0.68 % CPU, 5 MB RSS at 5 s, M4 Pro / macOS 27.2).
- Spawn hardening: absolute path, fixed arguments, empty environment, `POSIX_SPAWN_CLOEXEC_DEFAULT`, signals reset in the child, SIGKILL 5 s after an unanswered SIGTERM, terminated on service exit and update, unrequested exits retried every 60 s with rate-limited logs. Nothing from the socket reaches the arguments.
- Watts are computed from the energy fields over `elapsed_ns`; the parser is tested against a real trimmed sample.
- The history is sent only on `status(soc: true)`, which the app asks for while a window is open.

## Alternatives considered

All tried or measured in session `1423c34d-…` (2026-11-07 to 11-08):

- IOReport in the app, no root: first recommendation, the user chose `powermetrics` in the service instead.
- `powermetrics` on demand, only while a window is open (built and measured first): no history while the menu is closed.
- IOReport "Energy Model" read by the service on its 5 s tick (built): on macOS 27 the CPU and ANE counters stay frozen without an Apple entitlement, even as root; they only move while `powermetrics` samples. Rejected.
- CLPC energy counters (macmon's approach): rely on per-chip report IDs reverse-engineered for each macOS release. Rejected for maintenance.
- On-demand `powermetrics` keeping the points with gaps: recommended, the user chose continuous sampling.

## Consequences

- Permanent root process and CPU cost; the interval became a user setting ([0012](0012-fixed-power-sampling-intervals.md)).
- The landing page and README figures must match the measured cost (PR #48).
- CPU/GPU usage % was dropped; the power flow keeps a single MacBook node and power has its own graph.

## Sources

- PR #31; commit 0d0f20c (rule exception); `.claude/rules/project.md` § Validation.
- Session `1423c34d-7115-4154-a9e9-76950d0d300e.jsonl` (2026-11-07 to 2026-11-08): source, metrics and placement answered by the user; IOReport test as root; choice of continuous sampling.
