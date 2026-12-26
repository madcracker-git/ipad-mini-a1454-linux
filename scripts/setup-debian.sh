#!/bin/bash
# Once: build Debian 13 for the iPad inside the virtual machine (about 10 minutes, 2 GB).
#   setup-debian.sh [Time/Zone]     for example Asia/Kolkata
set -euo pipefail; . "$(dirname "$0")/config.sh"
vm 'sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq mmdebstrap qemu-user-static binfmt-support debian-archive-keyring >/dev/null'
tar -C "$HERE" -cf - scripts/vm apps | vm 'mkdir -p ~/project && tar -C ~/project -xf -'
vm "cd ~/project && sudo bash scripts/vm/make-debian.sh '${1:-UTC}' && sudo bash scripts/vm/setup-debian.sh &&
sudo mkdir -p /srv/ipad-debian/root/apps && sudo cp apps/* /srv/ipad-debian/root/apps/ && sudo mkdir -p /srv/ipad-debian/root/Desktop &&
printf '[Desktop Entry]\nType=Application\nName=Desk screen\nExec=python3 /root/apps/desk.py\nIcon=preferences-system-time\nTerminal=false\nCategories=Utility;\n' |
    sudo tee /srv/ipad-debian/root/Desktop/desk-screen.desktop /srv/ipad-debian/usr/share/applications/desk-screen.desktop >/dev/null &&
sudo chmod +x /srv/ipad-debian/root/Desktop/desk-screen.desktop"
echo "Now start it with debian-on.sh"
