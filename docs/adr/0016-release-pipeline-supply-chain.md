# 0016. Signed and notarized releases in CI, with third-party code pinned and fetched before secrets

- Status: Accepted
- Date: 2026-10-25

## Context

The release job holds the Developer ID certificate, the notarization credentials and the Sparkle private key. Any third-party code running after they are loaded could read them.

## Decision

- `release.yml` builds, signs with Developer ID, notarizes and staples the app and DMG, signs the update with the Sparkle EdDSA key, publishes the DMG and `appcast.xml`, then updates the Homebrew cask.
- XcodeGen and Sparkle are pinned (Sparkle by commit in `project.yml`) and fetched in steps that run before any signing secret is loaded.
- Actions are pinned by SHA, `permissions` are minimal, and third-party-controlled values go through `env`, never interpolated in `run`.
- Dependabot bumps the GitHub Actions only; Sparkle is bumped by hand.
- `CFBundleVersion` is derived from `VERSION` (`1.2.3` → `10203`) because Sparkle orders updates by it.

## Alternatives considered

Not recorded.

## Consequences

- Losing the Sparkle private key means existing installs can no longer verify updates.
- A Sparkle bump is a manual change to the pinned revision and its tag.

## Sources

- `.claude/rules/project.md` § Security; `docs/release.md`; `project.yml`; `.github/workflows/release.yml`.
- Commit b6f2fec (pin Sparkle and XcodeGen, fetch them before signing secrets), commit 126da30 (Dependabot for Actions), PR #50.
