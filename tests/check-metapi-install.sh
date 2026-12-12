#!/usr/bin/env bash
set -euo pipefail

# Test: metapi is a per-user install, never baked into the image.
# The gateway's Quadlet is owned by the user (under ~/.config/containers/systemd/).
# A copy under files/system would be baked into every deployment, and one under
# the UID-scoped users/ directory would instantiate for every local account, so
# any metapi .container unit there is a regression.

found="$(find files/system -type f -name '*metapi*.container')"
if [[ -n "${found}" ]]; then
    echo "FAIL: metapi is a per-user install; the image must not bake a Quadlet unit:" >&2
    printf '%s\n' "${found}" >&2
    exit 1
fi

echo "PASS: no metapi Quadlet units are baked into the image"
