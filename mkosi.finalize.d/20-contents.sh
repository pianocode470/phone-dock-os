#!/bin/bash
# List what ended up in the final tree, after module filtering and
# RemoveFiles=, so CI can check the required pieces are present.
set -euo pipefail

find "$BUILDROOT/usr/lib/modules" -name '*.ko*' -printf '%f\n' \
    | sed -E 's/\.ko(\.[a-z0-9]+)?$//' | sort -u > "$OUTPUTDIR/modules.txt"

# Whether root is locked ("!" or "*" in its password field). Only the verdict
# is written, never the field itself.
root_state="not locked"
while IFS=: read -r name pw _; do
    if [[ $name == root ]]; then
        [[ $pw == '!'* || $pw == '*'* ]] && root_state=locked
        break
    fi
done < "$BUILDROOT/etc/shadow"
echo "$root_state" > "$OUTPUTDIR/root-account.txt"

# Which module needs which, so CI can name what pulled a radio stack back in.
cat "$BUILDROOT"/usr/lib/modules/*/modules.dep > "$OUTPUTDIR/modules.dep" 2>/dev/null || : > "$OUTPUTDIR/modules.dep"

# /usr/lib/systemd too: some tools (systemd-sysupdate on some versions) live there.
find "$BUILDROOT/usr/bin" "$BUILDROOT/usr/lib/systemd" -maxdepth 1 \( -type f -o -type l \) -printf '%f\n' \
    | sort -u > "$OUTPUTDIR/binaries.txt"

# VA-API drivers (GPU video decoding), e.g. i965_drv_video.so, iHD_drv_video.so.
if [[ -d $BUILDROOT/usr/lib/dri ]]; then
    find "$BUILDROOT/usr/lib/dri" -maxdepth 1 -name '*_drv_video.so' -printf '%f\n' | sort -u
fi > "$OUTPUTDIR/va-drivers.txt"

du -sb "$BUILDROOT/usr" | cut -f1 > "$OUTPUTDIR/usr-bytes.txt"
