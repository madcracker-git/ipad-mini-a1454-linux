#!/bin/bash
# In the machine, as root: build a Debian 13 armhf system for the iPad in /srv/ipad-debian
# make-debian.sh [Time/Zone]
set -e
T=/srv/ipad-debian; [ -e $T ] && { echo "$T exists already"; exit 1; }
mmdebstrap --arch=armhf --variant=minbase --components=main,contrib,non-free-firmware \
 --include=ca-certificates,apt-utils,locales,tzdata,nano,less,curl,wget,procps,iproute2,iputils-ping,kmod,\
dbus,dbus-x11,udev,xserver-xorg-core,xserver-xorg-video-fbdev,xserver-xorg-input-libinput,xinit,x11-xserver-utils,xauth,\
xfce4,xfce4-terminal,onboard,at-spi2-core,adwaita-icon-theme,fonts-dejavu-core,mousepad,netsurf-gtk,alsa-utils,fastfetch,\
build-essential,git,python3,python3-tk,python3-gi,gir1.2-gtk-3.0,libgtk-3-dev,pkgconf,geany,thonny \
 trixie $T https://deb.debian.org/debian
echo ipad > $T/etc/hostname; printf '127.0.0.1 localhost ipad p105ap\n' > $T/etc/hosts
TZ=${1:-UTC}; ln -sf /usr/share/zoneinfo/$TZ $T/etc/localtime; echo $TZ > $T/etc/timezone
echo '/srv/ipad-debian 10.55.0.0/24(rw,sync,no_subtree_check,no_root_squash)' > /etc/exports.d/ipad-debian.exports
exportfs -ra; du -sh $T; echo DEBIAN-READY
