#!/system/bin/sh
# Uninstall helper: nothing to undo on disk (the module is loaded at runtime
# and a reboot restores the stock vendor_dlkm module). Just restart the
# manager so it goes back to the stock module's state on next boot.

LOG=/data/local/tmp/hmbird_hotfix.log
echo "$(date '+%m-%d %H:%M:%S') uninstall: reboot restores stock module" >> "$LOG"
