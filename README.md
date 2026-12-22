# Phone Dock OS

A bootable USB stick that turns any 64-bit UEFI PC into a full-screen Samsung
DeX monitor for a Galaxy phone. The phone supplies the desktop and the internet
connection (USB tethering); the PC supplies only the screen, keyboard and mouse.
The stick updates itself over the tether, and a bad update falls back on its own.

Built from Arch Linux's official repositories with systemd's own tools: mkosi
builds the image, systemd-sysupdate updates it, systemd-boot counts boot tries.

## Repo layout

```
mkosi.conf                 distribution, packages, kernel command line, output
mkosi.version              image version = UTC build time
mkosi.repart/              partitions in the built image (ESP, /usr slot A)
mkosi.postinst.d/          record packages/licenses; move PAM config into /usr
mkosi.finalize.d/          factory copy of /etc; list modules and programs for CI
mkosi.extra/               files copied into the image:
  boot/loader/loader.conf      boot menu hidden; newest good version boots
  usr/lib/phone-dock/          phone-loop (kiosk), update-gate, health-check
  usr/lib/repart.d/            first-boot partitioning: slot B + root/data
  usr/lib/sysupdate.d/         what an update downloads, and from where
  usr/lib/systemd/...          units, autologin, networkd, journald, logind, presets
  usr/lib/udev/rules.d/        adb access; start update check on tether
  usr/lib/sysusers.d/          the kiosk user
  usr/lib/tmpfiles.d/          /etc links, kiosk home, resolv.conf
allowlist.txt              approved installed packages (full set)
release-signing-key.asc    public key that signs releases (for checking by hand)
ci/                        allowlist, license, required-pieces, size, boot test,
                           change check, signing and publishing scripts
.github/workflows/build.yml  weekly build + checks + signed release
```

## One-time setup

The repo must be **public**: the stick downloads updates from its GitHub
releases without logging in. Nothing secret lives in the repo (the signing
key's private half stays in your keyring and in CI secrets).

1. **Create the release signing key** (on your own machine):
   ```
   gpg --quick-generate-key "Phone Dock OS releases" ed25519 sign never
   gpg --export <KEY-ID> > mkosi.extra/usr/lib/systemd/import-pubring.gpg
   ```
   The stick trusts only this key: it replaces systemd's default keyring.
2. **Point updates at your repo:** replace `OWNER` in
   `mkosi.extra/usr/lib/sysupdate.d/10-usr.transfer` and `20-uki.transfer`.
3. **Give CI the key** (if CI signs releases; the alternative is signing on your
   own machine): repository secrets `RELEASE_SIGNING_KEY` (the armored private
   key) and `RELEASE_SIGNING_KEY_PASSPHRASE`, and repository variable
   `RELEASE_SIGNING_KEY_ID`.
4. **First CI run:** it stops at the allowlist check and prints every installed
   package. Review the list, replace `allowlist.txt` with it, and set
   `ci/size-budget.txt` to the reported size plus about 10%.

## Build and test locally

```
mkosi --force build     # image and split update files in mkosi.output/
mkosi vm                # boot it in a UEFI VM
```

For a debug shell in the VM, copy `mkosi.local.conf.example` to
`mkosi.local.conf` (local test builds only, never for a real stick).

## Make a stick

Write `PhoneDock_<version>_x86-64.raw.xz` from a release with balenaEtcher,
or run `mkosi burn /dev/sdX` after a local build (check the device with `lsblk`
first: the whole stick is overwritten). On first boot the stick partitions the
rest of itself; after that it updates on its own.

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

While the stick starts, a progress bar shows how far along it is (the very
first start takes longer: it sets up the stick). Then plug in the phone: its
name appears, with two choices.

- **Desktop**: a separate desktop on the computer's screen while the phone
  keeps its own. Starts by itself after 5 seconds where it is Samsung DeX.
- **Mirror**: the phone's own screen; the phone's display turns off meanwhile.

Arrow keys or Tab choose, Enter starts, D and M start either one directly,
and S opens Settings.
**Right Ctrl+Q** (right Command+Q on a Mac) ends a session and comes back
here; unplugging does too. During a session, left Alt and the
Windows/Command key go to the phone, for its own shortcuts.

## Laptop battery

The status bar shows the laptop's battery. During a session the phone gets
it too, as a "Laptop battery" notification (in DeX's notification area, or
the status bar in Mirror), updated every 10% and when the charger is plugged
in or out.

At each alert level (20%, 10% and 5% by default), while on battery:

- a separate "Laptop battery low" alert on the phone
- three beeps from the laptop's speakers
- the laptop screen dims and brightens three times

Below the last level the alert repeats every 2 minutes until the charger is
plugged in. The stick never shuts itself down.

All of this can be changed under **Settings** (S): each alert level (off or
5-50%), the repeat (off or every 1, 2 or 5 minutes), the beep, the flash,
how often the phone gets updates (every 5%, every 10% or alerts only), and
the auto-start countdown. Settings are kept on the stick and survive updates.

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

## Licensing

Apache-2.0 (see LICENSE), except the files marked "adapted from
systemd/particleos", which stay LGPL-2.1-or-later (see NOTICE).
