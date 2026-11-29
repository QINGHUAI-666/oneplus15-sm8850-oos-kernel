#!/bin/sh
# Package the hotfix module for KernelSU/Magisk.
# Usage: ./package.sh /path/to/oplus_bsp_sched_ext.ko
set -eu

DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
KO=${1:-}
[ -n "$KO" ] && [ -f "$KO" ] || { echo "usage: $0 /path/to/oplus_bsp_sched_ext.ko" >&2; exit 2; }

case "$KO" in
    *.ko) ;;
    *) echo "not a .ko: $KO" >&2; exit 2 ;;
esac

cp -f "$KO" "$DIR/oplus_bsp_sched_ext.ko"
chmod 755 "$DIR/post-fs-data.sh" "$DIR/service.sh" "$DIR/uninstall.sh"

echo "== module vermagic =="
modinfo -F vermagic "$DIR/oplus_bsp_sched_ext.ko" 2>/dev/null || true
echo "== expected (running kernel) =="
uname -r 2>/dev/null || true
echo
echo "Make sure the vermagic above starts with the kernel release you flashed."
echo "BTF section:"; readelf -S "$DIR/oplus_bsp_sched_ext.ko" 2>/dev/null | grep -E '\.BTF' || echo "  WARNING: no .BTF section"

cd "$DIR"
rm -f ../hmbird-btf-hotfix.zip
zip -q -r ../hmbird-btf-hotfix.zip module.prop post-fs-data.sh service.sh uninstall.sh oplus_bsp_sched_ext.ko
echo
echo "built: $(cd .. && pwd)/hmbird-btf-hotfix.zip"
