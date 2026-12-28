#!/usr/bin/env bash
set -euo pipefail

dnf_recipe="recipes/module-recipes/dnf.yml"
greetd="files/system/etc/greetd/config.toml"
systemd_recipe="recipes/module-recipes/systemd.yml"
dms_dropin="files/system/usr/lib/systemd/user/dms.service.d/override.conf"

# --- Dux Shell packages present in dnf.yml (from the duxlabs/dms COPR;
#     duxlabs/dux-repo is enabled automatically as its coprdep). `dms` ships QML shell
#     assets and the dms.service unit; the CLI binary comes from separate dms-cli,
#     which `dms` requires (dnf pulls it in transitively, so it is deliberately not
#     listed here). dux-greeter, dux-qt-runtime, dux-search and dux-calendar are the
#     stable companion packages. ---
grep -Fq "duxlabs/dms" "${dnf_recipe}"
for pkg in dms dux-greeter dux-qt-runtime dux-search dux-calendar; do
  grep -Eq "^[[:space:]]*-[[:space:]]+${pkg}\$" "${dnf_recipe}" || {
    echo "dnf.yml missing Dux package: ${pkg}" >&2
    exit 1
  }
done

# --- legacy avengemedia COPR and package names must be gone; only uncommented lines
#     count, so historical notes in comments are fine. ---
if grep -v '^[[:space:]]*#' "${dnf_recipe}" | grep -Fq "avengemedia/"; then
  echo "dnf.yml must not enable the legacy avengemedia COPR" >&2
  exit 1
fi
for legacy in dms-greeter quickshell quickshell-git danksearch dankcalendar dankcalendar-git; do
  if grep -v '^[[:space:]]*#' "${dnf_recipe}" | grep -Eq "^[[:space:]]*-[[:space:]]+${legacy}\$"; then
    echo "dnf.yml still lists legacy package: ${legacy}" >&2
    exit 1
  fi
done

# --- noctalia must be gone: the shell is DMS now, and noctalia-qs conflicts with
#     upstream quickshell (both Provide quickshell). Scan every module so it
#     cannot reappear in a per-vendor script module either; a commented note is fine. ---
for f in recipes/module-recipes/*.yml; do
  if grep -v '^[[:space:]]*#' "$f" | grep -Fq "noctalia-shell"; then
    echo "noctalia-shell should no longer be installed in any module (${f}; a commented note is fine)" >&2
    exit 1
  fi
done
if grep -Eq "^[[:space:]]*-[[:space:]]+noctalia" "${dnf_recipe}"; then
  echo "noctalia packages should not be in dnf.yml" >&2
  exit 1
fi

grep -Eq "^[[:space:]]*-[[:space:]]+adw-gtk3-theme\$" "${dnf_recipe}"

# Exact top-level YAML scope lookup (section: key: list item).
scope_contains() {
  awk -v unit="$1" -v section="$2" -v key="$3" '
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
        if (line == unit) found = 1
      }
    }
    END { exit !found }
  ' "$4"
}

# --- login manager and DMS service scopes ---
scope_contains greetd.service system enabled "${systemd_recipe}" || {
  echo "greetd.service must be under the systemd 'system: enabled:' scope" >&2
  exit 1
}
scope_contains gdm.service system disabled "${systemd_recipe}" || {
  echo "gdm.service must be under the systemd 'system: disabled:' scope" >&2
  exit 1
}
if scope_contains gdm.service system enabled "${systemd_recipe}"; then
  echo "gdm.service must not be enabled under the system scope" >&2
  exit 1
fi
if grep -Eq "^[[:space:]]*-[[:space:]]+plasmalogin\.service\$" "${systemd_recipe}"; then
  echo "plasmalogin.service should be replaced by disabled gdm.service" >&2
  exit 1
fi
if grep -Eq "^[[:space:]]*-[[:space:]]+plasma-kwallet-pam\.service\$" "${systemd_recipe}"; then
  echo "plasma-kwallet-pam.service must not be enabled by the image" >&2
  exit 1
fi
scope_contains dms.service user enabled "${systemd_recipe}" || {
  echo "dms.service must be under the systemd 'user: enabled:' scope" >&2
  exit 1
}

# Evaluate the image drop-in without starting a service or using the live manager.
dms_test_dir="$(mktemp -d)"
trap 'rm -rf "${dms_test_dir}"' EXIT
mkdir "${dms_test_dir}/dms.service.d"
printf '[Service]\nExecStart=/usr/bin/true\n' > "${dms_test_dir}/dms.service"
cp "${dms_dropin}" "${dms_test_dir}/dms.service.d/override.conf"
env SYSTEMD_UNIT_PATH="${dms_test_dir}" XDG_CURRENT_DESKTOP=niri \
  systemd-analyze --user --unit=dms.service condition
for desktop in KDE GNOME; do
  if env SYSTEMD_UNIT_PATH="${dms_test_dir}" XDG_CURRENT_DESKTOP="${desktop}" \
    systemd-analyze --user --unit=dms.service condition; then
    echo "dms.service must not start in ${desktop}" >&2
    exit 1
  fi
done
if env -u XDG_CURRENT_DESKTOP SYSTEMD_UNIT_PATH="${dms_test_dir}" \
  systemd-analyze --user --unit=dms.service condition; then
  echo "dms.service must not start without a desktop identity" >&2
  exit 1
fi

# --- greeter switched to the dms-greeter command (shipped by dux-greeter) running on
#     niri, as the greeter user ---
grep -Fq 'command = "dms-greeter --command niri"' "${greetd}"
grep -Fq 'user = "greeter"' "${greetd}"
if grep -v '^[[:space:]]*#' "${greetd}" | grep -Fq "tuigreet"; then
  echo "tuigreet command should be replaced by dms-greeter (a commented revert-note is fine)" >&2
  exit 1
fi

# --- dnf.yml must run before systemd.yml so dms.service is backed by its package ---
recipe="recipes/recipe.yml"
dnf_line="$(awk '/module-recipes\/dnf.yml/ { print NR }' "${recipe}")"
systemd_line="$(awk '/module-recipes\/systemd.yml/ { print NR }' "${recipe}")"
test -n "${dnf_line}" && test -n "${systemd_line}" || {
  echo "missing dnf.yml or systemd.yml in recipe.yml" >&2
  exit 1
}
test "${dnf_line}" -lt "${systemd_line}"

echo "check-dms-install: OK"
