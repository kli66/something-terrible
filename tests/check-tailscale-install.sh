#!/usr/bin/env bash
set -euo pipefail

dnf="recipes/module-recipes/dnf.yml"
systemd="recipes/module-recipes/systemd.yml"

fail() {
  echo "check-tailscale-install: $*" >&2
  exit 1
}

for file in "$dnf" "$systemd"; do
  [[ -f "$file" ]] || fail "missing $file"
done

# tailscale package must be in dnf.yml install.packages.
installed=$(awk '
  /^    install:/ { in_install = 1; next }
  in_install && /^    [^ ]/ { exit }
  in_install && /^      packages:/ { in_packages = 1; next }
  in_packages && /^      [^ ]/ { exit }
  in_packages && $1 == "-" { print $2 }
' "$dnf")
grep -Fxq -- "tailscale" <<<"$installed" || fail "tailscale missing from dnf.yml install.packages"

# Exact top-level YAML scope lookup (section: key: list item).
scope_contains() {
  awk -v item="$1" -v section="$2" -v key="$3" '
    /^[^[:space:]#]/ {
      top = $1
      sub(/:$/, "", top)
      sec = ""
      next
    }
    /^[[:space:]]+[^[:space:]#][^:]*:/ {
      if (top == section) {
        gsub(/^[[:space:]]+/, "", $0)
        sec = $1
        sub(/:$/, "", sec)
      }
      next
    }
    /^[[:space:]]*-[[:space:]]+/ {
      if (top == section && sec == key) {
        line = $0
        sub(/^[[:space:]]*-[[:space:]]+/, "", line)
        sub(/[[:space:]]*(#.*)?$/, "", line)
        if (line == item) found = 1
      }
    }
    END { exit !found }
  ' "$4"
}

# tailscaled.service must be enabled under system.enabled.
scope_contains tailscaled.service system enabled "$systemd" \
  || fail "tailscaled.service must be under systemd 'system: enabled:'"

# tailscale-systray.service must not be globally enabled (system or user).
for section in system user; do
  if scope_contains tailscale-systray.service "$section" enabled "$systemd"; then
    fail "tailscale-systray.service must not be enabled under '${section}: enabled:'"
  fi
done

echo "check-tailscale-install: OK"
