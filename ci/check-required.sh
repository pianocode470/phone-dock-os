#!/usr/bin/env bash
# Fail if anything the stick cannot live without is missing from the image:
# both tethering drivers (an update without them would cut the stick off from
# its only network) and the programs the phone session needs.
set -euo pipefail

out=${OUTDIR:-mkosi.output}
status=0

for mod in rndis_host cdc_ncm cdc_ether usbnet; do
    grep -qx "$mod" "$out/modules.txt" || { echo "required: missing kernel module $mod" >&2; status=1; }
done

for bin in cage scrcpy adb systemd-sysupdate gpg agetty; do
    grep -qx "$bin" "$out/binaries.txt" || { echo "required: missing program $bin" >&2; status=1; }
done

# No radios: these must stay out.
for mod in btusb cfg80211 mac80211; do
    if grep -qx "$mod" "$out/modules.txt"; then
        echo "required: radio module $mod should not be in the image" >&2
        status=1
    fi
done

(( status == 0 )) && echo "required: tethering drivers and phone-session programs present; no radio modules"
exit "$status"
