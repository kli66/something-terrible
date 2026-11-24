---
id: pin-niri-git
status: landed
persistence: ephemeral
depends_on:
files_owned:
  - docs/changes/pin-niri-git/change.md
  - recipes/module-recipes/dnf.yml
  - tests/check-niri-pin.sh
  - AGENTS.md
  - docs/layer-optimization.md
accepted_at: 2026-11-24
started_at: 2026-11-24
landed_at: 2026-11-24
archive_path: docs/changes/archive/2026-11-24-pin-niri-git
---
# Pin niri to the nightly yalter/niri-git build

Status: Landed · 2026-11-24

**Exit reconciliation (2026-11-24).** All four tasks are done. `bluebuild validate` accepts the
recipe, and `dnf5 install --assumeno` in an empty `--installroot` resolved the pinned NEVR to
`0.0.git.3100.886f4294-1.fc44` from `copr:copr.fedorainfracloud.org:yalter:niri-git`; it selected
no Fedora stable `niri` and still satisfied `dms-greeter`'s weak suggestion. `bash tests/check-*.sh`
is 15/15 green. The new test also fails on a floating `niri`, a missing COPR entry, and a
`.fcNN`/base mismatch (negative checks run in a temp copy). `doc-contract check --repo-root .
--offline` reports 0 errors and 0 new warnings, and `docs/layer-optimization.md` was re-stamped.
CI's image build remains the acceptance check for the installed package.

**Upstream dependencies:** The pinned base `44.20261112.0` and its Fedora 44 repositories provide
`xwayland-satellite 0.8.3`, which the nightly requires (`>= 0.7`). The COPR `yalter/niri-git`
publishes the source package `niri`; build 11383977 (`0.0.git.3100.886f4294-1`) succeeded for
`fedora-44-x86_64` on 2026-11-24 and stays in the COPR repository. Available; no gated input.
**Dependents:** None. `add-skillshare-manager` (proposed) also lists `AGENTS.md`; the overlap is
different regions of one file, and whichever lands second rebases.
**Files owned:** `docs/changes/pin-niri-git/change.md`, `recipes/module-recipes/dnf.yml`,
`tests/check-niri-pin.sh` (new), `AGENTS.md`, and `docs/layer-optimization.md`.

## Why

The image follows the DMS/Dux stack, which is developed against niri's main branch; stable Fedora
`niri` (26.04) lags it. The nightly from `yalter/niri-git` tracks main, but an unpinned COPR package
would follow every nightly build whenever the dnf layer re-executes. One reviewed commit per build
removes that drift.

A nightly EVR is `0.0.git.<n>.<sha>-1.fc44`, which sorts *below* Fedora's `26.04`. A bare `niri`
install, or any later upgrade that is free to choose, therefore selects the stable package. The
exact name-version-release is the only install spec that keeps dnf on the nightly.

## What changes

### Δ ADDED

- `yalter/niri-git` in the `dnf.yml` COPR list.
- `tests/check-niri-pin.sh`: offline assertions for the COPR entry, one full-NEVR niri pin, no
  floating `niri` package, and agreement between the pin's `.fcNN` suffix and `image-version`.

### Δ MODIFIED

- `recipes/module-recipes/dnf.yml`: `niri` → `niri-0.0.git.3100.886f4294-1.fc44`, with the build
  id, commit, build date, EVR caveat, and bump procedure in the adjacent comment.
- `AGENTS.md`: the `dnf.yml` description and the suite count (14 → 15).
- `docs/layer-optimization.md`: records the nightly pin and its layer behaviour; re-stamped after
  review.

### Δ REMOVED

- The stable Fedora `niri` package selection.

## Tasks

1. Add the COPR and the pinned NEVR to `dnf.yml`; keep `xwayland-satellite` and the existing
   `exclude` entries that keep niri's weak dependencies out.
2. Add `tests/check-niri-pin.sh`.
3. Update `AGENTS.md` and `docs/layer-optimization.md`; stamp the frozen doc.
4. Run the suite, the doc gate, and the dnf resolution check; land.

## Verify

- `dnf5 install --assumeno niri-0.0.git.3100.886f4294-1.fc44 dms-greeter` in an empty
  `--installroot` selects `niri 0:0.0.git.3100.886f4294-1.fc44` from
  `copr:copr.fedorainfracloud.org:yalter:niri-git` and no Fedora `niri`. Ran 2026-11-24.
- `bash tests/check-niri-pin.sh` passes; it fails when the pin is floating or its `.fcNN` suffix
  disagrees with `image-version`.
- `bash tests/check-*.sh` is 15/15 green.
- `doc-contract check --repo-root . --offline` reports 0 errors and 0 new warnings.
- CI builds the image; that build is the acceptance check for the installed package. Local image
  builds are outside this repository's practice.

## Out of scope

- Building or deploying the image locally.
- Changing DMS/Dux packages, the greeter, or user niri configuration.
- Tracking a different niri fork or building niri from source.
