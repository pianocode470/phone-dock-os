# Review notes

The first CI build (2026-12-20) built cleanly and stopped at the package
allowlist, as planned: 265 packages, a 576 MB compressed /usr partition and a
668 MB stick image.

## Round 2: scrcpy reliability (2026-12-20)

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
