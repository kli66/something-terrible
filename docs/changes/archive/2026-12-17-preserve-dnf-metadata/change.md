---
id: preserve-dnf-metadata
status: landed
persistence: ephemeral
depends_on:
files_owned:
  - docs/changes/preserve-dnf-metadata/change.md
  - recipes/module-recipes/zstd.yml
  - recipes/module-recipes/codecs.yml
  - recipes/module-recipes/terra.yml
  - recipes/module-recipes/bettbox.yml
  - recipes/module-recipes/grok-bot.yml
  - tests/check-zstd-sync.sh
  - tests/check-codecs-sync.sh
  - tests/check-dms-install.sh
  - tests/check-bettbox-install.sh
  - tests/check-grok-bot-install.sh
  - AGENTS.md
accepted_at: 2026-12-17
started_at: 2026-12-17
landed_at: 2026-12-17
archive_path: docs/changes/archive/2026-12-17-preserve-dnf-metadata
---
# Preserve repository metadata within a BlueBuild job

Status: Landed · 2026-12-17

**Upstream dependencies:** [Build 49953595368](https://github.com/kli66/something-terrible/actions/runs/49953595368) mounted the same `/var/cache/libdnf5` BuildKit cache in the DNF and script modules.
**Dependents:** None. The proposed Skillshare change also edits unrelated guidance in `AGENTS.md`.
**Files owned:** Listed above. Proton Pass remains the final DNF consumer.

## Why

Intermediate scripts clear metadata that later scripts download again. Preserve it without enabling a registry cache or changing update policy.

## What changes

**Δ MODIFIED** — Use `dnf5 clean packages` between transactions in separate modules. Keep `dnf5 clean all` at the end of Proton Pass.

**Δ REMOVED** — Intermediate metadata deletion only. Keep the codec refresh, signature checks and repository cleanup.

**Δ ADDED** — Cover the intermediate cleanup policy in the existing module checks.

## Tasks

1. Update zstd, codecs, Terra, Bettbox and Grok Bot without changing module order.
2. Adjust the installation checks and guidance. Preserve final cleanup and the default BlueBuild workflow.

## Verify

Tasks 1 and 2 completed on 2026-12-17. The zstd, codecs, DMS/Terra, Bettbox, Grok Bot and Proton Pass checks passed. `bluebuild validate ./recipes/recipe.yml` passed. The codec check still requires `--refresh` and the Proton Pass check requires final `dnf5 clean all`. Compare repository loading times on the next published build before claiming a speedup.
