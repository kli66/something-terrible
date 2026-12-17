#!/usr/bin/env bash
set -euo pipefail

recipe="recipes/recipe.yml"
module="recipes/module-recipes/zstd.yml"

fail() {
  echo "check-zstd-sync: $*" >&2
  exit 1
}

[[ -f "${module}" ]] || fail "missing ${module}"

grep -Fq "dnf5 upgrade -y zstd" "${module}" || fail "zstd module must upgrade zstd"
dnf_code="$(grep -v '^[[:space:]]*#' "${module}")"
grep -Fq "dnf5 clean packages" <<< "${dnf_code}" || fail "zstd module must clean package caches"
grep -Eq "dnf5 clean (all|metadata)" <<< "${dnf_code}" && fail "zstd module must not clean metadata caches"
grep -Fq "module-recipes/zstd.yml" "${recipe}" || fail "recipe.yml must include zstd.yml"

zstd_line="$(awk '/module-recipes\/zstd.yml/ { print NR; exit }' "${recipe}")"
dnf_line="$(awk '/module-recipes\/dnf.yml/ { print NR; exit }' "${recipe}")"
brew_line="$(awk '/module-recipes\/brew.yml/ { print NR; exit }' "${recipe}")"

[[ -n "${zstd_line}" && -n "${dnf_line}" && -n "${brew_line}" ]] \
  || fail "missing module ordering lines"
[[ "${dnf_line}" -lt "${zstd_line}" ]] || fail "zstd.yml must run after dnf.yml"
[[ "${zstd_line}" -lt "${brew_line}" ]] || fail "zstd.yml must run before brew.yml"

echo "check-zstd-sync: OK"
