#!/usr/bin/env bash
set -euo pipefail

dnf="recipes/module-recipes/dnf.yml"
systemd="recipes/module-recipes/systemd.yml"
conf="files/system/etc/snapper/configs/home"
registry="files/system/etc/sysconfig/snapper"
init_unit="files/system/etc/systemd/system/snapper-home-init.service"
init_script="files/system/usr/libexec/snapper-home-init.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }

# snapper + GUI come from the fedora repo -> dnf.yml install list
grep -Eq '^\s*- snapper\s*$' "${dnf}" || fail "dnf.yml missing snapper"
grep -Eq '^\s*- btrfs-assistant\s*$' "${dnf}" || fail "dnf.yml missing btrfs-assistant"

# timers + init are enabled, and the unit only orders against the store/timers
grep -Fq "snapper-timeline.timer" "${systemd}" || fail "timeline timer not enabled"
grep -Fq "snapper-cleanup.timer" "${systemd}" || fail "cleanup timer not enabled"
grep -Fq "snapper-home-init.service" "${systemd}" || fail "init unit not enabled"
if grep -Fq 'ConditionPathExists=' "${init_unit}"; then
  fail "init unit must not skip on an existing .snapshots path"
fi
grep -Fq 'After=local-fs.target' "${init_unit}" || fail "init unit ordering changed"
grep -Fq 'Before=snapper-timeline.timer snapper-cleanup.timer' "${init_unit}" ||
  fail "init unit must run before the snapshot timers"
grep -Fq '/usr/libexec/snapper-home-init.sh' "${init_unit}" || fail "init unit not wired to script"

# config targets /var/home with the space-aware policy; quota is assigned by Snapper
grep -Fxq 'SNAPPER_CONFIGS="home"' "${registry}" || fail "home config not registered"
grep -Fxq 'SUBVOLUME="/var/home"' "${conf}" || fail "wrong subvolume"
grep -Fxq 'FSTYPE="btrfs"' "${conf}" || fail "wrong filesystem type"
grep -Fxq 'QGROUP=""' "${conf}" || fail "QGROUP must be left empty for Snapper to assign"
grep -Fxq 'SPACE_LIMIT="0.15"' "${conf}" || fail "SPACE_LIMIT policy changed"
grep -Fxq 'FREE_LIMIT="0.20"' "${conf}" || fail "FREE_LIMIT policy changed"
grep -Fxq 'TIMELINE_CLEANUP="yes"' "${conf}" || fail "timeline cleanup must be enabled"
grep -Fxq 'TIMELINE_LIMIT_DAILY="2-7"' "${conf}" || fail "daily retention policy changed"
grep -Fxq 'TIMELINE_LIMIT_WEEKLY="1-4"' "${conf}" || fail "weekly retention policy changed"

# The isolated copy redirects these literal paths/commands, so keep them stable.
grep -Fq 'target="/var/home/.snapshots"' "${init_script}" || fail "store path changed"
grep -Fq 'config="/etc/snapper/configs/home"' "${init_script}" || fail "config path changed"
grep -Fq '/usr/sbin/btrfs' "${init_script}" || fail "btrfs path changed"
grep -Fq 'snapper -c home setup-quota' "${init_script}" || fail "quota setup command changed"

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
stub="${work}/bin"
mkdir -p "${stub}"

# Intercept every mutating command; no live snapshots, quota, or ownership touched.
cat > "${stub}/btrfs" <<'EOF'
#!/usr/bin/env bash
printf 'btrfs %s\n' "$*" >> "$CMD_LOG"
if [ "$1" = subvolume ] && [ "$2" = create ]; then
  mkdir -p "$3"
fi
EOF
cat > "${stub}/snapper" <<'EOF'
#!/usr/bin/env bash
printf 'snapper %s\n' "$*" >> "$CMD_LOG"
if [ "$1" = -c ] && [ "$3" = setup-quota ]; then
  sed -i -E 's/^QGROUP="".*/QGROUP="0\/257"/' "$STUB_CONFIG"
fi
EOF
for cmd in chown chmod chcon; do
  cat > "${stub}/${cmd}" <<'EOF'
#!/usr/bin/env bash
printf '%s %s\n' "${0##*/}" "$*" >> "$CMD_LOG"
EOF
done
chmod +x "${stub}/btrfs" "${stub}/snapper" "${stub}/chown" "${stub}/chmod" "${stub}/chcon"

new_case() {
  local dir="${work}/$1"
  mkdir -p "${dir}/etc/snapper/configs"
  cp "${conf}" "${dir}/etc/snapper/configs/home"
  sed -e "s|/var/home|${dir}/home|g" \
      -e "s|/etc/snapper/configs/home|${dir}/etc/snapper/configs/home|g" \
      -e "s|/usr/sbin/btrfs|${stub}/btrfs|g" \
      "${init_script}" > "${dir}/init.sh"
  printf '%s\n' "${dir}"
}

invoke() {
  local dir="$1"
  : > "${dir}/log"
  CMD_LOG="${dir}/log" STUB_CONFIG="${dir}/etc/snapper/configs/home" \
    PATH="${stub}:${PATH}" bash "${dir}/init.sh"
}

# Fresh boot creates the store and delegates quota setup, then a repeat is a no-op.
fresh="$(new_case fresh)"
invoke "${fresh}"
grep -Fqx "btrfs subvolume create ${fresh}/home/.snapshots" "${fresh}/log" ||
  fail "fresh boot did not create the .snapshots subvolume"
grep -Fqx 'snapper -c home setup-quota' "${fresh}/log" ||
  fail "fresh boot did not delegate quota setup to Snapper"
test -d "${fresh}/home/.snapshots" || fail "fresh boot did not create the store"
invoke "${fresh}"
test ! -s "${fresh}/log" || fail "repeat boot should not re-run btrfs or setup-quota"

# Existing store with an empty QGROUP must still get quota setup, without recreating it.
existing="$(new_case existing)"
mkdir -p "${existing}/home/.snapshots"
invoke "${existing}"
test "$(cat "${existing}/log")" = 'snapper -c home setup-quota' ||
  fail "existing store with empty QGROUP should only delegate quota setup"

# Existing store with a configured QGROUP is left alone.
configured="$(new_case configured)"
mkdir -p "${configured}/home/.snapshots"
sed -i 's/^QGROUP=""$/QGROUP="0\/257"/' "${configured}/etc/snapper/configs/home"
invoke "${configured}"
test ! -s "${configured}/log" || fail "configured host should not run btrfs or setup-quota"

echo "check-snapper-install: OK"
