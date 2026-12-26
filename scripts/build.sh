#!/bin/bash
# Build Linux for the iPad mini 1 GSM (A1454, P106) with Docker Desktop.
# Needs: read-ipad-info.sh done, Docker running, WSL or Git Bash, about 12 GB free.
# Everything is built inside the Docker volume "ipad-linux"; the results go to $WORK/start-files.
set -euo pipefail; . "$(dirname "$0")/config.sh"; export MSYS_NO_PATHCONV=1
[ -s "$WORK/device.env" ] && [ -s "$WORK/mtcal.bin" ] || die "run read-ipad-info.sh first"
[ -s "$KEY.pub" ] || ssh-keygen -q -t ed25519 -N '' -C ipad-linux-local -f "$KEY"
CPUS="${CPUS:-$(( $(nproc) > 4 ? $(nproc) - 2 : 2 ))}"
IPSW_URL="https://secure-appldnld.apple.com/ios8.4.1/031-31278-20150812-751FA1F8-3C8F-11E5-9856-BF1A3A53DB92/iPad2,6_8.4.1_12H321_Restore.ipsw"
IPSW_SHA1=7ffdcddafaada626c23311e03f1ab3e567838ce0

docker volume create ipad-linux >/dev/null
echo "==> project source, Linux 6.12 and Apple's iOS 8.4.1 file (about 3.5 GB of downloads)"
# The kernel must keep its .git folder: without it the patches report "applied" and change nothing.
docker run --rm -v ipad-linux:/cascadia -w /cascadia ubuntu:22.04 bash -euc "
    apt-get update -qq; apt-get install -y -qq git curl ca-certificates >/dev/null
    [ -d .git ] || { git init -q .; git fetch -q --depth 1 $FORK_URL $FORK_COMMIT; git checkout -q FETCH_HEAD; }
    bash scripts/fetch-kernel.sh
    f='iPad2,6_8.4.1_12H321_Restore.ipsw'
    [ -f \"\$f\" ] || curl -fL --retry 5 -C - -o \"\$f\" '$IPSW_URL'
    echo \"$IPSW_SHA1  \$f\" | sha1sum -c -"

echo "==> toolbox image"
T=$(mktemp -d); docker run --rm -v ipad-linux:/c:ro ubuntu:22.04 cat /c/Dockerfile > "$T/Dockerfile"
docker build -q -t cascadia-build - < "$T/Dockerfile"
printf 'FROM cascadia-build\nRUN apt-get update -qq && apt-get install -y -qq file >/dev/null\n' | docker build -q -t ipad-linux-build -

run() { docker run --rm -i --cpus "$CPUS" -v ipad-linux:/cascadia -v "$(cygpath -m "$HERE/scripts/docker-shim"):/usr/local/bin/docker:ro" -w /cascadia ipad-linux-build bash -euc "$1"; }
echo "==> settings of this iPad"
run 'echo p106 > .board; cat > device.env; echo "export PUBKEY=/cascadia/ipad_linux.pub" >> device.env' < "$WORK/device.env"
run 'mkdir -p build/keep/lib/firmware; cat > build/keep/lib/firmware/mtcal.bin' < "$WORK/mtcal.bin"
run 'cat > ipad_linux.pub' < "$KEY.pub"
echo "==> firmware, base system, Linux"
run './cascadia firmware && ./cascadia rootfs && ./cascadia build' < /dev/null

mkdir -p "$WORK/start-files"
docker run --rm -v ipad-linux:/c:ro ubuntu:22.04 tar -C /c -cf - output/staging-bundle.bin output/staging-loader.bin \
    build/firmware/iBEC.patched.autogo.plain.dfu build/firmware/iBSS.patched | tar -C "$WORK/start-files" -xf -
cd "$WORK/start-files"
curl -fsSL -o kloader "$KLOADER_URL"; echo "$KLOADER_SHA256  kloader" | sha256sum -c -
# 60 s instead of 10 s for one USB transfer: virtual machines can be slow
curl -fsSL "$APPLEUSB_URL" | sed 's/^TIMEOUT = 10000 /TIMEOUT = 60000 /' > appleusb.py
sha256sum output/* build/firmware/iBEC.patched.autogo.plain.dfu > sums
echo "==> done: $WORK/start-files"
