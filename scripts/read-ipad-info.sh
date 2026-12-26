#!/bin/bash
# Read two values from the iPad over USB (iOS running, unlocked). Nothing is changed on it.
#   - who made the Wi-Fi/Bluetooth module: m = Murata, t = TDK, u = USI
#   - the touch panel's own calibration (written to $WORK/mtcal.bin; it contains
#     the panel's serial number, so do not publish it)
set -euo pipefail; . "$(dirname "$0")/config.sh"; mkdir -p "$WORK"
export PYTHONIOENCODING=utf-8
V=$(pymobiledevice3 diagnostics ioregistry --name AppleBCMWLANCore 2>/dev/null | grep -o -E 'M=HEIN m=[0-9.]+ V=[a-z]' | head -1)
echo "module: ${V:-not found}"
case "$V" in
    *V=m) echo 'WIFI_NVRAM=borg-m-ms.txt'; echo 'BT_MODULE="Borg Murata"' ;;
    *V=t) echo 'WIFI_NVRAM=borg-t-st.txt'; echo 'BT_MODULE="Borg TDK"' ;;
    *V=u) echo 'WIFI_NVRAM=borg-u-st.txt'; echo 'BT_MODULE="Borg USI"' ;;
    *) die "unknown module maker" ;;
esac > "$WORK/device.env"
cat "$WORK/device.env"
pymobiledevice3 diagnostics ioregistry --name multi-touch 2>/dev/null | python -c '
import sys, json
t = sys.stdin.read(); d = json.JSONDecoder().raw_decode(t[t.index("{"):])[0]
def find(o):
    if isinstance(o, dict):
        if "multi-touch-calibration" in o: return o["multi-touch-calibration"]
        o = list(o.values())
    if isinstance(o, list):
        for v in o:
            r = find(v)
            if r is not None: return r
b = bytes.fromhex(find(d)["$hex"]); assert len(b) == 1024, len(b)
open(sys.argv[1], "wb").write(b); print("touch calibration: 1024 bytes")' "$WORK/mtcal.bin"
