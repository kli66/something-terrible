#!/usr/bin/env bash
set -euo pipefail

recipe="recipes/recipe.yml"
module="recipes/module-recipes/codecs.yml"

fail() {
  echo "check-codecs-sync: $*" >&2
  exit 1
}

[[ -f "${module}" ]] || fail "missing ${module}"

grep -Fq "dnf5 upgrade --refresh -y libavcodec-freeworld" "${module}" \
  || fail "codecs module must upgrade libavcodec-freeworld with fresh metadata"
grep -Fq "rpm -q libavcodec-freeworld" "${module}" \
  || fail "codecs module must skip when freeworld is absent"
codecs_dnf_code="$(grep -v '^[[:space:]]*#' "${module}")"
grep -Fq "dnf5 clean packages" <<< "${codecs_dnf_code}" \
  || fail "codecs module must clean package caches"
grep -Eq "dnf5 clean (all|metadata)" <<< "${codecs_dnf_code}" \
  && fail "codecs module must not clean metadata caches"
grep -Fq "module-recipes/codecs.yml" "${recipe}" \
  || fail "recipe.yml must include codecs.yml"

codecs_line="$(awk '/module-recipes\/codecs.yml/ { print NR; exit }' "${recipe}")"
dnf_line="$(awk '/module-recipes\/dnf.yml/ { print NR; exit }' "${recipe}")"
brew_line="$(awk '/module-recipes\/brew.yml/ { print NR; exit }' "${recipe}")"

[[ -n "${codecs_line}" && -n "${dnf_line}" && -n "${brew_line}" ]] \
  || fail "missing module ordering lines"
[[ "${dnf_line}" -lt "${codecs_line}" ]] || fail "codecs.yml must run after dnf.yml"
[[ "${codecs_line}" -lt "${brew_line}" ]] || fail "codecs.yml must run before brew.yml"

echo "check-codecs-sync: OK"
