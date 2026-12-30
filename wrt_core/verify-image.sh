#!/usr/bin/env bash
# Inspect the actual sysupgrade rootfs before making the build available.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
tar -xOf firmware/*-squashfs-sysupgrade.bin --wildcards 'sysupgrade-*/root' > "$tmp/root.img"
root="$tmp/root"
smartdns=()
if grep -Fxq 'CONFIG_PACKAGE_luci-app-smartdns=y' firmware/er1.config; then
    smartdns=(usr/sbin/smartdns usr/lib/smartdns_ui.so usr/share/smartdns/wwwroot/index.html
        www/luci-static/resources/view/smartdns/smartdns.js)
fi
unsquashfs -no-progress -no-xattrs -d "$root" "$tmp/root.img" \
    etc/apk etc/rc.d etc/init.d etc/modules.d etc/modules-boot.d \
    etc/config/nginx etc/config/dropbear etc/uci-defaults \
    etc/nginx/conf.d/er1-home-http.conf etc/nginx/uci.conf.template \
    usr/libexec/rpcd/luci.vantage.traffic usr/share/rpcd/acl.d/luci-app-vantage-traffic.json \
    usr/lib/lua/luci/i18n/vantage-traffic.zh-cn.lmo \
    usr/bin/apk usr/bin/xray usr/bin/sing-box usr/bin/hysteria usr/bin/geoview usr/sbin/blkid sbin/mmc \
    "${smartdns[@]}" \
    usr/libexec/emmc-health-install-mmc usr/share/v2ray usr/share/xray

cmp wrt_core/patches/er1-p27.init "$root/etc/init.d/er1-p27"
cmp wrt_core/patches/er1-home-http.conf "$root/etc/nginx/conf.d/er1-home-http.conf"
cmp wrt_core/patches/er1-distfeeds.list "$root/etc/apk/repositories.d/distfeeds.list"
cmp firmware/public-key.pem "$root/etc/apk/keys/public-key.pem"
(
    cd "$root"
    for f in etc/rc.d/S15er1-p27 usr/bin/apk usr/bin/xray usr/bin/sing-box \
        usr/libexec/rpcd/luci.vantage.traffic \
        usr/bin/hysteria usr/bin/geoview usr/sbin/blkid sbin/mmc usr/libexec/emmc-health-install-mmc; do
        [[ -x "$f" ]] || { echo "Missing executable: $f" >&2; exit 1; }
    done
    if (( ${#smartdns[@]} )); then
        for f in "${smartdns[@]}"; do
            [[ -s "$f" ]] || { echo "Missing SmartDNS payload: $f" >&2; exit 1; }
        done
        test -x usr/sbin/smartdns
        view=www/luci-static/resources/view/smartdns/smartdns.js
        node --check "$view"
        grep -Fq "o.placeholder = 'https://';" "$view"
    fi
    [[ -L etc/rc.d/S15er1-p27 && ! -L etc/rc.d/S96er1-p27 ]]
    [[ -L etc/modules-boot.d/30-fs-ext4 ]]
    grep -qw ext4 etc/modules.d/30-fs-ext4
    for f in etc/apk/keys/{openwrt,immortalwrt}-25.12.pem usr/share/{xray,v2ray}/{geoip,geosite}.dat \
        usr/share/rpcd/acl.d/luci-app-vantage-traffic.json usr/lib/lua/luci/i18n/vantage-traffic.zh-cn.lmo; do
        [[ -s "$f" ]] || { echo "Missing payload: $f" >&2; exit 1; }
    done
    grep -q 'DirectInterface.*lan' etc/config/dropbear
    grep -Eq '^[[:space:]]*include[[:space:]]+conf\.d/\*\.conf;' etc/nginx/uci.conf.template
    grep -q '443 ssl' etc/config/nginx
    grep -q 'return .*https://' etc/config/nginx
    grep -q 'restrict_locally' etc/config/nginx
    if grep -q 'opkg' usr/libexec/emmc-health-install-mmc; then exit 1; fi
)
(cd firmware && sha256sum -c sha256sums.txt)
