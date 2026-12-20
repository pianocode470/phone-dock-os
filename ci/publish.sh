#!/usr/bin/env bash
# Prepare a release in ./publish:
#   PhoneDock_<v>_x86-64.efi                   new kernel image (sysupdate)
#   PhoneDock_<v>_x86-64.usr-x86-64.<uuid>.raw.zst   new /usr partition (sysupdate)
#   PhoneDock_<v>_x86-64.raw.xz                full disk image for balenaEtcher
#   SHA256SUMS, SHA256SUMS.gpg                 checksums, signed with your key
#   LICENSES.md, fingerprint.txt
# The stick refuses any download whose SHA256SUMS signature does not verify.
set -euo pipefail

: "${VERSION:?set VERSION}"
: "${SIGNING_KEY_ID:?set SIGNING_KEY_ID to the key that signs releases}"
out=${OUTDIR:-mkosi.output}
base="PhoneDock_${VERSION}_x86-64"

rm -rf publish && mkdir publish

cp "$out/$base.efi" publish/

usr=$(find "$out" -maxdepth 1 -name "$base.usr-x86-64.*.raw" -print -quit)
[[ -n $usr ]] || { echo "publish: no /usr partition file found for $VERSION" >&2; exit 1; }
zstd -q -19 -T0 "$usr" -o "publish/$(basename "$usr").zst"

xz -T0 -6 -c "$out/$base.raw" > "publish/$base.raw.xz"

cp LICENSES.md fingerprint.txt publish/

(cd publish && sha256sum "$base".* > SHA256SUMS)

# The passphrase arrives on stdin from the workflow's secret.
gpg --batch --yes --pinentry-mode loopback --passphrase-fd 0 \
    --local-user "$SIGNING_KEY_ID" \
    --detach-sign --output publish/SHA256SUMS.gpg publish/SHA256SUMS

gpg --verify publish/SHA256SUMS.gpg publish/SHA256SUMS
echo "publish: release files ready in ./publish"
