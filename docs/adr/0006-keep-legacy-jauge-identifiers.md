# 0006. Keep the internal Jauge identifiers after the rename to ChargeKeeper

- Status: Accepted
- Date: 2026-10-25

## Context

The product was renamed from Jauge to ChargeKeeper after 1.0.7. Installed copies identify their service, settings, socket and update key by the old names.

## Decision

- User-facing names move (app, DMG, CLI `chargekeeperctl`, site, Homebrew cask `chargekeeper`).
- Internal identifiers keep `jauge`: bundle ids `com.vlor999.jauge(.service)`, daemon label and plist, `/var/run/jauge.sock`, `/Library/Application Support/Jauge`, `/var/log/jauge.log`, the PowerUI client name, the Sparkle key and its keychain account. In code they derive from `legacyInstallName`.
- The service binary is signed with the identifier `com.vlor999.jauge.service`, because launchd identifies the daemon by it.
- Migration of the launchd registration is manual: restart the Mac once after the update from Jauge. No re-registration code (supersedes [0005](0005-re-register-service-on-bundle-change.md)).
- Old installs keep polling the `Vlor999/jauge` feed URL, which GitHub redirects after the repository rename.

## Alternatives considered

- Renaming every identifier: rejected, it breaks existing installs (settings, service, update signature).
- Automatic re-registration: tried and dropped ([0005](0005-re-register-service-on-bundle-change.md)).

## Consequences

- An updated install keeps the file name `Jauge.app` (Sparkle installs over the existing path); new installs get `ChargeKeeper.app`.
- No new repository may be created under the name `jauge`, or the feed redirect stops.
- These names stay fixed for as long as old installs must update.

## Sources

- PR #7; `docs/release.md` § Former name (Jauge); PR #57 (`legacyInstallName`).
