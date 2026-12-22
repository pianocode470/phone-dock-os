# Phone Dock OS

A bootable USB stick that turns any 64-bit UEFI PC into a full-screen display
for an Android phone: Samsung DeX on Samsung phones with One UI 8 or newer,
mirroring on any phone. The phone supplies the apps and the internet connection
(USB tethering); the PC supplies only the screen, keyboard, mouse and speakers.
The stick shows the laptop's battery on the phone, updates itself over the
tether, and a bad update falls back on its own.

Built from Arch Linux's official repositories with systemd's own tools: mkosi
builds the image, systemd-sysupdate updates it, systemd-boot counts boot tries.

## Make a stick

1. Download `PhoneDock_<version>_x86-64.raw.xz` from the latest
   [release](https://github.com/pianocode470/phone-dock-os/releases/latest).
2. Write it with balenaEtcher (the whole stick is overwritten). An 8 GB stick
   or larger: on first boot the stick adds a second 2 GB system slot for
   updates and a writable partition from the rest.
   - If Etcher says "Something went wrong… The writer process ended
     unexpectedly" after validating, the stick is usually fine: try booting it.
     If it doesn't boot, unpack the `.raw.xz` first (7-Zip, or `xz -dk`) and
     flash the plain `.raw`, or use Rufus in DD mode.
   - After a local build, `mkosi burn /dev/sdX` writes the stick directly
     (check the device with `lsblk` first).
3. Boot the computer from the stick with its boot menu key (often F12, F9 or
   Esc at power-on; on a Mac, hold Option and pick the EFI entry). UEFI only.
   The first start takes longer: the stick sets itself up.

## Set up the phone (once)

All in Settings, with Developer options turned on:

1. **USB debugging** on. The first time you plug in, tap **Allow** and tick
   **Always allow from this computer**. The stick keeps its key across updates.
2. **Disable adb authorization timeout** on. Otherwise Android forgets the
   stick after about a week without use and asks again.
3. **Default USB configuration: USB tethering.** The stick gets its network
   straight away, and the phone does not switch USB modes in the middle of a
   session (which would restart it).
4. **Auto Blocker** (Security and privacy) off: it blocks USB debugging.
   (Samsung only; other phones skip this step.)
5. **Let the laptop battery alerts pop up** (optional but recommended):
   in the phone's notification settings, find **Shell**, open its
   **Shell command** category and turn on pop-up style. Without it the
   alerts still arrive, with a sound, but don't pop up. This one setting
   covers the regular battery updates too, which is why those only come
   every 10% by default.

## Using it

While the stick starts, a progress bar shows how far along it is. Then plug
in the phone: its name appears, with two choices.

- **Desktop**: a separate desktop on the computer's screen while the phone
  keeps its own. Starts by itself after 5 seconds where it is Samsung DeX.
- **Mirror**: the phone's own screen; the phone's display turns off meanwhile.

Arrow keys or Tab choose, Enter starts, D and M start either one directly,
and S opens Settings.
**Right Ctrl+Q** (right Command+Q on a Mac) ends a session and comes back
here; unplugging does too. During a session, left Alt and the
Windows/Command key go to the phone, for its own shortcuts. The power button
shuts the computer down.

The status bar shows whether the phone is tethered, the laptop's battery,
and when an update is ready.

## Laptop battery

During a session the phone gets the laptop's battery as a "Laptop battery"
notification (in DeX's notification area, or the status bar in Mirror),
updated every 10% and when the charger is plugged in or out.

At each alert level (20%, 10% and 5% by default), while on battery:

- a separate "Laptop battery low" alert on the phone
- three beeps from the laptop's speakers
- the laptop screen dims and brightens three times

Below the last level the alert repeats every 2 minutes until the charger is
plugged in. The stick never shuts itself down.

All of this can be changed under **Settings** (S): each alert level (off or
5-50%), the repeat (off or every 1, 2 or 5 minutes), the beep, the flash,
how often the phone gets updates (every 5%, every 10% or alerts only), and
the auto-start countdown (off, 3, 5 or 10 seconds). Settings are kept on the
stick and survive updates.

## Which phones work

Any Android phone with USB debugging; Mirror works on all of them (sound
needs Android 11 or newer).

Desktop depends on the phone:

| Phone | Desktop |
| --- | --- |
| Samsung with One UI 8 (Android 16) or newer | Samsung DeX, the default |
| Other phones with Android 10 or newer | Experimental: not every phone can do it; Mirror is the default |
| Android 9 or older | Not available |

If Desktop fails on a phone, the stick switches to Mirror, says so, and
remembers that phone so Mirror is its default from then on. If Desktop
starts but stays blank, press Right Ctrl+Q and choose Mirror.

## Which computers work

- **64-bit x86 with UEFI.** Legacy-BIOS-only PCs and ARM machines won't boot it.
- **Intel graphics:** full support, including GPU video decoding
  (`libva-intel-driver` up to Haswell, `intel-media-driver` from Broadwell).
  Other GPUs decode on the CPU; dual-core CPUs are capped at 30 fps.
- **AMD graphics:** no GPU drivers (they need firmware blobs, which the stick
  doesn't ship); the screen may still work, slowly, through the firmware's
  framebuffer.
- **Sound:** most Intel HD Audio laptops. Newer Intel laptops whose audio
  needs firmware (SOF) may stay silent.
- **Chromebooks:** Intel models only, after switching on Developer Mode (which
  wipes the Chromebook) and using the alternative bootloader, or with full
  replacement UEFI firmware.

## Updates

Releases come from CI: every Monday, and whenever someone runs the **build**
workflow by hand (Actions → build → Run workflow on `main`). A release is
published only when the image changed and every check passed, and its
checksums are signed with the release key.

The stick checks for an update when the phone's tethering comes up and every
hour after that, but only while the phone is on **Wi-Fi** (never over mobile
data). It downloads into the spare system slot, verifies the signature, and
says "Update ready" in the status bar. The new version starts at the next
power-on. If it fails its health check three times, the stick goes back to
the previous version.

## Troubleshooting

- **Logs:** the last three session logs are in `/var/lib/kiosk/logs` on the
  stick's writable partition (readable by mounting the stick on another Linux
  machine). A session that stops with an error also says so on screen.
- **Desktop marked "Didn't work here":** the stick remembers phones where
  Desktop failed in `/var/lib/kiosk/no-desktop`; Desktop can still be picked
  by hand, and deleting a phone's line from that file resets it.
- **No update arriving:** the phone must be tethered and on Wi-Fi. Flashing
  the latest release onto the stick always works.

## Security

- Read-only system partition, no SSH, no listening services, no package
  manager, and no Wi-Fi or Bluetooth drivers.
- The root account is locked; the kiosk user has no sudo. No console besides
  the kiosk offers a login.
- Updates are accepted only when signed with the release key baked into the
  image.
- The battery watcher runs as the kiosk user; settings are parsed as numbers
  from fixed lists, never run.
- Turning off Samsung's Auto Blocker is the cost of USB debugging; only
  computers you have allowed can connect.
- Any USB keyboard plugged into the computer types into the phone. That is how
  a laptop's keyboard works here, but it also means a gadget pretending to be a
  keyboard could type into an unlocked phone.

## Repo layout

```
mkosi.conf                 distribution, packages, kernel modules and command line
mkosi.version              image version = UTC build time
mkosi.repart/              partitions in the built image (ESP, /usr slot A)
mkosi.postinst.d/          record packages/licenses; move PAM config into /usr
mkosi.finalize.d/          factory copy of /etc; list modules, programs, VA-API
                           drivers and root's lock state for CI
mkosi.extra/               files copied into the image:
  boot/loader/loader.conf      boot menu hidden; newest good version boots
  usr/lib/phone-dock/          phone-loop (the phone screen), lib.sh (settings and
                               battery), battery-watch, boot-splash, update-gate,
                               health-check
  usr/lib/repart.d/            first-boot partitioning: slot B + writable root
  usr/lib/sysupdate.d/         what an update downloads, and from where
  usr/lib/systemd/...          units (boot progress, update check, health check),
                               autologin, networkd, journald, logind, presets
  usr/lib/udev/rules.d/        adb access for any Android phone; update on tether
  usr/lib/sysusers.d/          the kiosk user
  usr/lib/tmpfiles.d/          /etc links, kiosk home, saved sound levels, DNS
allowlist.txt              approved installed packages (the full set)
release-signing-key.asc    public key that signs releases (for checking by hand)
ci/                        allowlist, license (+ reviewed exceptions), required
                           pieces, size, boot test, change check, publishing
.github/workflows/build.yml  weekly and manual builds, checks, signed release
README.md, REVIEW.md       this file; review notes, open decisions and hardware tests
```

## Build and test locally

```
mkosi --force build     # image and split update files in mkosi.output/
mkosi vm                # boot it in a UEFI VM
```

For a debug shell in the VM, copy `mkosi.local.conf.example` to
`mkosi.local.conf` (local test builds only, never for a real stick).

## Maintaining it

- **Package changes:** when an Arch update adds or drops a dependency, CI stops
  at the allowlist check and prints the difference. Review it, update
  `allowlist.txt`, and commit.
- **License labels:** packages whose license field is "custom" or
  `LicenseRef-*` need a reviewed line in `ci/license-exceptions.txt`; anything
  that forbids commercial use always fails.
- **Signing key:** CI signs with repository secrets `RELEASE_SIGNING_KEY` and
  `RELEASE_SIGNING_KEY_PASSPHRASE` and variable `RELEASE_SIGNING_KEY_ID`. The
  public half is in `mkosi.extra/usr/lib/systemd/import-pubring.gpg` (the stick
  trusts only that key) and `release-signing-key.asc`.
- **A fork** points updates at its own repo in
  `mkosi.extra/usr/lib/sysupdate.d/10-usr.transfer` and `20-uki.transfer`,
  uses its own signing key, and must be public so sticks can download releases.

## Licensing

Apache-2.0 (see LICENSE), except the files marked "adapted from
systemd/particleos", which stay LGPL-2.1-or-later (see NOTICE).
