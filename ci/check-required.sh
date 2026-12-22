#!/usr/bin/env bash
# Fail if anything the stick cannot live without is missing from the image:
# both tethering drivers (an update without them would cut the stick off from
# its only network), the GPU video decoders, and every program the stick's
# own scripts and services call.
set -euo pipefail

out=${OUTDIR:-mkosi.output}
status=0

for mod in rndis_host cdc_ncm cdc_ether usbnet; do
    grep -qx "$mod" "$out/modules.txt" || { echo "required: missing kernel module $mod" >&2; status=1; }
done

# Programs the stick runs. Keep this in step with the scripts in
# mkosi.extra/usr/lib/phone-dock/ and the units: the image has no grep, awk
# or other extras, so anything a script calls must be listed here.
#   phone session: cage scrcpy adb, plus head nproc mkdir mv timeout stty setterm readlink
#   battery watch: aplay (beeps) busctl (screen flash) flock sort
#   update-gate:   basename readlink stat runuser env touch,
#                  systemd-networkd-wait-online systemd-sysupdate gpg
#   health-check:  findmnt systemctl seq sleep    boot screen: systemctl stty sleep
#   autologin:     agetty        sound levels: alsactl
for bin in cage scrcpy adb head nproc mkdir mv timeout stty setterm readlink \
           basename readlink stat runuser env touch \
           systemd-networkd-wait-online systemd-sysupdate gpg \
           findmnt systemctl seq sleep agetty alsactl aplay busctl flock sort; do
    grep -qx "$bin" "$out/binaries.txt" || { echo "required: missing program $bin" >&2; status=1; }
done

# GPU video decoding for Intel graphics: older (i965) and 2014 onward (iHD).
for drv in i965 iHD; do
    grep -qx "${drv}_drv_video.so" "$out/va-drivers.txt" || { echo "required: missing VA-API driver $drv" >&2; status=1; }
done

# Nobody can log in as root.
if [[ $(cat "$out/root-account.txt" 2>/dev/null) != locked ]]; then
    echo "required: the root account is not locked" >&2
    status=1
fi

# No radios: these must stay out.
for mod in btusb cfg80211 mac80211; do
    if grep -qx "$mod" "$out/modules.txt"; then
        echo "required: radio module $mod should not be in the image" >&2
        # Name the kept modules that need it (mkosi adds dependencies back).
        if [[ -s $out/modules.dep ]]; then
            grep -E "[ /]${mod}\.ko(\.[a-z0-9]+)?( |$)" "$out/modules.dep" \
                | sed -E 's/:.*//; s|.*/||; s/\.ko(\.[a-z0-9]+)?$//' \
                | sed "s/^/required:   needed by /" >&2 || true
        fi
        status=1
    fi
done

(( status == 0 )) && echo "required: tethering drivers, GPU video decoders and every program the scripts call are present; root is locked; no radio modules"
exit "$status"
