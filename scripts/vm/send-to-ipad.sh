#!/bin/bash
# Send Linux to the iPad once it is in DFU: iBEC, then the Linux bundle, then the loader.
cd ~/ipad; U="python3 appleusb.py"; t0=$SECONDS; log(){ echo "[$((SECONDS-t0))s] $*"; }
sha256sum -c --quiet sums || { log "files damaged"; exit 1; }
log "waiting for the iPad in DFU"; $U wait DFU ${1:-150} || exit 3
$U query | grep -E '^(CPID|BDID|SRTG|MODE|PWND)'
$U query | grep -qi '^BDID: 0x0*C$' || { log "not board P106 -- stopping"; exit 4; }
log "sending iBEC"; $U send build/firmware/iBEC.patched.autogo.plain.dfu || log "iBEC send reported an error"
if ! $U wait Recovery 25; then log "iBEC did not start; mode now: $($U mode)"; lsusb | grep -E '05ac|0525'; exit 5; fi
log "iBEC is running"; sleep 1
for n in 1 2 3; do $U send output/staging-bundle.bin && break; log "bundle try $n failed"; sleep 2; [ "$($U mode)" = Recovery ] || exit 6; done
sleep 1; $U send output/staging-loader.bin || log "loader send reported an error"
log "loader sent; waiting for Linux"
for i in $(seq 1 100); do ping -c1 -W1 10.55.0.2 >/dev/null 2>&1 && { log "LINUX ANSWERS"; exit 0; }; sleep 1; done
log "no answer yet; USB now:"; lsusb; ip -br addr; exit 7
