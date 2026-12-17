---
id: remove-proton-pass-and-emacs
status: landed
persistence: ephemeral
depends_on:
files_owned:
  - docs/changes/remove-proton-pass-and-emacs/change.md
  - recipes/recipe.yml
  - recipes/module-recipes/dnf.yml
  - recipes/module-recipes/grok-bot.yml
  - tests/check-grok-bot-install.sh
  - AGENTS.md
  - docs/layer-optimization.md
accepted_at: 2026-12-17
started_at: 2026-12-17
landed_at: 2026-12-17
archive_path: docs/changes/archive/2026-12-17-remove-proton-pass-and-emacs
---
# Remove Proton Pass and Emacs from the image

Status: Landed · 2026-12-17

**Upstream dependencies:** The landed metadata policy leaves the final DNF cleanup to the last package installer. Grok Bot already precedes Proton Pass.
**Dependents:** None. The proposed Skillshare change also uses the recipe and `AGENTS.md`; reconcile its additions separately.
**Files owned:** Surviving files are listed above. Deleted `recipes/module-recipes/proton-pass.yml` and `tests/check-proton-pass-install.sh`. User applications and profiles are not image state.

## Why

The OS build should not depend on live Proton manifests. The desktop app remains desirable as a separate installation. The workstation no longer uses Emacs.

## What changes

**Δ REMOVED** — Both Proton Pass installations, the vendor module and its installation check, and the explicit Emacs and emacsclient selections.

**Δ MODIFIED** — Grok Bot now performs the final DNF cleanup. Keep other package choices and signing order.

**Δ ADDED** — None. No replacement application is installed by the image.

## Tasks

1. Remove the Proton module and check. Drop `emacs-pgtk` and `emacsclient` without excluding shared `emacs-filesystem` dependencies.
2. Move full cleanup to Grok Bot. Update the check and the current package guidance.

## Verify

Both tasks completed on 2026-12-17. All 12 remaining shell checks and `bluebuild validate ./recipes/recipe.yml` passed. The generated Containerfile omitted Proton Pass and Emacs, retained Grok Bot, Zed and Neovim, and contained four package-only cleanups followed by one full cleanup. These checks cover recipe intent, not a booted image.
