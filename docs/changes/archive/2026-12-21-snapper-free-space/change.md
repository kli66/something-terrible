---
id: snapper-free-space
status: landed
persistence: ephemeral
depends_on:
files_owned:
  - files/system/etc/snapper/configs/home
  - files/system/etc/systemd/system/snapper-home-init.service
  - files/system/usr/libexec/snapper-home-init.sh
  - tests/check-snapper-install.sh
accepted_at: 2026-12-21
started_at: 2026-12-21
landed_at: 2026-12-21
archive_path: docs/changes/archive/2026-12-21-snapper-free-space
---
# Retain home snapshots by free space without quota scans

## Why

Snapper's maximum-used-space check requests full Btrfs quota rescans. Home cleanup now blocks applications for seconds at a time.

## What changes

- Δ MODIFIED: keep 2–7 daily and 1–4 weekly snapshots with a 20% free-space target. Disable the maximum-used-space check with `SPACE_LIMIT="1.0"` and leave `QGROUP` empty.
- Δ REMOVED: quota setup on boot. Keep store creation and timer ordering. Never disable filesystem quotas automatically on other hosts.

## Tasks

1. Done: disabled the snapshot usage threshold and removed quota setup from initialization.
2. Done: covered fresh, repeat and existing stores and the free-space policy in the Snapper check.

## Verify

`bash tests/check-snapper-install.sh` and the offline documentation gate passed. On the existing host, only Snapper grouped subvolumes and no group had limits. After quota removal, scheduled cleanup pruned an expired snapshot in 4.89 seconds. Snapper 0.13 reports `quota not working (qgroup not set)` before the independent free-space check. Low-space pruning was not forced.
