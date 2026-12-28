#!/usr/bin/env bash
# Inspect the actual sysupgrade rootfs before making the build available.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
tar -xOf firmware/*-squashfs-sysupgrade.bin --wildcards 'sysupgrade-*/root' > "$tmp/root.img"
root="$tmp/root"
unsquashfs -no-progress -no-xattrs -d "$root" "$tmp/root.img" \
    etc/apk etc/rc.d etc/init.d etc/modules.d etc/modules-boot.d \
    etc/config/nginx etc/config/dropbear etc/uci-defaults \
    usr/bin/apk usr/bin/xray usr/bin/sing-box usr/sbin/blkid sbin/mmc \
    usr/libexec/emmc-health-install-mmc usr/share/v2ray usr/share/xray

cmp wrt_core/patches/er1-p27.init "$root/etc/init.d/er1-p27"
cmp wrt_core/patches/er1-distfeeds.list "$root/etc/apk/repositories.d/distfeeds.list"
cmp firmware/public-key.pem "$root/etc/apk/keys/public-key.pem"
(
    cd "$root"
    for f in etc/rc.d/S15er1-p27 usr/bin/apk usr/bin/xray usr/bin/sing-box \
        usr/sbin/blkid sbin/mmc usr/libexec/emmc-health-install-mmc; do
        [[ -x "$f" ]] || { echo "Missing executable: $f" >&2; exit 1; }
    done
    [[ -L etc/rc.d/S15er1-p27 && ! -L etc/rc.d/S96er1-p27 ]]
    [[ -L etc/modules-boot.d/30-fs-ext4 ]]
    grep -qw ext4 etc/modules.d/30-fs-ext4
    for f in etc/apk/keys/{openwrt,immortalwrt}-25.12.pem usr/share/{xray,v2ray}/{geoip,geosite}.dat; do
        [[ -s "$f" ]] || { echo "Missing payload: $f" >&2; exit 1; }
    done
    grep -q 'DirectInterface.*lan' etc/config/dropbear
    grep -q 'return .*https://' etc/config/nginx
    grep -q 'restrict_locally' etc/config/nginx
    if grep -q 'opkg' usr/libexec/emmc-health-install-mmc; then exit 1; fi
)
(cd firmware && sha256sum -c sha256sums.txt)
