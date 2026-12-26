#!/bin/bash
# Once: copy the running system from the iPad to the machine, share it back over the cable,
# and install the XFCE desktop there. About 340 packages. The iPad's own storage is not used.
set -euo pipefail; . "$(dirname "$0")/config.sh"
vm 'test -z "$(ls -A /srv/ipad-root)"' || die "/srv/ipad-root is not empty: it is the iPad's live system, not overwriting it"
ipad 'cd / && tar -cf - --exclude=./dev --exclude=./proc --exclude=./sys --exclude=./run --exclude=./tmp --exclude=./newroot . 2>/dev/null' \
    | vm 'sudo tar -C /srv/ipad-root --numeric-owner -xpf -'
vm 'cd /srv/ipad-root && sudo mkdir -p dev proc sys run tmp && sudo chmod 1777 tmp && sudo exportfs -ra'
ipad 'cat > /root/enter-root.sh && sh /root/enter-root.sh' < "$HERE/scripts/ipad/enter-root.sh"
curl -fsSL "https://raw.githubusercontent.com/felipelpmelo/Project-Cascadia/$FORK_COMMIT/tools/desktop/xfce-setup.sh" \
    | ipad 'cat > /mnt/pc/root/xfce-setup.sh'
ipad 'chroot /mnt/pc /bin/sh -c "apk update && sh /root/xfce-setup.sh"'
