#!/bin/bash
# Start Linux on the iPad. Before: iOS running and unlocked, jailbreak active (Carbon),
# OpenSSH installed, this PC's key in /var/root/.ssh/authorized_keys, iTunes and 3uTools closed.
set -euo pipefail; . "$(dirname "$0")/config.sh"; cd "$WORK/start-files"
pymobiledevice3 usbmux forward $PORT 22 >/dev/null 2>&1 & FWD=$!; trap 'kill $FWD 2>/dev/null || true' EXIT; sleep 5
[ "$(ios uname -m)" = "iPad2,6" ] || die "this is not an iPad2,6 (A1454), or the login failed"
T=/tmp/ipadlinux.$$
ios "mkdir $T && cat > $T/kloader && chmod 755 $T/kloader" < kloader
ios "cat > $T/ibss" < build/firmware/iBSS.patched
vm 'mkdir -p ~/ipad; cat > ~/ipad/send-to-ipad.sh' < "$HERE/scripts/vm/send-to-ipad.sh"
vm 'nohup bash ~/ipad/send-to-ipad.sh 170 > ~/ipad/start.log 2>&1 < /dev/null &'
echo ">>> The screen goes dark now. Press HOME once. <<<"
timeout 25 bash -c "$(declare -f ios); PORT=$PORT KEY='$KEY'; ios '$T/kloader $T/ibss'" || true
for _ in $(seq 1 60); do
    sleep 3; L=$(vm 'tr "\r" "\n" < ~/ipad/start.log | grep "^\[" | tail -1' || true); echo "$L"
    case "$L" in
        *"LINUX ANSWERS"*) echo "Linux is running."; exit 0 ;;
        *"did not start"*|*stopping*|*"no answer"*|*damaged*) die "see ~/ipad/start.log in the machine. Hold Power + Home for 10 s to return to iOS." ;;
    esac
done
die "no result after 3 minutes"
