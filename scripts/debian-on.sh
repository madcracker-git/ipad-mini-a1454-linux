#!/bin/bash
# Start the Debian desktop on the iPad (Linux already running, setup-debian.sh done once).
# A desktop that is open on the iPad is closed first.
set -euo pipefail; . "$(dirname "$0")/config.sh"
ipad "date -u -s '$(date -u '+%Y-%m-%d %H:%M:%S')' >/dev/null"      # Linux starts with its build time
ipad 'echo N > /sys/module/printk/parameters/ignore_loglevel; dmesg -n 1; cat > /root/enter-root.sh
if pidof Xorg >/dev/null; then echo "closing the open desktop"; pkill xfce4-session; sleep 4; pkill Xorg; sleep 2; fi
sh /root/enter-root.sh debian && chroot /mnt/debian /usr/bin/env -i TERM=linux /usr/local/bin/desktop' < "$HERE/scripts/ipad/enter-root.sh"
