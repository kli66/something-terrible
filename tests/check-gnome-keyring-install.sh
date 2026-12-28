#!/usr/bin/env bash
set -euo pipefail

dnf="recipes/module-recipes/dnf.yml"
systemd="recipes/module-recipes/systemd.yml"
recipe="recipes/recipe.yml"

fail() {
  echo "check-gnome-keyring-install: $*" >&2
  exit 1
}

for file in "$dnf" "$systemd" "$recipe"; do
  [[ -f "$file" ]] || fail "missing $file"
done

installed=$(awk '
  /^    install:/ { in_install = 1; next }
  in_install && /^    [^ ]/ { exit }
  in_install && /^      packages:/ { in_packages = 1; next }
  in_packages && /^      [^ ]/ { exit }
  in_packages && $1 == "-" { print $2 }
' "$dnf")

excluded=$(awk '
  /^    install:/ { in_install = 1; next }
  in_install && /^    [^ ]/ { exit }
  in_install && /^      exclude:/ { in_exclude = 1; next }
  in_exclude && /^      [^ ]/ { exit }
  in_exclude && $1 == "-" { print $2 }
' "$dnf")

for pkg in gnome-keyring gnome-keyring-pam; do
  grep -Fxq -- "$pkg" <<<"$installed" || fail "missing package $pkg"
  if grep -Fxq -- "$pkg" <<<"$excluded"; then
    fail "GNOME Keyring package is excluded: $pkg"
  fi
done

for pkg in kf6-kwallet pam-kwallet socat xdg-desktop-portal-kde; do
  if grep -Eq -- "^$pkg$" <<<"$installed"$'\n'"$excluded"; then
    fail "obsolete package still listed: $pkg"
  fi
done

for obsolete in \
  recipes/module-recipes/kwallet.yml \
  files/system/usr/lib/systemd/user/plasma-kwallet-pam.service.d/niri.conf \
  tests/check-kwallet-install.sh
do
  [[ ! -e "$obsolete" ]] || fail "obsolete file present: $obsolete"
done

if grep -Eq '^[[:space:]]*-[[:space:]]*from-file:[[:space:]]*module-recipes/kwallet\.yml[[:space:]]*$' "$recipe"; then
  fail "recipe still includes module-recipes/kwallet.yml"
fi

if awk '
  /^[[:space:]]*enabled:/ { in_enabled = 1; next }
  in_enabled && /^[[:space:]]*[A-Za-z0-9_.-]+:/ { in_enabled = 0 }
  in_enabled && $1 == "-" && $2 == "plasma-kwallet-pam.service" { found = 1 }
  END { exit !found }
' "$systemd"; then
  fail "plasma-kwallet-pam.service is still enabled"
fi

if find files -path '*/dbus-1/services/org.freedesktop.secrets.service' -print -quit | grep -q .; then
  fail "image ships an org.freedesktop.secrets activation override"
fi

echo "check-gnome-keyring-install: OK"
