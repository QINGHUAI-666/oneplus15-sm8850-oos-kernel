#!/usr/bin/env bash
# The snapshot repository does not contain the Oplus device-tree directory
# (kernel_platform/qcom/opensource/devicetree/oplus) nor the vendor symlink
# that the manifest layout normally provides. Fetch them from the upstream
# project at the revision pinned in oneplus_15.xml.
set -euo pipefail

KP="${1:-kernel_platform}"
SHA=5ab2a689ff87d7d28c511f1762cf41c1b90d965a
REPO=https://github.com/OnePlusOSS/android_kernel_modules_and_devicetree_oneplus_sm8850.git

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

echo "== sparse clone $REPO @ $SHA"
git clone -q --filter=blob:none --no-checkout "$REPO" "$TMP"
git -C "$TMP" sparse-checkout init --cone
git -C "$TMP" sparse-checkout set kernel_platform/qcom/opensource/devicetree/oplus
git -C "$TMP" fetch -q --depth 1 origin "$SHA"
git -C "$TMP" checkout -q FETCH_HEAD

mkdir -p "$KP/qcom/opensource/devicetree"
rm -rf "$KP/qcom/opensource/devicetree/oplus"
cp -a "$TMP/kernel_platform/qcom/opensource/devicetree/oplus" \
      "$KP/qcom/opensource/devicetree/oplus"

# Symlink that the manifest layout creates inside the soc-repo project.
ln -sfn ../../../../../qcom/opensource/devicetree \
        "$KP/soc-repo/arch/arm64/boot/dts/vendor"

test -f "$KP/soc-repo/arch/arm64/boot/dts/vendor/oplus/platform_map.bzl"
echo "oplus devicetree ready"
