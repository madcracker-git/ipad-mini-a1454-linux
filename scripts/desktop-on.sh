#!/bin/bash
# Start the XFCE desktop on the iPad (Linux already running, setup-desktop.sh done once).
set -euo pipefail; . "$(dirname "$0")/config.sh"
ipad 'echo N > /sys/module/printk/parameters/ignore_loglevel; dmesg -n 1
cat > /root/enter-root.sh; sh /root/enter-root.sh && chroot /mnt/pc /bin/sh -l -c "
pidof udevd >/dev/null || { udevd --daemon; udevadm trigger --action=add; udevadm settle -t 10; }
export HOME=/root; cd /root; desktop"' < "$HERE/scripts/ipad/enter-root.sh"
