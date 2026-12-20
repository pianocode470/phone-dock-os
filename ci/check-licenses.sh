#!/usr/bin/env bash
# Write LICENSES.md from the licenses of every installed package, and fail on
# any license that does not clearly allow commercial use.
#   - non-commercial or proprietary terms: always fail
#   - "custom" or LicenseRef-* (no standard identifier): fail unless the
#     package is listed in ci/license-exceptions.txt after a manual review
set -euo pipefail

out=${OUTDIR:-mkosi.output}
tsv="$out/licenses.tsv"
exceptions=ci/license-exceptions.txt
md=LICENSES.md

[[ -s $tsv ]] || { echo "missing $tsv (did the build run?)" >&2; exit 1; }

reviewed() { grep -qx "$1" <(grep -v '^#' "$exceptions" | awk '{print $1}'); }

status=0
{
    echo "# Licenses"
    echo
    echo "Every package in this release and its license, as recorded by Arch Linux."
    echo
    echo "| Package | License |"
    echo "| --- | --- |"
    while IFS=$'\t' read -r name licenses; do
        echo "| $name | $licenses |"
    done < "$tsv"
} > "$md"

while IFS=$'\t' read -r name licenses; do
    if grep -Eqi 'noncommercial|-nc-|proprietary|unknown' <<<"$licenses"; then
        echo "license: $name has terms that block commercial use: $licenses" >&2
        status=1
    elif grep -Eqi '(^| )custom|licenseref-' <<<"$licenses" && ! reviewed "$name"; then
        echo "license: $name has a non-standard license ($licenses); review it and add it to $exceptions" >&2
        status=1
    fi
done < "$tsv"

(( status == 0 )) && echo "licenses: all $(wc -l < "$tsv") packages allow commercial use; wrote $md"
exit "$status"
