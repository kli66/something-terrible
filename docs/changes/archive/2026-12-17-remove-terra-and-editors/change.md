---
id: remove-terra-and-editors
status: landed
persistence: ephemeral
depends_on:
files_owned:
  - docs/changes/remove-terra-and-editors/change.md
  - recipes/recipe.yml
  - recipes/module-recipes/dnf.yml
  - recipes/module-recipes/grok-bot.yml
  - tests/check-dms-install.sh
  - AGENTS.md
accepted_at: 2026-12-17
started_at: 2026-12-17
landed_at: 2026-12-17
archive_path: docs/changes/archive/2026-12-17-remove-terra-and-editors
---
# Drop Terra, Zed and Neovim

Status: Landed · 2026-12-17

**Upstream dependencies:** Installed DMS 2.1.2 neither requires nor references `nwg-look`. Its GTK script uses `adw-gtk3-theme` from Fedora. No prerequisite change.
**Dependents:** None. The Skillshare proposal also touches the recipe and guidance, but does not require Terra or the editors.
**Files owned:** The surviving paths are listed above. Deleted `recipes/module-recipes/terra.yml`. No user settings or installed applications are in scope.

## Why

The image no longer needs Zed or Neovim. The only other Terra package is an optional GTK settings application, not a DMS dependency.

## What changes

**Δ REMOVED** — The Terra bootstrap and package module, its recipe entry, obsolete assertions and the Neovim install request.

**Δ MODIFIED** — Keep the DMS test focused on its own packages, GTK theme and service. Remove obsolete Terra references from current guidance.

**Δ ADDED** — None.

## Tasks

1. Remove Terra, `nwg-look`, Zed and Neovim without changing DMS, the Fedora GTK theme or final cleanup.
2. Update the DMS check and guidance.

## Verify

Both tasks completed on 2026-12-17. All 12 shell checks and `bluebuild validate ./recipes/recipe.yml` passed. The generated Containerfile omitted Terra, nwg-look, Zed and Neovim. It retained DMS, quickshell-git, adw-gtk3-theme and three package-only cleanups before the final full cleanup.
