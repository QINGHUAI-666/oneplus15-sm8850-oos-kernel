#!/usr/bin/env bash
# A few plain files from the upstream root project are missing in the snapshot
# (not symlinks). Fetch them at the revision pinned in oneplus_15.xml.
set -euo pipefail

ROOT="${1:-.}"
SHA=5ab2a689ff87d7d28c511f1762cf41c1b90d965a
BASE="https://raw.githubusercontent.com/OnePlusOSS/android_kernel_modules_and_devicetree_oneplus_sm8850/$SHA"

FILES=(
    kernel_platform/oplus/bazel/oplus_modules_variant.bzl
    kernel_platform/oplus/dts_check/dts_check.py
    kernel_platform/oplus/dts_check/parameter.list
    kernel_platform/oplus/prebuild/local_add_vendor_boot.txt
    kernel_platform/oplus/prebuild/local_add_vendor_dlkm.txt
)

for f in "${FILES[@]}"; do
    dest="$ROOT/$f"
    if [ -e "$dest" ]; then
        echo "keep $f"
        continue
    fi
    mkdir -p "$(dirname "$dest")"
    curl -fsSL --http1.1 "$BASE/$f" -o "$dest"
    echo "fetched $f"
done
