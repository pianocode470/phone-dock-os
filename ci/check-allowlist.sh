#!/usr/bin/env bash
# Fail if the installed package set differs from allowlist.txt in any way:
# a new dependency, a renamed package or a removed one all need your review.
set -euo pipefail

out=${OUTDIR:-mkosi.output}
installed="$out/packages.txt"
approved=allowlist.txt

[[ -s $installed ]] || { echo "missing $installed (did the build run?)" >&2; exit 1; }

# Both sides sorted the same way (byte order), so locale never matters.
if diff -u <(grep -v '^#' "$approved" | sed '/^$/d' | LC_ALL=C sort) <(LC_ALL=C sort "$installed"); then
    echo "allowlist: installed packages match allowlist.txt ($(wc -l < "$installed") packages)"
    exit 0
fi

cat >&2 <<EOF

allowlist: the installed packages differ from allowlist.txt (diff above:
"-" = approved but not installed, "+" = installed but not approved).
Review the "+" lines; if they are expected, copy $installed over allowlist.txt
(keeping its header comments) and commit it.
EOF
exit 1
