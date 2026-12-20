#!/bin/bash
# Record what was installed while pacman's database still exists (mkosi
# removes it later with CleanPackageMetadata=yes). CI reads these files for
# the allowlist check, the license manifest and the "anything changed?" check.
# `pacman` here is mkosi's wrapper, so it queries the image, not the build host.
set -euo pipefail

# Package names only, for allowlist.txt.
pacman -Qq | sort > "$OUTPUTDIR/packages.txt"

# Name and version, for the change check.
pacman -Q | sort > "$OUTPUTDIR/package-versions.txt"

# Name <TAB> licenses, for LICENSES.md.
pacman -Qi | awk -F' *: ' '
    /^Name/     { name = $2 }
    /^Licenses/ { print name "\t" $2 }
' | sort > "$OUTPUTDIR/licenses.tsv"
