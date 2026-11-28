# 0015. Work on dev; a merge to main with a new VERSION is the release

- Status: Accepted
- Date: 2026-10-25

## Context

Releases are built, signed and notarized in CI. A release needs a single, deliberate trigger, and the released code must be what was integrated on the working branch.

## Decision

- `dev` is the working branch; changes land there directly (small) or by PR from `<type>/<slug>` branches.
- `main` only receives the `dev → main` PR, merged with a merge commit (no squash, so `dev` and `main` do not diverge). A ruleset and the CI `source-branch` check enforce that PRs to `main` come from `dev` of this repository.
- A push to `main` whose `VERSION` has no GitHub release yet runs `release.yml`. No manual tag. `VERSION` is bumped on `dev` before the release PR.
- No force-push or deletion on `dev` or `main`.

## Alternatives considered

Not recorded: the decision predates the available session transcripts.

## Consequences

- Every merge to `main` without a `VERSION` bump publishes nothing.
- CI check names `source-branch` and `check` are required by the ruleset and cannot be renamed freely (PR #50).

## Sources

- `.claude/rules/project.md` § Branches; `docs/release.md`; `.github/workflows/ci.yml`, `.github/workflows/release.yml`.
- Commit 2e96d81 (dev branch workflow and project rules); PR #50.
