---
id: kwallet-integration
status: landed
persistence: ephemeral
depends_on:
files_owned:
  - docs/changes/kwallet-integration/change.md
  - recipes/module-recipes/dnf.yml
  - recipes/module-recipes/kwallet.yml
  - recipes/recipe.yml
  - recipes/module-recipes/systemd.yml
  - files/system/usr/lib/systemd/user/plasma-kwallet-pam.service.d/niri.conf
  - tests/check-kwallet-install.sh
  - AGENTS.md
accepted_at: 2026-12-18
started_at: 2026-12-18
landed_at: 2026-12-18
archive_path: docs/changes/archive/2026-12-18-kwallet-integration
---
# Unlock KWallet at niri login and use it for Secret Service

Status: Landed · 2026-12-18

**Upstream dependencies:** Fedora 44 supplies `kf6-kwallet`, `pam-kwallet`, `socat` and `gnome-keyring`. The greetd PAM stack already runs `pam_kwallet5.so`. The image build and cold login checks require CI and deployment.
**Dependents:** None. Reconcile additive recipe, service and guidance edits with the proposed Skillshare change if it lands first.
**Files owned:** Listed above. User wallets, migration tools and portal preferences stay outside the image.

## Why

The packaged PAM helper waits for the graphical session environment. Its desktop entry skips systemd autostart. Without the handoff, niri applications can activate GNOME Keyring instead of the login wallet.

## What changes

**Δ ADDED** — Install a drop-in for Fedora's existing PAM handoff unit. Select KWallet for D-Bus activation after package installation. Add a recipe check.

**Δ MODIFIED** — Request the wallet packages explicitly. Enable the handoff for niri without replacing Plasma's startup path. Document the migration prerequisite and provider selection.

**Δ REMOVED** — Nothing. The installed niri RPM only recommends GNOME Keyring and `rpm -e --test gnome-keyring` passed. Keep it for recovery. Its portal descriptor uses the shared `org.freedesktop.secrets` name, so keeping the package does not keep GNOME's keys active.

## Tasks

1. Request the four Fedora packages. After the last package transaction and before systemd, set the existing Secret Service activation file to run `/usr/bin/ksecretd`. Fail on missing providers or an unexpected activation layout. Do not ship competing service files.
2. Use the packaged `plasma-kwallet-pam.service` as a oneshot after niri and before portal and desktop autostart. Add niri-specific installation wiring, not a second PAM invocation. Keep the greeter and Plasma paths intact.
3. Add focused checks for package selection, activation, ordering and enablement. Explain the per-user migration prerequisite in `AGENTS.md`. Never select a portal backend or copy user data into the image.

## Verify

Tasks 1–3 completed on 2026-12-18. The KWallet, DMS, Dux Files and Grok Bot shell checks passed, as did `bluebuild validate ./recipes/recipe.yml` and the offline doc check with untracked discovery. Isolated copies of Fedora's activation file and user units passed the rewrite and global enable checks. `systemd-analyze --user verify` reported only a pre-existing DrKonqi timer cycle, also present with stock Plasma units.

`rpm -e --test gnome-keyring` passed. DNF's removal preview also selected unused `gcr3` and `gcr3-base`. No packages were removed. The current host's PAM-launched KWallet owns Secret Service and is unlocked with per-user overrides. After CI builds and deploys the image, check niri password login without overrides, greeter isolation, Plasma login, wallet ownership and unlock, and Remmina access with a migrated portal key.
