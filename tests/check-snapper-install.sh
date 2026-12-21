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

# config targets /var/home with the revised space-aware policy
grep -Fxq 'SNAPPER_CONFIGS="home"' "${registry}" || fail "home config not registered"
grep -Fxq 'SUBVOLUME="/var/home"' "${conf}" || fail "wrong subvolume"
grep -Fxq 'FSTYPE="btrfs"' "${conf}" || fail "wrong filesystem type"
grep -Fxq 'QGROUP=""' "${conf}" || fail "QGROUP must be left empty"
grep -Fxq 'SPACE_LIMIT="1.0"' "${conf}" || fail "SPACE_LIMIT must disable MaxUsedLimit"
grep -Fxq 'FREE_LIMIT="0.20"' "${conf}" || fail "FREE_LIMIT policy changed"
grep -Fxq 'TIMELINE_CLEANUP="yes"' "${conf}" || fail "timeline cleanup must be enabled"
grep -Fxq 'TIMELINE_LIMIT_HOURLY="0"' "${conf}" || fail "hourly retention policy changed"
grep -Fxq 'TIMELINE_LIMIT_DAILY="2-7"' "${conf}" || fail "daily retention policy changed"
grep -Fxq 'TIMELINE_LIMIT_WEEKLY="1-4"' "${conf}" || fail "weekly retention policy changed"

# The isolated copy redirects these literal paths, so keep them stable.
grep -Fq 'target="/var/home/.snapshots"' "${init_script}" || fail "store path changed"
grep -Fq '/usr/sbin/btrfs' "${init_script}" || fail "btrfs path changed"

# Neither the init script nor the unit may manage quotas or rewrite the config.
init_body="$(sed 's/#.*//' "${init_script}")"
if grep -Eq '(setup-quota|qgroup|btrfs[[:space:]]+quota|snapper[[:space:]]+-c|config=)' <<< "${init_body}"; then
  fail "init script must not manage quotas or the snapper config"
fi
unit_body="$(sed 's/#.*//' "${init_unit}")"
if grep -Eq '(setup-quota|qgroup|btrfs[[:space:]]+quota|snapper[[:space:]]+-c)' <<< "${unit_body}"; then
  fail "init unit must not manage quotas"
fi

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
  mkdir -p "${dir}"
  sed -e "s|/var/home|${dir}/home|g" \
      -e "s|/usr/sbin/btrfs|${stub}/btrfs|g" \
      "${init_script}" > "${dir}/init.sh"
  printf '%s\n' "${dir}"
}

invoke() {
  local dir="$1"
  : > "${dir}/log"
  CMD_LOG="${dir}/log" PATH="${stub}:${PATH}" bash "${dir}/init.sh"
}

# Fresh boot creates the store without touching quota or config, then a repeat is a no-op.
fresh="$(new_case fresh)"
invoke "${fresh}"
grep -Fqx "btrfs subvolume create ${fresh}/home/.snapshots" "${fresh}/log" ||
  fail "fresh boot did not create the .snapshots subvolume"
test -d "${fresh}/home/.snapshots" || fail "fresh boot did not create the store"
if grep -Fq 'snapper ' "${fresh}/log"; then
  fail "fresh boot must not invoke snapper or setup quota"
fi
invoke "${fresh}"
test ! -s "${fresh}/log" || fail "repeat boot should not re-run btrfs or anything else"

# Existing store is left alone: no recreation and no quota management.
existing="$(new_case existing)"
mkdir -p "${existing}/home/.snapshots"
invoke "${existing}"
test ! -s "${existing}/log" || fail "existing store should not run btrfs or quota setup"

echo "check-snapper-install: OK"
