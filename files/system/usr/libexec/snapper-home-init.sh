#!/usr/bin/bash
# Initialization of the snapper snapshot store for /var/home.
#
# The .snapshots subvolume cannot be baked into the image: /var/home is the
# user's data partition, absent at image-build time.
set -oue pipefail

target="/var/home/.snapshots"
config="/etc/snapper/configs/home"

if [ ! -e "${target}" ]; then
  # Must be a btrfs *subvolume*, not a plain dir: snapshots do not cross
  # subvolume boundaries.
  /usr/sbin/btrfs subvolume create "${target}"
  chown root:root "${target}"
  chmod 0750 "${target}"

  # Best-effort SELinux label so the snapper timers can write here.
  if command -v chcon >/dev/null 2>&1; then
    chcon -t snapperd_data_t "${target}" 2>/dev/null \
      || chcon --reference=/var/home "${target}" 2>/dev/null \
      || true
  fi
fi

# Only let snapper assign a quota group when the config leaves it empty.
if [ -r "${config}" ] && grep -Eq '^[[:space:]]*QGROUP=""[[:space:]]*$' "${config}"; then
  snapper -c home setup-quota
fi
