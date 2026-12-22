# Review notes

What changed in each round, what is still to decide, and what needs testing on
real hardware. The design doc ("Phone dock OS design") carries the full design.

## Status (2026-12-22)

- CI builds, checks and boots the image in a VM. Releases, all signed with the
  release key: v202612210043 (rounds 1-2), v202612211115 (round 3) and
  v202612220720 (round 4). The scheduled build on 2026-12-21 found nothing
  changed and published nothing, as intended.
- A stick written from v202612210043 booted on real hardware and worked with
  the S23 Ultra.
- Not yet tried on hardware: rounds 3 and 4, and a self-update. A stick on an
  older release, tethered with the phone on Wi-Fi, should pick up the newest
  one, which tests both at once.
- Each update downloads about 510 MB (the 419 MB /usr image and the 90 MB
  boot image); the stick image is 495 MB compressed.

## Round 1: first build (2026-12-20)

The first CI build built cleanly and stopped at the package allowlist, as
planned: 265 packages, a 576 MB compressed /usr partition and a 668 MB stick
image.

## Round 2: scrcpy reliability and CI fixes (2026-12-20)

- **GPU video decoding.** scrcpy 5.1 uses VA-API automatically when a driver is
  installed and falls back to the CPU otherwise. Added `libva-intel-driver`
  (older Intel, up to Haswell) and `intel-media-driver` (Broadwell, 2014, on).
  Arch builds `libva-intel-driver` from a community fork
  (irql-notlessorequal/intel-vaapi-driver); approved. This also settles the
  Mesa question: GPU decoding needs Mesa's EGL, so Mesa stays.
- **Sound.** Added `alsa-utils`: alsa-restore sets sane levels on first boot
  and remembers them in /var/lib/alsa.
- **sdl2-compat** is off the package list: scrcpy 5.1 uses SDL3. It stays
  installed for now because Arch's ffmpeg requires it (slimming pass).
- **phone-loop v3:** scrcpy shortcuts moved to right Ctrl/Command so left Alt
  and Super reach DeX; DeX apps move to the phone instead of closing when a
  session ends; session logs (last three) and an error notice on the waiting
  screen; clear messages for "tap Allow" and "USB debugging off?"; one
  automatic restart when the phone drops off USB for a moment.
- **Fixed:** `update-gate` called grep, which the stick does not have, so the
  Wi-Fi check could never pass and updates would never download. CI now checks
  that every program the scripts call is in the image.
- **Licenses:** 26 packages with "custom" or `LicenseRef-` labels reviewed by
  hand; all allow commercial use (`ci/license-exceptions.txt`).
- **No radios, for real:** `cfg80211` came back as a dependency of
  `rtl8723bs` (a Wi-Fi driver in drivers/staging) and `batman-adv` (Wi-Fi
  mesh). Both folders are excluded now, and CI names the module that pulls a
  radio stack back in.
- **Root locked** (`RootPassword=hashed:!*`), checked by CI (only "locked" or
  "not locked" is recorded).
- **Boot test fixes:** mkosi's VM console is hvc0, so the test no longer adds
  `console=ttyS0`; the health check also runs on every normal boot (it was
  only pulled in by boot-complete.target, which needs a boot counter); a
  failed boot test prints the end of the VM console.

## Round 3: full-screen screens and any Android phone (2026-12-21)

- **phone-loop v4:** a full-screen console screen (header, status bar, mode
  cards), phone name from the phone itself, a 5-second countdown before the
  default mode starts, arrow keys/Tab/Enter plus D and M, Right Ctrl+Q hint.
- **Desktop by phone:** Samsung DeX on One UI 8 / Android 16 or newer;
  experimental on other Android 10+ phones (Mirror is their default); not
  offered before Android 10. A Desktop failure switches to Mirror and is
  remembered per phone (/var/lib/kiosk/no-desktop).
- **Any Android phone:** the udev rule now matches the USB debugging
  interface (ff/42/01) instead of Samsung's vendor ID, as systemd 258+ does.
- **Boot progress screen** (phone-dock-splash.service, boot-splash): from
  early boot until the kiosk starts; progress from systemd's startup jobs,
  with a note on the first start. getty@tty1 stops it just before starting.
- **Kernel command line:** loglevel=3, systemd.show_status=error,
  vt.global_cursor_default=0 and fbcon=font:TER16x32 (Arch's kernels include
  the Terminus 16x32 font but only pick it above 1920x1080).

## Round 4: laptop battery alerts and Settings (2026-12-22)

- **battery-watch:** runs as the kiosk user in the background of its
  session (started by phone-loop, one copy kept by flock). Posts a "Laptop
  battery" notification to the phone with `cmd notification post` (Android's
  "Shell command" channel, default importance) every 10% and on charger
  changes; at each alert level (20/10/5% by default) a separate alert, three
  beeps (aplay, 1 kHz square wave) and three screen dims (logind
  SetBrightness on the session); repeats below the last level every 2 min.
  No auto-shutdown.
- **Settings screen (S):** alert levels, repeat, beep, flash, phone update
  step, auto-start countdown. Stored in /var/lib/kiosk/settings.conf, parsed
  strictly as key=number against fixed lists, never run.
- **Status bar:** battery level and time left (yellow at or below the first
  alert level); shortened on narrow screens.

## To test on real hardware

- **Self-update over tethering** (the first real test of the GitHub Releases
  download): phone tethered and on Wi-Fi, "Update ready" in the status bar
  once about 510 MB has downloaded, the new version after a restart.
- Battery alerts on the S23: do they pop up after the Shell setting, and
  what is the exact menu path? Beeps audible during a DeX session with
  sound playing? Screen flash visible?
- Boot progress screen: shows, moves, and hands over cleanly to the phone screen.
- Phone screen at the larger font: readable, nothing cut off.
- A non-Samsung phone (Desktop experimental, Mirror default).
- Sound comes from the speakers (not HDMI) at a usable level, and whether the
  phone's volume buttons change it.
- DeX when the phone auto-locks: does the lock screen appear on the PC?
- Default USB configuration "USB tethering" when the phone is locked at plug-in.
- GPU decoding is in use: the session log in /var/lib/kiosk/logs shows
  "Video decoding: vaapi", or a line saying it fell back to software.
- `--keyboard=uhid` against the default, for DeX shortcuts and symbols
  (quickest to try on Omarchy first).
- The Wi-Fi check (`cmd wifi status`, "connected to") on the S23.
- An AMD laptop: does the screen still come up through the firmware framebuffer?

## Decisions still open

- **Slimming pass:** most of the 271 packages come from Arch's full ffmpeg
  (encoders, Blu-ray, Vulkan, Python via VapourSynth). Options: prune with a
  check that every library scrcpy, cage and adb load stays, or build a minimal
  ffmpeg from upstream source in CI. This also sets the size budget
  (`ci/size-budget.txt`, report-only for now) and the slot size (2 GB each).
- **CPU microcode:** a closed firmware blob, so the no-firmware rule excludes
  it, but it carries CPU security fixes. Keep the rule, or allow
  `intel-ucode` / `amd-ucode` as an exception.
- **LGPL files:** ten files adapted from ParticleOS (partition, update and
  first-boot config, plus two build scripts) stay LGPL-2.1-or-later; they
  could be rewritten so the repo is Apache-2.0 only.
- **nftables** default-deny firewall: one more package for defence in depth.
- **USBGuard:** allow keyboards present at boot, ask before accepting new ones
  (against devices pretending to be keyboards).
- **USB drives on the computer:** not opened today. Options discussed: copy
  files to the phone over adb (no new software), or a small file server on
  the tether link for live browsing in My Files.

## Suggested reading order

1. `mkosi.conf`: packages, kernel modules, what gets stripped.
2. `mkosi.extra/usr/lib/phone-dock/phone-loop`: the phone screen and sessions.
3. `mkosi.extra/usr/lib/phone-dock/lib.sh` and `battery-watch`: settings and
   battery alerts.
4. `mkosi.extra/usr/lib/phone-dock/boot-splash`: the boot progress screen.
5. `mkosi.extra/usr/lib/phone-dock/update-gate` and `sysupdate.d/`: updates.
6. `mkosi.extra/usr/lib/repart.d/`: what happens on first boot.
7. `.github/workflows/build.yml` and `ci/`: the checks before publishing.

## Needs a current systemd

The layout relies on recent systemd features (`root=dissect`, `L?` lines in
tmpfiles, the Android debugging uaccess rule from 258). Arch ships current
systemd, so this is fine; it is the reason the build uses an Arch tools tree
instead of the CI runner's own tools.
