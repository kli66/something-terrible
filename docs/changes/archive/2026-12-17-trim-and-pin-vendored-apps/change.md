---
id: trim-and-pin-vendored-apps
status: landed
persistence: ephemeral
depends_on:
files_owned:
  - docs/changes/trim-and-pin-vendored-apps/change.md
  - recipes/recipe.yml
  - recipes/module-recipes/systemd.yml
  - recipes/module-recipes/bettbox.yml
  - recipes/module-recipes/grok-bot.yml
  - tests/check-bettbox-install.sh
  - tests/check-grok-bot-install.sh
  - tests/check-proton-pass-install.sh
  - .doc-contract.toml
  - AGENTS.md
  - docs/layer-optimization.md
accepted_at: 2026-12-17
started_at: 2026-12-17
landed_at: 2026-12-17
archive_path: docs/changes/archive/2026-12-17-trim-and-pin-vendored-apps
---
# Remove four vendored apps and pin Bettbox and Grok Bot

Status: Landed · 2026-12-17

**Upstream dependencies:** The signed Grok Bot channel is already available in `grok-bot.yml`.
Release selection requires GitHub and the vendor's stable channel and signed repository.
**Dependents:** None. `add-skillshare-manager` also owns `recipes/recipe.yml`, `recipes/module-recipes/systemd.yml` and `AGENTS.md`. Reconcile whichever lands second. Its AgentsView example will be historical. No Skillshare installation or migration is required.
**Files owned:** The front matter lists surviving paths. Deleted paths were `recipes/module-recipes/{cc-switch,chipmunk,agentsview,bitwarden}.yml`, `tests/check-{cc-switch,chipmunk,agentsview,bitwarden}-install.sh`, `files/system/usr/lib/systemd/user/agentsview.service` and `HANDOFF-agentsview-runtime-acceptance.md`. User files and the historical Quadlet are out of scope.

## Why

The image no longer needs four applications or the AgentsView service. Bettbox has an older release pin. Grok Bot currently selects a new version whenever its layer runs. Both applications should change only after an explicit version bump.

## What changes

**Δ REMOVED** — CC Switch, Chipmunk, AgentsView and Bitwarden modules, recipe entries and installation checks. Remove the AgentsView user unit, its enablement, the obsolete runtime handoff and its resolver registration.

**Δ MODIFIED** — Update Bettbox's versioned RPM URL and date. Replace Grok Bot's floating query with an exact signed x86_64 RPM installation. Preserve the key hash, metadata and package signature checks, installed version and architecture checks, and repository cleanup.

**Δ ADDED** — Require the build to fail if the selected Grok Bot package disappears. A newer release must not change or invalidate an available pin.

**Release evidence (2026-12-17):** [Bettbox v1.20.4](https://github.com/appshubcc/Bettbox/releases/tag/v1.20.4) is GitHub's latest non-prerelease. The amd64 RPM returned HTTP 200. The [Grok Bot stable channel](https://api2.cursor.sh/updates/download/stable/linux-x64/grok-bot-cc18e4e726507b90) and [signed repository](https://downloads.cursor.com/yumrepo/grok-bot/repodata/repomd.xml) agree on `1.11.3-1.x86_64`. The metadata and RPM signatures verified against the pinned key.

## Tasks

1. Remove the four apps and their checks. Keep Proton Pass and all per-user state intact.
2. Select GitHub's latest published non-prerelease Bettbox RPM for Linux amd64. If upstream has no stable releases, use its latest published release. Verify the download and update the Bettbox check.
3. Match the vendor's stable Grok Bot release to a signed RPM. Use one version-release constant for installation and verification. Update the check to reject floating installs and unsigned downloads.
4. Update the package guidance and stale Proton Pass test comment. Append the policy change to the frozen layer analysis and refresh its stamp.

## Verify

Tasks 1–4 completed on 2026-12-17. All 13 remaining `tests/check-*.sh` scripts passed.
`bluebuild validate ./recipes/recipe.yml` passed. The generated Containerfile contained both
stable pins and none of the four removed apps. The AgentsView unit was absent from the image tree.
The Grok Bot check requires an exact version-release and architecture, not a latest query.
The release evidence above covers upstream availability. CI builds the image after push.
