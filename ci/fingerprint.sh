#!/usr/bin/env bash
# Decide whether this build is worth publishing. The fingerprint covers every
# package version plus every config file that goes into the image; if it
# matches the latest release, publishing is skipped, so the stick never
# downloads an identical image over the phone's connection.
# Writes fingerprint.txt and prints "changed=true|false" for GitHub Actions.
set -euo pipefail

out=${OUTDIR:-mkosi.output}

{
    cat "$out/package-versions.txt"
    git ls-files -s -- mkosi.conf mkosi.version mkosi.repart mkosi.extra mkosi.postinst.d mkosi.finalize.d
} | sha256sum | cut -d' ' -f1 > fingerprint.txt

previous=""
if gh release download --pattern fingerprint.txt --output previous-fingerprint.txt --clobber 2>/dev/null; then
    previous=$(cat previous-fingerprint.txt)
fi

if [[ $(cat fingerprint.txt) == "$previous" ]]; then
    echo "fingerprint: nothing changed since the latest release" >&2
    echo "changed=false"
else
    echo "fingerprint: packages or config changed since the latest release" >&2
    echo "changed=true"
fi
