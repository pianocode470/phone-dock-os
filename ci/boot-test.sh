#!/usr/bin/env bash
# Boot the freshly built image in a QEMU VM with UEFI firmware and wait for
# the health check to pass. Ephemeral, so the image that gets published is
# never modified by the test boot (first-boot partitioning happens on a copy).
set -euo pipefail

: "${VERSION:?set VERSION to the image version that was built}"
log=boot-test.log
deadline=$((SECONDS + 600))

# mkosi's VM console is hvc0 (it adds console=hvc0 itself). Do not add
# another console= here: the last one wins, and the health check's message
# would go to a port this log does not capture.
mkosi --image-version="$VERSION" \
      --ephemeral=yes \
      --console=read-only \
      --kernel-command-line-extra="systemd.journald.forward_to_console=1" \
      vm > "$log" 2>&1 &
vm=$!
trap 'kill "$vm" 2>/dev/null || true' EXIT

# On failure, show the end of the VM console in the job output (colour codes
# removed), so the cause is visible without downloading the build reports.
show_console() {
    echo "::group::Last 200 lines of the VM console"
    tail -n 200 "$log" | sed -E 's/\x1b\[[0-9;?]*[A-Za-z]//g; s/\r//g'
    echo "::endgroup::"
}

while (( SECONDS < deadline )); do
    if grep -q "phone-dock-health: ok" "$log"; then
        echo "boot-test: image booted and passed the health check"
        exit 0
    fi
    if grep -q "phone-dock-health: FAILED" "$log"; then
        grep "phone-dock-health" "$log" >&2
        show_console
        echo "boot-test: health check failed (full console log in $log)" >&2
        exit 1
    fi
    if ! kill -0 "$vm" 2>/dev/null; then
        show_console
        echo "boot-test: VM exited before the health check ran (see $log)" >&2
        exit 1
    fi
    sleep 5
done

show_console
echo "boot-test: timed out after 10 minutes (see $log)" >&2
exit 1
