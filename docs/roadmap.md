---
persistence: living
---

# Roadmap

Cross-change order for this image. Edges are owned by change front-matter (`depends_on`) and
rendered into the block at the bottom of this file; the prose above it is the narrative and one
line per active change, not the source of truth.

## Tracks

- Tailscale — (landed) Install Fedora’s Tailscale package and start `tailscaled` at boot. Enroll each machine separately and leave the tray optional per user.

- `docs/changes/archive/2026-12-28-silverblue-44/` — (landed) Use Silverblue 44 and GNOME Keyring while keeping niri and DMS primary.

- Web apps — (landed) Install WebApp Manager from the Bazzite COPR. Keep Chrome Flatpak profile access and app selection per user.

- WowType — (landed) Add the stable WowType 0.7.18 Pinyin input method alongside Fcitx 5 Rime. Users choose which input methods to enable.

- Online accounts — (landed) Add GNOME Online Accounts, its standalone settings app and Evolution Data Server for Hylki and Dux Calendar.

- `docs/changes/archive/2026-12-21-snapper-free-space/` — (landed) Keep home retention responsive to free space without quota scans or automatic quota setup.

- niri pin — (landed) Update the Fedora 44 nightly to `3158.5e10102d` (COPR build 11561325).

- Image pins — (landed) Refresh Kinoite to `44.20261220.0` and select niri `3148.9f38f682` (COPR build 11551007) instead of `3161.a5920c9c`.

- `docs/changes/archive/2026-12-21-bump-niri-disable-grok-bot/` — (landed) Bump niri to build 11567383 and keep Grok Bot as an inactive module.

- `docs/changes/archive/2026-12-21-track-bettbox-stable/` — (landed) Resolve the latest stable Bettbox amd64 RPM on every image build.

- `docs/changes/archive/2026-12-18-kwallet-integration/` — (landed) Unlock KWallet on niri login and use it for Secret Service. Keep GNOME Keyring for recovery.

- Image DMS drop-in — (landed) Start DMS only when `XDG_CURRENT_DESKTOP=niri`; preserve Plasma sessions.
- CI publish fix — (landed) Preserve the BlueBuild build environment through Ubuntu 26.04's `sudo-rs`.
- `docs/changes/archive/2026-11-24-pin-niri-git/` — (landed) niri nightly from `yalter/niri-git`, pinned to one build.
- `docs/changes/archive/2026-11-01-grok-bot-signed-channel/` — (landed) Grok Bot from the vendor's signed yum repo, keyed by a committed key hash.
- `docs/changes/archive/2026-10-31-add-dux-files/` — (landed) Dux Files (`dfiles`) installed and resident; desktop defaults stay user-owned.
- `docs/changes/archive/2026-10-23-grok-bot-drift-tripwire/` — (landed) Fail the Grok Bot build when the stable channel outruns the pin.
- `docs/changes/archive/2026-10-23-add-grok-bot/` — (landed) Grok Bot desktop agent from the pinned vendor RPM.
- `docs/changes/archive/2026-11-09-split-scripts-module/` — (landed) One script module per vendored app instead of one shared `scripts.yml`.
- `docs/changes/add-skillshare-manager/` — (proposed) Skillshare as the image-managed skill service.
- `docs/changes/archive/2026-11-13-pin-base-image/` — (landed) Pin the Fedora 44 base to a release tag instead of the floating major.
- Kinoite base pin — (landed) Move the pinned base from the unavailable `44.20261112.0` tag to `44.20261212.0` (`sha256:17dae2…`).
- `docs/changes/archive/2026-11-09-add-cjk-font-defaults/` — (landed) Image-wide CJK font defaults for host and Flatpak.
- `docs/changes/archive/2026-10-22-add-proton-pass/` — (landed) Proton Pass desktop app and CLI from Proton's official channel.
- Screenshot tooling — (landed) `grim` from the Fedora repo added to `dnf.yml`; no new config or service.
- Screenshot tooling — (landed) Remove the explicit `grim` install in favor of Dux Shell screenshots.
- zstd sync — (landed) Upgrade `zstd` after `dnf.yml` so its CLI matches `libzstd`; Homebrew's `tar --zstd` extraction fails on a mismatch.
- Codec sync — (landed) Re-sync RPMFusion `libavcodec-freeworld` with Fedora's ffmpeg stack after `dnf.yml`.
- Screen recording — (landed) `wf-recorder` from the Fedora repo added to `dnf.yml` next to `grim`.
- Metapi — (landed) Retired the per-user installation and its Quadlet exclusion test. The image ships no Metapi Quadlet.
- `docs/changes/archive/2026-12-17-trim-and-pin-vendored-apps/` — (landed) Remove CC Switch, Chipmunk, AgentsView and Bitwarden; pin stable Bettbox and Grok Bot releases.
- CI build path — (landed) Return to BlueBuild's default build without rechunking or the sudoers workaround.
- CJK fonts — (landed) Use Fedora's combined Noto CJK families without downloading regional Google Fonts subsets.
- `docs/changes/archive/2026-12-17-preserve-dnf-metadata/` — (landed) Keep DNF repository metadata between modules until the final package cleanup.
- `docs/changes/archive/2026-12-17-remove-proton-pass-and-emacs/` — (landed) Manage Proton Pass outside the image and drop Emacs.
- `docs/changes/archive/2026-12-17-remove-terra-and-editors/` — (landed) Remove Terra, nwg-look, Zed and Neovim; keep Fedora's GTK theme for DMS.
- `docs/changes/archive/2026-12-18-migrate-dux-runtime/` — (landed) Use the stable Dux COPR and Qt runtime for DMS and Dux Files.
- `docs/changes/archive/2026-12-18-snapper-space-cleanup/` — (landed) Adapt home snapshot retention to disk space and let Snapper initialize missing quota groups.

- **Image feature work** lands as `docs/changes/<name>/` folders; landed ones move to
  `docs/changes/archive/<date>-<name>/` (landing owns that move).
- **Reference/backlog** lives in `docs/hardware-notes.md` (frozen), `docs/layer-optimization.md`
  (frozen), and `docs/self-build-todo.md` (deferred register).

<!-- BEGIN GENERATED DAG (regenerate: doc-contract update --repo-root .) -->
```mermaid
flowchart TD
    add_cjk_font_defaults["add-cjk-font-defaults (landed)"]
    add_dux_files["add-dux-files (landed)"]
    add_grok_bot["add-grok-bot (landed)"]
    add_proton_pass["add-proton-pass (landed)"]
    add_skillshare_manager["add-skillshare-manager (proposed)"]
    bump_niri_disable_grok_bot["bump-niri-disable-grok-bot (landed)"]
    grok_bot_drift_tripwire["grok-bot-drift-tripwire (landed)"]
    grok_bot_signed_channel["grok-bot-signed-channel (landed)"]
    kwallet_integration["kwallet-integration (landed)"]
    migrate_dux_runtime["migrate-dux-runtime (landed)"]
    pin_base_image["pin-base-image (landed)"]
    pin_niri_git["pin-niri-git (landed)"]
    preserve_dnf_metadata["preserve-dnf-metadata (landed)"]
    remove_proton_pass_and_emacs["remove-proton-pass-and-emacs (landed)"]
    remove_terra_and_editors["remove-terra-and-editors (landed)"]
    silverblue_44["silverblue-44 (landed)"]
    snapper_free_space["snapper-free-space (landed)"]
    snapper_space_cleanup["snapper-space-cleanup (landed)"]
    split_scripts_module["split-scripts-module (landed)"]
    track_bettbox_stable["track-bettbox-stable (landed)"]
    trim_and_pin_vendored_apps["trim-and-pin-vendored-apps (landed)"]
    add_grok_bot --> grok_bot_drift_tripwire
    add_grok_bot --> grok_bot_signed_channel
    kwallet_integration --> silverblue_44
    pin_base_image --> silverblue_44
```
<!-- END GENERATED DAG -->
