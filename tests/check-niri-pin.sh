#!/usr/bin/env bash
set -euo pipefail

dnf_recipe="recipes/module-recipes/dnf.yml"
recipe="recipes/recipe.yml"

fail() {
  echo "check-niri-pin: $*" >&2
  exit 1
}

[[ -f "${dnf_recipe}" ]] || fail "missing ${dnf_recipe}"
[[ -f "${recipe}" ]] || fail "missing ${recipe}"

# The nightly package comes from this COPR, so the repo must be enabled.
grep -Eq '^[[:space:]]*-[[:space:]]+yalter/niri-git$' "${dnf_recipe}" \
  || fail "dnf.yml must enable the yalter/niri-git COPR"

# Exactly one niri package entry, and it is a full nightly NEVR.
mapfile -t pins < <(grep -E '^[[:space:]]*-[[:space:]]+niri-' "${dnf_recipe}" || true)
[[ "${#pins[@]}" -eq 1 ]] || fail "expected one pinned niri package line, found ${#pins[@]}"

[[ "${pins[0]}" =~ ^[[:space:]]*-[[:space:]]+(niri-[^[:space:]]+)[[:space:]]*$ ]] \
  || fail "cannot read the niri package entry"
pin="${BASH_REMATCH[1]}"

[[ "${pin}" =~ ^niri-0\.0\.git\.[0-9]+\.[0-9a-f]+-[0-9]+\.fc[0-9]+$ ]] \
  || fail "niri '${pin}' is not a full nightly NEVR (niri-0.0.git.<n>.<sha>-<rel>.fc<NN>)"

# A floating entry would let dnf choose Fedora's stable niri, because the
# nightly EVR (0.0.git...) sorts below it.
if grep -Eq '^[[:space:]]*-[[:space:]]+niri[[:space:]]*$' "${dnf_recipe}"; then
  fail "dnf.yml still has a floating 'niri' entry; keep only the exact NEVR pin"
fi

# The pin's Fedora release must match the pinned base image's major release.
base_major="$(awk '/^image-version:[[:space:]]/ { sub(/^image-version:[[:space:]]*/, ""); print; exit }' "${recipe}" | cut -d. -f1)"
[[ "${base_major}" =~ ^[0-9]+$ ]] || fail "cannot read the base image major from ${recipe}"
[[ "${pin}" == *.fc"${base_major}" ]] \
  || fail "niri pin '${pin}' is not built for Fedora ${base_major}"

echo "check-niri-pin: OK (${pin})"
