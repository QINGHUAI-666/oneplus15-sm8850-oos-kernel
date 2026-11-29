#!/system/bin/sh
# Runs early (post-fs-data): init has already loaded vendor_dlkm modules by then.
# Strategy: wait for the stock module, unload it (refcnt must be 0), load the
# BTF-matched rebuild, then restart the hmbird service so it retries BPF load.

MODDIR=${0%/*}
KO="$MODDIR/oplus_bsp_sched_ext.ko"
LOG=/data/local/tmp/hmbird_hotfix.log

log() { echo "$(date '+%m-%d %H:%M:%S') $*" >> "$LOG"; }

[ -f "$KO" ] || { log "ERROR: missing $KO"; exit 1; }
log "post-fs-data start (kernel $(uname -r))"

# Wait until init has loaded the stock module (max ~30s).
i=0
while [ $i -lt 60 ]; do
    grep -q '^oplus_bsp_sched_ext ' /proc/modules && break
    sleep 0.5
    i=$((i+1))
done

if grep -q '^oplus_bsp_sched_ext ' /proc/modules; then
    ref=$(awk '$1=="oplus_bsp_sched_ext"{print $3}' /proc/modules)
    log "stock module loaded, refcnt=$ref"
    if [ "$ref" != "0" ]; then
        log "ERROR: refcnt != 0, refusing rmmod"
        exit 1
    fi
    rmmod oplus_bsp_sched_ext 2>>"$LOG" && log "rmmod ok" || { log "ERROR: rmmod failed"; exit 1; }
else
    log "stock module not loaded yet, will insmod directly"
fi

insmod "$KO" 2>>"$LOG" && log "insmod ok" || { log "ERROR: insmod failed"; exit 1; }

if [ -e /sys/kernel/btf/oplus_bsp_sched_ext ]; then
    log "BTF registered"
else
    log "ERROR: module BTF still missing (kernel/module mismatch?)"
fi

# Manager may have already crashed once; restart it so it retries.
stop oplusHmbirdBpfManager 2>/dev/null
start oplusHmbirdBpfManager 2>/dev/null
log "hmbird manager restart requested"
