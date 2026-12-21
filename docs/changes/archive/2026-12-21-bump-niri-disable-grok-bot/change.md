---
id: bump-niri-disable-grok-bot
status: landed
persistence: ephemeral
depends_on:
files_owned:
  - docs/changes/bump-niri-disable-grok-bot/change.md
  - recipes/module-recipes/dnf.yml
  - recipes/recipe.yml
  - recipes/module-recipes/bettbox.yml
  - tests/check-bettbox-install.sh
  - tests/check-grok-bot-install.sh
  - tests/check-kwallet-install.sh
  - AGENTS.md
accepted_at: 2026-12-21
started_at: 2026-12-21
landed_at: 2026-12-21
archive_path: docs/changes/archive/2026-12-21-bump-niri-disable-grok-bot
---
# Bump niri and remove Grok Bot from the image

Status: Landed · 2026-12-21

**Upstream dependencies:** [COPR build 11567383](https://copr.fedorainfracloud.org/coprs/yalter/niri-git/build/11567383/) succeeded for Fedora 44 x86_64. The current base stays pinned.
**Dependents:** None. Skillshare also touches module ordering and guidance.
**Files owned:** Listed above. Preserve `grok-bot.yml` unchanged and retain the stable Bettbox selection that landed before this change.

## Why

Update the compositor nightly without changing Fedora. Stop installing Grok Bot but retain its signed installation recipe for reuse.

## What changes

**Δ MODIFIED** — Pin `niri-0.0.git.3161.a5920c9c-1.fc44`. Bettbox becomes the last DNF consumer and performs full cleanup. Update KWallet ordering and the package checks.

**Δ REMOVED** — Only the Grok Bot include, not the vendor module or its signing checks.

## Tasks

1. Update the niri pin and provenance. Check the Fedora 44 x86_64 package and dependencies.
2. Disconnect Grok Bot. Move final cleanup and guard the active module order. Update image guidance.

## Verify

Both tasks completed on 2026-12-21. The niri, image pin, Grok Bot, Bettbox and KWallet checks passed. BlueBuild validation and the offline documentation gate passed. The expanded recipe includes the new niri pin, stable Bettbox resolution and one full DNF cleanup, with no Grok Bot installation. The Fedora 44 DNF preview selected only the niri upgrade. The base stays at `44.20261212.0`. No local installation or image build ran.
