# Review notes for this first draft

Nothing here has been built yet. Checks run so far: shellcheck on every
script (clean), mkosi 27.1 parsing the full configuration (no errors),
`systemd-analyze verify` on the units, and a dry run of the sysusers and
tmpfiles files. The first real build happens in CI or on your machine.

## Where this differs from the design doc

1. **The A/B slots hold `/usr`, not a whole root.** This is systemd's
   recommended layout and what ParticleOS uses: the entire OS lives in the
   read-only `/usr` partition, and the doc's "Data" partition is the root
   filesystem (`/etc` and `/var`), created on first boot. Behavior is the same.
2. **Three packages beyond the doc's list:** `e2fsprogs` (formats the data
   partition on first boot), `ca-certificates` (HTTPS for update downloads) and
   `gnupg` (systemd-sysupdate checks release signatures with gpg).
3. **AMD GPU drivers are left out of the image.** They cannot work without
   firmware anyway; without them, AMD machines may still show the screen through
   the basic firmware framebuffer. Worth testing on an AMD laptop.
4. **CPU microcode is not included.** It is a closed firmware blob, so the
   no-firmware rule excludes it, but it carries CPU security fixes. Your call:
   keep the rule, or allow `intel-ucode` / `amd-ucode` as an exception.

## Decisions still open (marked in the files)

- `update-gate`: the adb command that tells whether the phone is on Wi-Fi.
- `sysupdate.d/*.transfer`: GitHub Releases of pianocode470/phone-dock-os as
  the download source; whether its redirects work with systemd-sysupdate.
- `repart.d/10-usr.conf`, `20-usr-b.conf`: 2 GB per slot is a placeholder
  until the first image is measured (the stick then needs 8 GB or more).
- `ci/size-budget.txt`: set after the first build.
- Signing in CI (secrets) versus on your own machine.
- Repo license: Apache-2.0 (chosen).

## Suggested reading order

1. `mkosi.conf`: packages, kernel modules, what gets stripped.
2. `mkosi.extra/usr/lib/phone-dock/phone-loop`: the kiosk itself.
3. `mkosi.extra/usr/lib/phone-dock/update-gate` and `sysupdate.d/`: updates.
4. `mkosi.extra/usr/lib/repart.d/`: what happens on first boot.
5. `.github/workflows/build.yml` and `ci/`: the checks before publishing.

## Needs a current systemd

The layout relies on recent systemd features (`root=dissect`, `L?` lines in
tmpfiles). Arch ships current systemd, so this is fine; it is the reason the
build uses an Arch tools tree instead of the CI runner's own tools.
