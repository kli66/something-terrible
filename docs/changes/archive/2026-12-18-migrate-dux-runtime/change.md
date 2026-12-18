---
id: migrate-dux-runtime
status: landed
persistence: ephemeral
depends_on:
files_owned:
  - docs/changes/migrate-dux-runtime/change.md
  - recipes/module-recipes/dnf.yml
  - recipes/module-recipes/systemd.yml
  - files/system/etc/greetd/config.toml
  - files/system/usr/lib/systemd/user/dms.service.d/override.conf
  - tests/check-dms-install.sh
  - tests/check-dux-files-install.sh
  - AGENTS.md
accepted_at: 2026-12-18
started_at: 2026-12-18
landed_at: 2026-12-18
archive_path: docs/changes/archive/2026-12-18-migrate-dux-runtime
---
# Migrate the desktop to the stable Dux runtime

Status: Landed · 2026-12-18

**Upstream dependencies:** [Dux Fedora packaging](https://duxlabs.dev/docs/dms/installation) supplies the runtime via the `duxlabs/dms` COPR dependency `duxlabs/dux-repo`. The greeter RPM still ships `/usr/bin/dms-greeter`.
**Dependents:** None. The Skillshare proposal also edits service definitions and guidance; reconcile its additions separately.
**Files owned:** Listed above. User GTK settings and Plasma packages are out of scope.

## Why

[Build 50199452426](https://github.com/kli66/something-terrible/actions/runs/50199452426) skipped DMS and Dux Files 2.2 because the legacy repository lacked the new Qt runtime.

## What changes

**Δ MODIFIED** — Select the active COPR and stable companion packages. Update the existing package checks and guidance.

**Δ ADDED** — Select stable `dux-qt-runtime` explicitly.

**Δ REMOVED** — Legacy package names and the standalone `quickshell-git` request. No version pins or version guards.

## Tasks

1. Migrate the DNF selection, preserving niri, GTK, greetd and session behavior.
2. Update current comments, documentation and existing assertions.

## Verify

Both tasks completed on 2026-12-18. All 12 `tests/check-*.sh` scripts and `bluebuild validate ./recipes/recipe.yml` passed. Fedora 44 `dnf5 --assumeno` previews selected DMS, dms-cli, Dux Files, greeter, search and calendar 2.2.0 with dux-qt-runtime 0.4.86. No transaction ran. The live greeter package file list includes `/usr/bin/dms-greeter`. Boot and login remain untested.
