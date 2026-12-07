---
description: "Protocol for implementation and review subagents on ChargeKeeper: model, worktree, skills, output."
---

# Subagents

**One task = one subagent = one worktree = one PR to `dev`.**

## Launch

- **Model**: set on every launch (`model` of the Agent tool), based on the task.
  - Opus: implementation (code, tests, PR), design, security review, bug with an unknown cause.
  - Opus with effort `high` (`effort` of the Agent tool): `mr-review` reviewers (user preference).
  - Sonnet: bounded, mechanical task (docs, renaming, repetitive migration).
  - Haiku: read-only search and exploration.
  - Fable: planning or extreme fixes. **Ask the user first.**
  When in doubt, the more capable one, except Fable.
- **Isolation**: worktree from `origin/dev` (skill `worktree`, folder `.claude/worktrees/<slug>`). Never two agents on the same files.
- **Context in the prompt**: the task (or the GitHub issue), the applicable rules (`CLAUDE.md`, `.claude/rules/`), the known input files. The agent must not guess anything.
- **Simulator in the prompt**: for a change to behaviour or UI, name the kit scenario that covers it (`sim run`, report to hand back), or say that none does and that a kit scenario is needed.

## Skills to always give

- `logical-commit-sequencer`: atomic commits, ordered, before the push.
- `worktree` for an implementation, `mr-review` (read-only mode) for a review.

## Output requirements

1. Green checks before push (`CLAUDE.md` § Checks), including `sim check` on the branch when the kit is present.
2. Visible change: the agent does not commit before validation. It hands back to the orchestrator, which gets the user's validation of a simulation report (`test.md` § Simulator), or runs the local demo and gets the user's validation of it when the kit does not cover the change.
3. PR with `gh pr create --base dev`, format from `project.md`, no question in the body.
4. Final report: PR URL, decisions taken, work left.

## After review

- A subagent does not launch agents: the orchestrator launches the reviewers and consolidates.
- Review comments go back to the original agent (it has the context), which fixes them with new commits on the same branch.
- After merge: worktree removed.
- Parallel agents only on disjoint areas of the code.
