# Settings shared by the scripts. Run them from Git Bash on Windows.
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="${WORK:-$USERPROFILE/ipad-linux-vm}"            # build results and the virtual machine
KEY="${KEY:-$USERPROFILE/.ssh/ipad_linux}"            # login key, made once by make-vm.sh
VMNAME="${VMNAME:-ipad-linux}"
VMDIR="$WORK/$VMNAME"
PLAYER="${PLAYER:-/c/Program Files (x86)/VMware/VMware Player}"
FORK_URL=https://github.com/felipelpmelo/Project-Cascadia.git
FORK_COMMIT=da75015c13f7548fcae4c0ddec2afdceb1844b58
KLOADER_URL=https://raw.githubusercontent.com/LukeZGD/Legacy-iOS-Kit/23622f8fe72c09952089d5145a7b008cfcc90d9b/resources/kloader/kloader
KLOADER_SHA256=bec212b4d99a1e3b9fa4add663fa884a2435045d1e47051415f4e26e197f8132
APPLEUSB_URL=https://raw.githubusercontent.com/rzxvx/Project-Cascadia/317cc32/lib/appleusb.py
PORT=2222

die() { echo "error: $*" >&2; exit 1; }

# iOS on the iPad, over the cable (needs: pymobiledevice3 usbmux forward 2222 22)
ios() {
    ssh -p $PORT -i "$KEY" -o BatchMode=yes -o ConnectTimeout=25 -o LogLevel=ERROR \
        -o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null root@127.0.0.1 "$@"
}
# The virtual machine
vm() {
    ssh -i "$KEY" -o BatchMode=yes -o ConnectTimeout=10 -o LogLevel=ERROR \
        -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$VMDIR/known_hosts" \
        "ipad@$(cat "$VMDIR/address")" "$@"
}
# Linux on the iPad, through the virtual machine
ipad() {
    ssh -i "$KEY" -o BatchMode=yes -o ConnectTimeout=12 -o LogLevel=ERROR \
        -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$VMDIR/known_hosts_ipad" \
        -o ProxyCommand="ssh -i \"$KEY\" -o UserKnownHostsFile=\"$VMDIR/known_hosts\" -o BatchMode=yes -o LogLevel=ERROR -W %h:%p ipad@$(cat "$VMDIR/address")" \
        root@10.55.0.2 "$@"
}
