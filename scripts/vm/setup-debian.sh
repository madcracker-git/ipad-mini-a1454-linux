#!/bin/bash
# In the machine, as root: touch desktop, Wi-Fi menu, browser and start script inside the iPad's Debian (/srv/ipad-debian)
set -e -o pipefail; T=/srv/ipad-debian; printf 'nameserver 1.1.1.1\nnameserver 8.8.8.8\n' > $T/etc/resolv.conf
printf '#!/bin/sh\nexit 101\n' > $T/usr/sbin/policy-rc.d; chmod +x $T/usr/sbin/policy-rc.d
chroot $T apt-get update -qq
DEBIAN_FRONTEND=noninteractive chroot $T apt-get install -y --no-install-recommends network-manager network-manager-gnome wpasupplicant \
    pavucontrol xfce4-pulseaudio-plugin mousepad thunar ristretto xarchiver gvfs gnome-calculator gnome-mines 2>&1 | tail -2
mkdir -p $T/etc/X11/xorg.conf.d $T/etc/NetworkManager/conf.d $T/usr/local/bin $T/etc/xdg/autostart
cat > $T/etc/X11/xorg.conf.d/99-fbdev.conf <<'E'
Section "Device"
    Identifier "iPad screen"
    Driver     "fbdev"
    Option     "fbdev" "/dev/fb0"
EndSection
Section "Screen"
    Identifier "Screen"
    Device     "iPad screen"
EndSection
E
cat > $T/etc/NetworkManager/conf.d/ipad.conf <<'E'
[main]
plugins=keyfile
[keyfile]
unmanaged-devices=except:type:wifi
[device]
wifi.scan-rand-mac-address=no
E
mkdir -p $T/etc/systemd/network; ln -sf /dev/null $T/etc/systemd/network/73-usb-net-by-mac.link; ln -sf /dev/null $T/etc/systemd/network/99-default.link   # keep the name wlan0
cat > $T/usr/local/bin/kbd-toggle <<'E'
#!/bin/sh
# Show or hide the on-screen keyboard
pgrep -x onboard >/dev/null || { onboard & exit 0; }
dbus-send --type=method_call --dest=org.onboard.Onboard /org/onboard/Onboard/Keyboard org.onboard.Onboard.Keyboard.ToggleVisible
E
cat > $T/usr/share/applications/kbd-toggle.desktop <<'E'
[Desktop Entry]
Type=Application
Name=Keyboard
Exec=/usr/local/bin/kbd-toggle
Icon=input-keyboard
Categories=Utility;
E
cat > $T/etc/xdg/autostart/ipad-firstrun.desktop <<'E'
[Desktop Entry]
Type=Application
Name=iPad first start
Exec=/usr/local/bin/ipad-firstrun
OnlyShowIn=XFCE;
E
cat > $T/usr/local/bin/ipad-firstrun <<'E'
#!/bin/sh
# Once: bigger bars and text for fingers, and a keyboard button next to the clock
[ -e "$HOME/.config/ipad-firstrun-done" ] && exit 0
n=0; until xfconf-query -c xfce4-panel -p /panels/panel-1/plugin-ids >/dev/null 2>&1; do n=$((n+1)); [ $n -gt 60 ] && exit 0; sleep 1; done; sleep 3
xfconf-query -c xfce4-panel -p /panels/panel-1/size -n -t uint -s 40
xfconf-query -c xfce4-panel -p /panels/panel-1/icon-size -n -t uint -s 28
xfconf-query -c xfce4-panel -p /panels/panel-2/size -n -t uint -s 56
xfconf-query -c xsettings -p /Xft/DPI -n -t int -s 110
xfconf-query -c xfce4-panel -p /plugins/plugin-40 -n -t string -s launcher
mkdir -p "$HOME/.config/xfce4/panel/launcher-40"; cp /usr/share/applications/kbd-toggle.desktop "$HOME/.config/xfce4/panel/launcher-40/"
xfconf-query -c xfce4-panel -p /plugins/plugin-40/items -n -a -t string -s kbd-toggle.desktop
a=""; for i in $(xfconf-query -c xfce4-panel -p /panels/panel-1/plugin-ids | tail -n +3); do
  [ "$(xfconf-query -c xfce4-panel -p /plugins/plugin-$i)" = clock ] && a="$a -t int -s 40"; a="$a -t int -s $i"; done
xfconf-query -c xfce4-panel -p /panels/panel-1/plugin-ids $a
touch "$HOME/.config/ipad-firstrun-done"; xfce4-panel -r
E
cat > $T/usr/local/bin/desktop <<'E'
#!/bin/sh
# Start services and the XFCE desktop on the iPad's screen
pidof Xorg >/dev/null && { echo "a desktop is already running"; exit 1; }
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin HOME=/root SYSTEMD_IGNORE_CHROOT=1 LANG=C.UTF-8
export XDG_RUNTIME_DIR=/tmp/xdg-0; mkdir -p -m 700 $XDG_RUNTIME_DIR /run/dbus
pkill -x fbkeyboard; cd /root
pidof systemd-udevd >/dev/null || { pkill -x udevd; sleep 1; /usr/lib/systemd/systemd-udevd --daemon; udevadm trigger --action=add; udevadm settle -t 10; }
dbus-uuidgen --ensure
# no desktop is open here, so any bus still running belongs to an earlier system
pkill -x dbus-daemon; sleep 1; rm -f /run/dbus/pid /run/dbus/dbus.pid /run/dbus/system_bus_socket; dbus-daemon --system
[ -e /sys/class/net/wlan0 ] || for w in /sys/class/net/wlx*; do [ -e "$w" ] && { ip link set "${w##*/}" down; ip link set "${w##*/}" name wlan0; }; done
pidof NetworkManager >/dev/null || { pkill -x wpa_supplicant; pkill -x udhcpc; NetworkManager; }
setsid sh -c 'startxfce4 >/tmp/desktop.log 2>&1 </dev/null; [ -s /run/fbkeyboard.args ] && exec chroot /proc/1/root fbkeyboard $(cat /run/fbkeyboard.args)' </dev/null >/dev/null 2>&1 &
echo "XFCE is starting"
E
mkdir -p $T/usr/share/xfce4/helpers $T/etc/xdg/xfce4 $T/root/.config/xfce4
printf '[Desktop Entry]\nVersion=1.0\nType=X-XFCE-Helper\nX-XFCE-Category=WebBrowser\nName=NetSurf\nIcon=netsurf-gtk\nX-XFCE-Commands=netsurf-gtk\nX-XFCE-CommandsWithParameter=netsurf-gtk "%%s"\n' > $T/usr/share/xfce4/helpers/netsurf.desktop
echo WebBrowser=netsurf > $T/root/.config/xfce4/helpers.rc
chmod 755 $T/usr/local/bin/*
sed -i 's/^Exec=nm-applet.*/Exec=nm-applet/' $T/etc/xdg/autostart/nm-applet.desktop 2>/dev/null || true
rm $T/usr/sbin/policy-rc.d; chroot $T apt-get clean; du -sh $T; echo DEBIAN-SETUP-OK
