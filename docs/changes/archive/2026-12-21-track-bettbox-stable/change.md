---
id: track-bettbox-stable
status: landed
persistence: ephemeral
depends_on:
files_owned:
  - docs/changes/track-bettbox-stable/change.md
  - recipes/module-recipes/bettbox.yml
  - tests/check-bettbox-install.sh
  - AGENTS.md
accepted_at: 2026-12-21
started_at: 2026-12-21
landed_at: 2026-12-21
archive_path: docs/changes/archive/2026-12-21-track-bettbox-stable
---
# Follow Bettbox stable releases at image build time

Status: Landed · 2026-12-21

**Upstream dependencies:** GitHub's [latest stable release](https://github.com/appshubcc/Bettbox/releases/latest) redirects to a versioned tag. BlueBuild supports `no-cache` on script modules. CI owns image builds.
**Dependents:** None. Skillshare also owns unrelated guidance in `AGENTS.md`.
**Files owned:** Listed above. No workflow, Grok Bot or host changes.

## Why

The December 17 pin still installs 1.20.4. Upstream now publishes 1.20.5. Track stable Bettbox releases on each build, not just when the recipe changes.

## What changes

**Δ MODIFIED** — Resolve the GitHub latest release redirect without the rate-limited anonymous API. Require a stable numeric tag from the expected repository. Build the exact plain Linux amd64 RPM URL. Check package identity, version and architecture before installation.

**Δ ADDED** — Disable layer caching for Bettbox and exercise release selection offline.

**Δ REMOVED** — Retire the Bettbox pin and prerelease fallback. Keep the vendor's capability handling and intermediate DNF cleanup.

## Tasks

1. Change the Bettbox module to resolve and log the version, fail on invalid releases or missing assets, and clean temporary files.
2. Replace pin assertions with release-selection checks. Preserve the existing installation and ordering safeguards. Update the package guidance.

## Verify

Both tasks completed on 2026-12-21. The Bettbox offline checks, BlueBuild validation and offline documentation check passed. GitHub redirected to v1.20.5. The downloaded RPM reported `Bettbox 1.20.5+2026121801 x86_64` and matched the SHA-256 digest published by GitHub. No local installation or image build ran.
