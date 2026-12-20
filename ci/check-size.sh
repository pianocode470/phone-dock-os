#!/usr/bin/env bash
# Report the size of the update payload and fail if it grows past the budget
# in ci/size-budget.txt (bytes of the uncompressed /usr tree; 0 = report only,
# until the first build sets a real number).
set -euo pipefail

out=${OUTDIR:-mkosi.output}
budget=$(grep -v '^#' ci/size-budget.txt | head -n1)
usr_bytes=$(cat "$out/usr-bytes.txt")

human() { numfmt --to=iec --suffix=B "$1"; }

echo "size: /usr tree is $(human "$usr_bytes")"
for f in "$out"/*.efi "$out"/*.usr-*.raw; do
    [[ -e $f ]] && echo "size: $(basename "$f") is $(human "$(stat -c %s "$f")")"
done

if (( budget > 0 && usr_bytes > budget )); then
    echo "size: /usr is over the budget of $(human "$budget"); find what grew (compare packages.txt with the last release)" >&2
    exit 1
fi
