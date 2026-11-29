#!/system/bin/sh
# Runs at late_start (after boot). Fallback + verification.
# Only touches the module if the BTF node is missing (i.e. the early
# hotswap did not take effect).

MODDIR=${0%/*}
KO="$MODDIR/oplus_bsp_sched_ext.ko"
LOG=/data/local/tmp/hmbird_hotfix.log

log() { echo "$(date '+%m-%d %H:%M:%S') $*" >> "$LOG"; }

# Wait for boot to settle so the manager and module state are final.
i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 120 ]; do
    sleep 1
    i=$((i+1))
done
sleep 2

if [ ! -e /sys/kernel/btf/oplus_bsp_sched_ext ]; then
    log "service.sh: BTF node missing, retrying hotswap"
    rmmod oplus_bsp_sched_ext 2>>"$LOG"
    sleep 1
    insmod "$KO" 2>>"$LOG" && log "service.sh: insmod ok" || log "service.sh: insmod failed"
    if [ -e /sys/kernel/btf/oplus_bsp_sched_ext ]; then
        log "service.sh: BTF registered"
    else
        log "service.sh: BTF still missing"
    fi
else
    log "service.sh: BTF already registered"
fi

# Give the manager another chance if it previously gave up.
state=$(cat /proc/oplus_hmbird/manager_hb_stat 2>/dev/null | grep -c 'state: idle')
load_ret=$(awk '$1=="hmbird_II"{print $4}' /proc/oplus_hmbird/scene_stat 2>/dev/null)
log "service.sh: load_ret=$load_ret"
if [ "$load_ret" != "1" ]; then
    stop oplusHmbirdBpfManager 2>/dev/null
    start oplusHmbirdBpfManager 2>/dev/null
    log "service.sh: manager restarted"
fi
