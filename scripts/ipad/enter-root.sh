#!/bin/sh
# On the iPad (RAM system): attach the storage kept in the PC's VM and prepare it as a second root at /mnt/pc
R=/mnt/pc; mkdir -p $R
grep -q " $R nfs" /proc/mounts || mount -t nfs -o vers=3,nolock,proto=tcp,rsize=65536,wsize=65536,hard 10.55.0.1:/srv/ipad-root $R || exit 1
for d in dev proc sys run tmp; do mkdir -p $R/$d; grep -q " $R/$d " /proc/mounts || mount -o rbind /$d $R/$d 2>/dev/null || mount --bind /$d $R/$d; done
for d in dev/pts dev/shm; do grep -q " $R/$d " /proc/mounts || mount --bind /$d $R/$d; done
cp /etc/resolv.conf $R/etc/resolv.conf
echo "storage attached"
