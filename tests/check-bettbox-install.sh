#!/usr/bin/env bash
set -euo pipefail

script="recipes/module-recipes/bettbox.yml"
systemd_recipe="recipes/module-recipes/systemd.yml"
recipe="recipes/recipe.yml"

[[ -f "${script}" ]] || { echo "check-bettbox-install: missing ${script}" >&2; exit 1; }

grep -Fq "# Install Bettbox (pinned" "${script}"
grep -Fq "https://github.com/appshubcc/Bettbox/releases/download/" "${script}"
grep -Fq "BETTBOX_URL=" "${script}"
bettbox_url="$(sed -n 's/^[[:space:]]*BETTBOX_URL="\([^"]*\)"/\1/p' "${script}")"
test -n "${bettbox_url}"
bettbox_version="${bettbox_url#*/download/v}"
bettbox_version="${bettbox_version%%/*}"
[[ "${bettbox_version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
test "${bettbox_url}" = "https://github.com/appshubcc/Bettbox/releases/download/v${bettbox_version}/Bettbox-${bettbox_version}-linux-amd64.rpm"
grep -Fq "dnf5 install -y \"\${BETTBOX_URL}\"" "${script}"
code="$(awk '{ sub(/^[[:space:]]+/, ""); if ($0 == "" || $0 ~ /^#/) next; print }' "${script}")"
# Bettbox 1.20.4's %posttrans sets file capabilities on BettboxCore. Adding
# setuid (the retired chmod u+s workaround) makes the kernel withhold
# CAP_DAC_OVERRIDE, so the core cannot connect to the app's 0755 socket.
if printf '%s\n' "${code}" | grep -Eq '(chmod|setcap|setfacl)[[:space:]][^#]*(BettboxCore|u\+s|cap_net_(admin|bind_service|raw))'; then
  echo "check-bettbox-install: do not change BettboxCore mode or capabilities; the RPM sets capabilities" >&2
  exit 1
fi
cleanups="$(printf '%s\n' "${code}" | grep -E '^dnf5[[:space:]]+clean([[:space:]]|$)' || true)"
test "${cleanups}" = "dnf5 clean packages" || { echo "check-bettbox-install: only dnf5 clean packages must occur, exactly once" >&2; exit 1; }

if grep -Fq "clash-verge-service.service" "${systemd_recipe}"; then
  echo "clash-verge-service.service should not be enabled for Bettbox" >&2
  exit 1
fi

if grep -Fq "clash-verge" "${script}"; then
  echo "Clash Verge install logic should be removed" >&2
  exit 1
fi

bettbox_line="$(awk '/module-recipes\/bettbox.yml/ { print NR }' "${recipe}")"
systemd_line="$(awk '/module-recipes\/systemd.yml/ { print NR }' "${recipe}")"
test -n "${bettbox_line}" && test -n "${systemd_line}"
test "${bettbox_line}" -lt "${systemd_line}"
