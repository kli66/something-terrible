#!/usr/bin/env bash
set -euo pipefail

script="recipes/module-recipes/bettbox.yml"
systemd_recipe="recipes/module-recipes/systemd.yml"
recipe="recipes/recipe.yml"

fail() { echo "check-bettbox-install: $*" >&2; exit 1; }

[[ -f "${script}" ]] || fail "missing ${script}"

test "$(grep -Ec '^      - [|][[:space:]]*$' "${script}")" -eq 1 || fail "exactly one script snippet is required"
grep -Eq '^[[:space:]]+no-cache:[[:space:]]+true$' "${script}" || fail "no-cache: true is required"

snippet="$(awk '
  !inside && $1 == "-" && $2 == "|" { inside = 1; next }
  !inside { next }
  {
    if (substr($0, 1, 8) == "        ") { print substr($0, 9); next }
    if ($0 ~ /^[[:space:]]*$/) { print ""; next }
    exit
  }
' "${script}")"
test -n "${snippet}" || fail "empty script snippet"

code="$(printf '%s\n' "${snippet}" | awk '{ sub(/^[[:space:]]+/, ""); if ($0 == "" || $0 ~ /^#/) next; print }')"

# Bettbox 1.20.4's %posttrans sets file capabilities on BettboxCore. Adding
# setuid (the retired chmod u+s workaround) makes the kernel withhold
# CAP_DAC_OVERRIDE, so the core cannot connect to the app's 0755 socket.
if printf '%s\n' "${code}" | grep -Eq '(chmod|setcap|setfacl)[[:space:]][^#]*(BettboxCore|u\+s|cap_net_(admin|bind_service|raw))'; then
  fail "do not change BettboxCore mode or capabilities; the RPM sets capabilities"
fi
cleanups="$(printf '%s\n' "${code}" | grep -E '^dnf5[[:space:]]+clean([[:space:]]|$)' || true)"
test "${cleanups}" = "dnf5 clean all" || fail "only dnf5 clean all must occur, exactly once"

if grep -Fq "clash-verge-service.service" "${systemd_recipe}"; then
  fail "clash-verge-service.service should not be enabled for Bettbox"
fi
if grep -Fq "clash-verge" "${script}"; then
  fail "Clash Verge install logic should be removed"
fi

bettbox_line="$(awk '/module-recipes\/bettbox.yml/ { print NR }' "${recipe}")"
systemd_line="$(awk '/module-recipes\/systemd.yml/ { print NR }' "${recipe}")"
test -n "${bettbox_line}" && test -n "${systemd_line}" || fail "missing recipe module entry"
test "${bettbox_line}" -lt "${systemd_line}" || fail "bettbox.yml must precede systemd.yml"

# Run the actual snippet offline with shell functions in an isolated subshell.
root="$(mktemp -d)"
trap 'rm -rf "${root}"' EXIT

STATUS=0
run_case() {
  local name="$1" redirect="$2" rpm_info="$3" download_rc="${4:-0}"
  local dir="${root}/${name}"
  mkdir -p "${dir}/tmp"
  : > "${dir}/calls.log"
  set +e
  (
    CASE_DIR="${dir}"
    FAKE_REDIRECT="${redirect}"
    FAKE_RPM_INFO="${rpm_info}"
    DOWNLOAD_RC="${download_rc}"
    TMPDIR="${dir}/tmp"
    export TMPDIR

    curl() {
      if [[ $# -eq 8 && $1 == -fsSI && $2 == --proto && $3 == '=https' && $4 == -o && $5 == /dev/null && $6 == -w && $7 == '%{redirect_url}' && $8 == https://github.com/appshubcc/Bettbox/releases/latest ]]; then
        printf 'probe\n' >> "${CASE_DIR}/calls.log"
        printf '%s\n' "${FAKE_REDIRECT}"
        return 0
      fi
      if [[ $# -eq 6 && $1 == -fsSL && $2 == --proto && $3 == '=https' && $4 == -o ]]; then
        printf 'download %s %s\n' "$6" "$5" >> "${CASE_DIR}/calls.log"
        if [[ "${DOWNLOAD_RC}" -ne 0 ]]; then
          return "${DOWNLOAD_RC}"
        fi
        printf 'fake rpm\n' > "$5"
        return 0
      fi
      printf 'unexpected curl invocation\n' >&2
      return 64
    }

    rpm() {
      if [[ $# -ne 4 || $1 != -qp || $2 != --qf || "$3" != '%{NAME} %{VERSION} %{ARCH}' || ! -f "$4" ]]; then
        printf 'unexpected rpm invocation\n' >&2
        return 64
      fi
      printf 'rpm %s\n' "$4" >> "${CASE_DIR}/calls.log"
      printf '%s\n' "${FAKE_RPM_INFO}"
      return 0
    }

    dnf5() {
      printf 'dnf5' >> "${CASE_DIR}/calls.log"
      printf ' %s' "$@" >> "${CASE_DIR}/calls.log"
      printf '\n' >> "${CASE_DIR}/calls.log"
      if [[ $# -eq 3 && $1 == install && $2 == -y && -f "$3" ]]; then
        printf '%s\n' "$3" > "${CASE_DIR}/installed"
        return 0
      fi
      if [[ $# -eq 2 && $1 == clean && $2 == all ]]; then
        return 0
      fi
      printf 'unexpected dnf5 invocation\n' >&2
      return 64
    }

    eval "${snippet}"
  ) > "${dir}/out.log" 2> "${dir}/err.log"
  STATUS=$?
  set -e
}

assert_no_dnf5() {
  if grep -q '^dnf5' "${1}/calls.log"; then
    fail "${2}: dnf5 must not run"
  fi
}

assert_temp_clean() {
  [[ -z "$(ls -A "${1}/tmp")" ]] || fail "${2}: temporary files not cleaned up"
}

while IFS='|' read -r name version rpm_info; do
  run_case "${name}" "https://github.com/appshubcc/Bettbox/releases/tag/v${version}" "${rpm_info}"
  [[ "${STATUS}" -eq 0 ]] || fail "${name}: valid release failed: $(cat "${root}/${name}/err.log")"
  dir="${root}/${name}"
  expected="https://github.com/appshubcc/Bettbox/releases/download/v${version}/Bettbox-${version}-linux-amd64.rpm"
  calls="$(cat "${dir}/calls.log")"
  grep -Fxq 'probe' <<< "${calls}" || fail "${name}: latest-release probe missing"
  download_line="$(grep -m1 '^download ' <<< "${calls}" || true)"
  test -n "${download_line}" || fail "${name}: download missing"
  read -r kind url rpm_path <<< "${download_line}"
  test "${kind}" = "download" && test "${url}" = "${expected}" || fail "${name}: wrong download URL: ${download_line}"
  [[ "${rpm_path}" == "${dir}/tmp/"*/"Bettbox-${version}-linux-amd64.rpm" ]] || fail "${name}: wrong RPM path: ${rpm_path}"
  grep -Fxq "rpm ${rpm_path}" <<< "${calls}" || fail "${name}: rpm metadata query missing"
  installed="$(cat "${dir}/installed" 2>/dev/null || true)"
  test "${installed}" = "${rpm_path}" || fail "${name}: wrong RPM installed: ${installed}"
  grep -Fxq "dnf5 install -y ${rpm_path}" <<< "${calls}" || fail "${name}: local RPM not installed"
  test "$(grep -Fxc 'dnf5 clean all' <<< "${calls}")" -eq 1 || fail "${name}: exactly one cleanup required"
  [[ "$(tail -n 1 <<< "${calls}")" == "dnf5 clean all" ]] || fail "${name}: cleanup must be last"
  [[ ! -e "${rpm_path}" ]] || fail "${name}: downloaded RPM not cleaned up"
  assert_temp_clean "${dir}" "${name}"
done <<'EOF'
happy-current|1.20.5|Bettbox 1.20.5+2026121801 x86_64
happy-plain|2.3.4|Bettbox 2.3.4 x86_64
EOF

wrong_metadata=(
  'Bettbox 1.20.4 x86_64'
  'BettboxCore 1.20.5 x86_64'
  'Bettbox 1.20.5 aarch64'
  'Bettbox 1.20.5+beta x86_64'
  'Bettbox 1.20.5+ x86_64'
  'Bettbox 1x20x5 x86_64'
)
i=0
for rpm_info in "${wrong_metadata[@]}"; do
  name="wrong-rpm-${i}"
  i=$((i + 1))
  run_case "${name}" 'https://github.com/appshubcc/Bettbox/releases/tag/v1.20.5' "${rpm_info}"
  dir="${root}/${name}"
  [[ "${STATUS}" -ne 0 ]] || fail "${name}: accepted RPM metadata '${rpm_info}'"
  calls="$(cat "${dir}/calls.log")"
  grep -Fxq 'probe' <<< "${calls}" || fail "${name}: probe missing"
  download_line="$(grep -m1 '^download ' <<< "${calls}" || true)"
  test -n "${download_line}" || fail "${name}: download missing"
  grep -q '^rpm ' <<< "${calls}" || fail "${name}: rpm query missing"
  assert_no_dnf5 "${dir}" "${name}"
  read -r kind url rpm_path <<< "${download_line}"
  [[ ! -e "${rpm_path}" ]] || fail "${name}: rejected RPM not cleaned up"
  assert_temp_clean "${dir}" "${name}"
done

while IFS='|' read -r name redirect; do
  run_case "${name}" "${redirect}" 'Bettbox 1.20.5+2026121801 x86_64'
  dir="${root}/${name}"
  [[ "${STATUS}" -ne 0 ]] || fail "${name}: accepted redirect '${redirect}'"
  grep -Fxq 'probe' "${dir}/calls.log" || fail "${name}: probe missing"
  ! grep -q '^download ' "${dir}/calls.log" || fail "${name}: downloaded after rejected redirect"
  ! grep -q '^rpm ' "${dir}/calls.log" || fail "${name}: queried RPM after rejected redirect"
  assert_no_dnf5 "${dir}" "${name}"
  assert_temp_clean "${dir}" "${name}"
done <<'EOF'
invalid-short|https://github.com/appshubcc/Bettbox/releases/tag/v1.20
invalid-prerelease|https://github.com/appshubcc/Bettbox/releases/tag/v1.20.5-rc1
invalid-insecure|http://github.com/appshubcc/Bettbox/releases/tag/v1.20.5
invalid-query|https://github.com/appshubcc/Bettbox/releases/tag/v1.20.5?x=1
malicious-traversal|https://github.com/appshubcc/Bettbox/releases/tag/v1.20.5/../../evil
malicious-repo|https://github.com/attacker/Bettbox/releases/tag/v1.20.5
EOF

run_case missing-asset 'https://github.com/appshubcc/Bettbox/releases/tag/v1.20.5' 'Bettbox 1.20.5 x86_64' 22
dir="${root}/missing-asset"
[[ "${STATUS}" -ne 0 ]] || fail "missing-asset: expected failure"
calls="$(cat "${dir}/calls.log")"
grep -Fxq 'probe' <<< "${calls}" || fail "missing-asset: probe missing"
download_line="$(grep -m1 '^download ' <<< "${calls}" || true)"
test -n "${download_line}" || fail "missing-asset: download not attempted"
read -r kind url rpm_path <<< "${download_line}"
test "${url}" = 'https://github.com/appshubcc/Bettbox/releases/download/v1.20.5/Bettbox-1.20.5-linux-amd64.rpm' || fail "missing-asset: wrong download URL: ${download_line}"
! grep -q '^rpm ' <<< "${calls}" || fail "missing-asset: rpm query ran without asset"
assert_no_dnf5 "${dir}" "missing-asset"
[[ ! -e "${rpm_path}" ]] || fail "missing-asset: partial RPM not cleaned up"
assert_temp_clean "${dir}" "missing-asset"

echo "check-bettbox-install: OK"