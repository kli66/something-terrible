#!/usr/bin/env bash
set -euo pipefail

root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
unit=plasma-kwallet-pam.service
units=usr/lib/systemd/user
for pkg in kf6-kwallet pam-kwallet socat gnome-keyring; do
  awk -v pkg="$pkg" '
    /^    install:/ { install=1 }
    /^      exclude:/ { exclude=1 }
    $1=="-" && $2==pkg { if (exclude) bad=1; else if (install) found=1 }
    END { exit !found || bad }
  ' recipes/module-recipes/dnf.yml
done
awk '/^user:/ {user=1} /^  enabled:/ {enabled=user} /^  (disabled|masked):/ {enabled=0}
     $1=="-" && $2=="plasma-kwallet-pam.service" {if (enabled) found=1; else bad=1}
     END {exit !found || bad}' recipes/module-recipes/systemd.yml
awk '$2=="from-file:" {line[$3]=NR}
     END {a=line["module-recipes/grok-bot.yml"]; b=line["module-recipes/kwallet.yml"];
          exit !(a && a<b && b<line["module-recipes/systemd.yml"])}' recipes/recipe.yml

# Enable the packaged static helper in an isolated root, not the host session.
mkdir -p "$root/$units"
for name in "$unit" niri.service; do
  printf '[Service]\nExecStart=/usr/bin/true\n' > "$root/$units/$name"
done
cp -r "files/system/$units/$unit.d" "$root/$units/"
conf="$root/$units/$unit.d/niri.conf"
grep -Fxq 'After=niri.service' "$conf"
grep -Fxq 'Before=graphical-session.target xdg-desktop-portal.service xdg-desktop-autostart.target' "$conf"
grep -Fxq 'Type=oneshot' "$conf"
systemctl --root="$root" --global enable "$unit"
[[ $(find "$root/etc/systemd/user" -type l -printf '%P %l') == "niri.service.wants/$unit /$units/$unit" ]]

# Redirect the snippet's image paths before running it against Fedora's layout.
service="$root/org.freedesktop.secrets.service"
sed -n '/^      - |$/,$p' recipes/module-recipes/kwallet.yml | sed -e '1d' -e 's/^        //' \
  -e "s|/usr/share/dbus-1/services/org.freedesktop.secrets.service|$service|g" \
  -e "s|/usr/bin/ksecretd|$root/ksecretd|g" > "$root/run"
grep -Fq "$service" "$root/run"
cat > "$root/original" <<'EOF'
[D-BUS Service]
Name=org.freedesktop.secrets
Exec=/usr/bin/gnome-keyring-daemon --start --foreground --components=secrets
EOF
expect_failure() {
  cp "$service" "$root/before"
  if bash "$root/run" 2>/dev/null; then echo "Unexpected success: $1" >&2; exit 1; fi
  cmp "$root/before" "$service"
}
cp "$root/original" "$service"
expect_failure 'missing ksecretd'
touch "$root/ksecretd"
expect_failure 'non-executable ksecretd'
chmod +x "$root/ksecretd"
bash "$root/run"
sed "s|^Exec=.*|Exec=$root/ksecretd|" "$root/original" | cmp - "$service"
for extra in SystemdService=gnome-keyring-daemon.service X-Unexpected=1; do
  { cat "$root/original"; echo "$extra"; } > "$service"
  expect_failure "$extra"
done
sed 's/^Name=.*/Name=org.kde.kwalletd6/' "$root/original" > "$service"
expect_failure 'wrong bus name'
echo 'check-kwallet-install: OK'
