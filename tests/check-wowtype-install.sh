#!/usr/bin/env bash
set -euo pipefail

script="recipes/module-recipes/wowtype.yml"
recipe="recipes/recipe.yml"

fail() { echo "check-wowtype-install: $*" >&2; exit 1; }

[[ -f "${script}" ]] || fail "missing ${script}"
[[ -f "${recipe}" ]] || fail "missing ${recipe}"

code="$(awk '{ sub(/^[[:space:]]+/, ""); if ($0 == "" || $0 ~ /^#/) next; print }' "${script}")"
has_code() { grep -Fq -- "$1" <<< "${code}"; }
line_of() { printf '%s\n' "${code}" | grep -nF -- "$1" | cut -d: -f1 | head -n1 || true; }

# Version and checksum are variables, not fixed values duplicated in this test.
test "$(grep -cE '^version="[0-9]+\.[0-9]+\.[0-9]+"$' <<< "${code}")" -eq 1 \
  || fail "exactly one stable numeric version variable is required"
test "$(grep -cE '^sha256="[0-9a-f]{64}"$' <<< "${code}")" -eq 1 \
  || fail "exactly one sha256 variable is required"

has_code 'filename="wowtype-${version}-1.fc44.x86_64.rpm"' || fail "wrong WowType Fedora 44 x86_64 filename"
has_code 'url="https://github.com/Gloridust/WowType/releases/download/v${version}/${filename}"' \
  || fail "WowType must come from the stable vendor GitHub release"
has_code 'rpm_dir="$(mktemp -d)"' || fail "missing temporary RPM directory"
has_code 'trap '\''rm -rf "${rpm_dir}"'\'' EXIT' || fail "temporary RPM directory must be removed on exit"
has_code 'rpm_file="${rpm_dir}/${filename}"' || fail "missing rpm_file variable"
has_code 'curl -fsSL --proto '\''=https'\'' -o "${rpm_file}" "${url}"' || fail "missing secure RPM download"
has_code 'echo "${sha256}  ${rpm_file}" | sha256sum -c -' || fail "downloaded RPM must be checksum-verified"
has_code 'dnf5 install -y "${rpm_file}"' || fail "must install the verified local RPM with dnf5"

if printf '%s\n' "${code}" | grep -Fq -- '--nogpgcheck'; then
  fail "WowType install must not bypass signature checking"
fi

download_line="$(line_of 'curl -fsSL')"
verify_line="$(line_of 'sha256sum -c -')"
install_line="$(line_of 'dnf5 install -y "${rpm_file}"')"
test -n "${download_line}" && test -n "${verify_line}" && test -n "${install_line}" \
  || fail "missing download, verification, or install step"
test "${download_line}" -lt "${verify_line}" || fail "download must precede checksum verification"
test "${verify_line}" -lt "${install_line}" || fail "checksum verification must precede installation"

# This is an intermediate DNF module: keep cached metadata for Bettbox, the last consumer.
cleanups="$(printf '%s\n' "${code}" | grep -E '^dnf5[[:space:]]+clean([[:space:]]|$)' || true)"
test "${cleanups}" = "dnf5 clean packages" || fail "intermediate cleanup must be dnf5 clean packages, exactly once"
code_last="$(printf '%s\n' "${code}" | awk 'NF { last = $0 } END { print last }')"
[[ "${code_last}" == "dnf5 clean packages" ]] || fail "dnf5 clean packages must be the last executable line"

dnf_line="$(awk '$1 == "-" && $2 == "from-file:" && $3 == "module-recipes/dnf.yml" { print NR }' "${recipe}")"
wowtype_line="$(awk '$1 == "-" && $2 == "from-file:" && $3 == "module-recipes/wowtype.yml" { print NR }' "${recipe}")"
bettbox_line="$(awk '$1 == "-" && $2 == "from-file:" && $3 == "module-recipes/bettbox.yml" { print NR }' "${recipe}")"
test -n "${dnf_line}" && test -n "${wowtype_line}" && test -n "${bettbox_line}" \
  || fail "missing recipe module entry"
test "${dnf_line}" -lt "${wowtype_line}" || fail "wowtype.yml must follow dnf.yml"
test "${wowtype_line}" -lt "${bettbox_line}" || fail "wowtype.yml must precede bettbox.yml"

echo "check-wowtype-install: OK"
