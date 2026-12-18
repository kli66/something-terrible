---
id: snapper-space-cleanup
status: landed
persistence: ephemeral
depends_on:
files_owned:
  - docs/changes/snapper-space-cleanup/change.md
  - files/system/etc/snapper/configs/home
  - files/system/etc/systemd/system/snapper-home-init.service
  - files/system/usr/libexec/snapper-home-init.sh
  - tests/check-snapper-install.sh
accepted_at: 2026-12-18
started_at: 2026-12-18
landed_at: 2026-12-18
archive_path: docs/changes/archive/2026-12-18-snapper-space-cleanup
---
# Space-aware home snapshot retention

## Why

Fixed counts leave no room to prune older snapshots under disk pressure. The existing home service skips hosts that already have a snapshot store but lack a quota group.

## What changes

- Δ MODIFIED: retain 2–7 daily and 1–4 weekly snapshots, targeting 15% snapshot usage and 20% free space.
- Δ REMOVED: the unit's path condition. Guard store creation independently.
- Δ ADDED: delegate quota setup to Snapper only for an empty group. Never assign a fixed ID or repair a configured group.

## Tasks

1. Done: shipped the policy through the existing home configuration.
2. Done: guarded store creation and quota setup independently before the timers.
3. Done: covered fresh, existing and configured hosts in the image checks.

## Verify

`bash tests/check-snapper-install.sh` passed. Isolated fresh and repeat boots, an existing store without a quota group, and a configured store exercised the script without changing live quota state. The check does not exercise a real filesystem rescan.
