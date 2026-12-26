#!/bin/bash
# Make the small Ubuntu 24.04 machine that talks to the iPad (VMware Player), start it and copy the files in.
# It takes over the iPad only in DFU, recovery and Linux modes; iOS mode stays with Windows.
set -euo pipefail; . "$(dirname "$0")/config.sh"; export MSYS_NO_PATHCONV=1
B=https://cloud-images.ubuntu.com/releases/noble/release; F=ubuntu-24.04-server-cloudimg-amd64.ova
VMX="$VMDIR/$VMNAME.vmx"; [ -e "$VMX" ] && die "$VMX is already there"
[ -s "$KEY.pub" ] || ssh-keygen -q -t ed25519 -N '' -C ipad-linux-local -f "$KEY"
mkdir -p "$WORK"; cd "$WORK"
[ -f $F ] || curl -fL --retry 4 -o $F $B/$F
curl -fsSL $B/SHA256SUMS | grep "$F" | sha256sum -c -
"$PLAYER/OVFTool/ovftool.exe" --acceptAllEulas --allowExtraConfig --net:"VM Network=nat" -dm=monolithicSparse \
    --name="$VMNAME" $F "$(cygpath -w "$WORK")"
cat > "$VMDIR/user-data" <<EOF
#cloud-config
hostname: $VMNAME
users:
  - name: ipad
    lock_passwd: true
    shell: /bin/bash
    sudo: "ALL=(ALL) NOPASSWD:ALL"
    ssh_authorized_keys: ["$(cat "$KEY.pub")"]
ssh_pwauth: false
package_update: true
packages: [python3-usb, usbutils, nfs-kernel-server, nftables]
write_files:
  - path: /etc/udev/rules.d/39-ipad-linux.rules
    content: |
      SUBSYSTEM=="usb", ATTR{idVendor}=="05ac", MODE="0666"
  - path: /etc/systemd/network/05-ipad-linux.network
    content: |
      [Match]
      MACAddress=02:10:5a:05:00:01
      [Network]
      Address=10.55.0.1/24
      LinkLocalAddressing=no
      IPv6AcceptRA=no
      ConfigureWithoutCarrier=yes
  - path: /etc/sysctl.d/60-ipad.conf
    content: |
      net.ipv4.ip_forward=1
  - path: /etc/exports.d/ipad.exports
    content: |
      /srv/ipad-root 10.55.0.0/24(rw,sync,no_subtree_check,no_root_squash)
  - path: /etc/nftables.conf
    content: |
      #!/usr/sbin/nft -f
      flush ruleset
      table ip ipadnat {
        chain post {
          type nat hook postrouting priority 100;
          ip saddr 10.55.0.0/24 oifname "ens192" masquerade
        }
      }
runcmd:
  - mkdir -p /srv/ipad-root
  - apt-get install -y linux-modules-extra-\$(uname -r)
  - sysctl --system
  - udevadm control --reload
  - systemctl restart systemd-networkd
  - systemctl enable --now nftables nfs-server
  - exportfs -ra
  - touch /home/ipad/ready
EOF
python - "$VMX" "$VMDIR/user-data" <<'P'
import base64, sys
vmx, ud = sys.argv[1:]
d = {}
for l in open(vmx, encoding='utf-8').read().splitlines():
    if '=' in l: k, v = l.split('=', 1); d[k.strip()] = v.strip()
b = lambda x: base64.b64encode(x.replace(b'\r\n', b'\n')).decode()
new = {'memsize': '4096', 'numvcpus': '2', 'floppy0.present': 'FALSE', 'ide1:0.present': 'FALSE',
    'serial0.fileType': 'file', 'serial0.fileName': 'serial.log', 'serial0.startConnected': 'TRUE',
    'usb.present': 'TRUE', 'ehci.present': 'TRUE', 'usb.generic.autoconnect': 'FALSE',
    'guestinfo.metadata': b(b'instance-id: ipad-linux-1\n'), 'guestinfo.metadata.encoding': 'base64',
    'guestinfo.userdata': b(open(ud, 'rb').read()), 'guestinfo.userdata.encoding': 'base64'}
for i, dev in enumerate(('0x05ac:0x1227', '0x05ac:0x1281', '0x0525:0xa4aa', '0x05ac:0x1280', '0x05ac:0x1282', '0x05ac:0x1222')):
    new['usb.autoConnect.device%d' % i] = dev
d.update({k: '"%s"' % v for k, v in new.items()})
open(vmx, 'w', encoding='utf-8', newline='\r\n').write(''.join('%s = %s\n' % i for i in d.items()))
P
"$PLAYER/vmrun.exe" -T player start "$(cygpath -w "$VMX")" nogui
echo "==> waiting for the first start (1 to 3 minutes)"
for _ in $(seq 1 60); do
    sleep 5
    A=$(grep -a -o -E 'ens192 +\| True \| +[0-9.]+' "$VMDIR/serial.log" 2>/dev/null | grep -o -E '[0-9.]+$' | head -1) || true
    [ -n "${A:-}" ] && { echo "$A" > "$VMDIR/address"; vm 'test -f ~/ready' 2>/dev/null && break; }
done
vm 'test -f ~/ready' || die "the machine did not get ready"
tar -C "$WORK/start-files" -cf - . | vm 'mkdir -p ~/ipad && tar -C ~/ipad -xf -'
echo "==> machine ready at $(cat "$VMDIR/address")"
