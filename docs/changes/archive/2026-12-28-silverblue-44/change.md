---
id: silverblue-44
status: landed
persistence: ephemeral
depends_on:
  - pin-base-image
  - kwallet-integration
files_owned:
  - docs/changes/silverblue-44/change.md
  - AGENTS.md
  - recipes/recipe.yml
  - recipes/module-recipes/dnf.yml
  - recipes/module-recipes/systemd.yml
  - files/system/usr/lib/systemd/user/dms.service.d/override.conf
  - tests/check-image-pin.sh
  - tests/check-dms-install.sh
  - tests/check-gnome-keyring-install.sh
accepted_at: 2026-12-28
started_at: 2026-12-28
landed_at: 2026-12-28
archive_path: docs/changes/archive/2026-12-28-silverblue-44
---
# Use Silverblue 44 for the GNOME fallback

**Upstream dependencies:** The base pin and KWallet change landed. Quay supplies Silverblue 44.20261220.0 and Fedora supplies gnome-keyring-pam. Publication and hardware checks require a separate deployment.
**Dependents:** None. Reconcile the proposed Skillshare change against the recipe, systemd module and AGENTS.md before starting it.

## Why

Use GNOME instead of Plasma for recovery. Keep niri, Dux Greeter and DMS as the daily environment. Use one credential provider in both sessions.

## What changes

**Δ ADDED** — GNOME Keyring PAM support and a check for the image's credential policy.

**Δ MODIFIED** — Pin Silverblue, disable GDM instead of Plasma Login Manager, and check that DMS skips GNOME.

**Δ REMOVED** — Explicit KDE portal and wallet dependencies, `recipes/module-recipes/kwallet.yml`, `files/system/usr/lib/systemd/user/plasma-kwallet-pam.service.d/niri.conf` and `tests/check-kwallet-install.sh`. Personal settings and credentials remain outside the image.

## Tasks

1. Done: switched the base and pin check without changing the Fedora release or niri pin.
2. Done: kept greetd, restricted DMS to niri and covered GNOME login policy.
3. Done: restored Fedora Secret Service activation and tested the GNOME Keyring package selection.
4. Done: updated the operating contract with pre-rebase steps for Zen, credentials, portals and Qt.

## Verify

- `skopeo inspect` confirmed the recorded Silverblue digest and amd64 architecture. `dnf5 repoquery --cacheonly` found `gnome-keyring-pam` in Fedora 44.
- The image pin, niri pin, DMS, GNOME Keyring and Dux Files checks passed. DMS accepted niri and rejected GNOME, KDE and an unset desktop identity.
- Deployment only: confirm publication, boot docked, test both sessions, wallet unlock, Zen tabs and logins, Proton Pass, Remmina, input and screen sharing. Do not deploy from this branch as part of the change.
