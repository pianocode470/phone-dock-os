#!/bin/bash
# Keep a copy of /etc inside /usr/share/factory/etc. On the stick, /etc lives
# on the writable root partition, and systemd-tmpfiles links the needed
# pieces back from this factory copy (see usr/lib/tmpfiles.d/etc.conf), so
# each update's /etc defaults travel with its /usr partition.
# SPDX-License-Identifier: LGPL-2.1-or-later (adapted from systemd/particleos)
set -euo pipefail

mkdir -p "$BUILDROOT/usr/share/factory/"
cp --archive --no-target-directory --update=none "$BUILDROOT/etc" "$BUILDROOT/usr/share/factory/etc"
