#!/usr/bin/env bash
# Run from the completed OpenWrt build tree. Never export private signing material.
set -euo pipefail
shopt -s nullglob
out=$1
fragments=,$2,
target=bin/targets/qualcommax/ipq60xx
sys=("$target"/*jdcloud_re-cs-07*squashfs-sysupgrade.bin)
factory=("$target"/*jdcloud_re-cs-07*squashfs-factory.bin)
manifest=("$target"/*qualcommax-ipq60xx*.manifest)
[[ ${#sys[@]} == 1 && ${#factory[@]} == 1 && ${#manifest[@]} == 1 ]] ||
    { echo "Expected exactly one ER1 factory, sysupgrade and manifest" >&2; exit 1; }
[[ -s $sys && -s $factory && -s $manifest ]]
has_pkg() { awk -v p="$1" '$1==p { found=1 } END { exit !found }' "$manifest"; }
for pkg in apk-openssl openwrt-keyring mmc-utils blkid kmod-fs-ext4 coreutils-timeout \
    luci-app-emmc-health luci-app-quickfile luci-app-vantage luci-app-package-manager \
    luci-app-vantage-traffic luci-i18n-vantage-traffic-zh-cn \
    nginx-mod-ubus luci-nginx xray-core sing-box hysteria geoview v2ray-geoip v2ray-geosite \
    kmod-qca-nss-drv kmod-qca-nss-ecm nss-firmware-ipq60xx dnsmasq-full \
    kmod-nft-tproxy kmod-nft-socket kmod-bonding ethtool kmod-tls openssl-util; do
    has_pkg "$pkg" || { echo "Missing package in image: $pkg" >&2; exit 1; }
done
if grep -Eq '^(opkg|kmod-ath11k[^ ]*|wpad[^ ]*|ath11k-firmware[^ ]*|uhttpd|uhttpd-mod-ubus) ' "$manifest"; then
    echo 'Unexpected packages in the final image' >&2
    exit 1
fi
mapfile -t versions < <(awk '$1=="kernel" && $2=="-" {print $3}' "$manifest")
[[ ${#versions[@]} == 1 && ${versions[0]} =~ ^([0-9]+\.[0-9]+\.[0-9]+)([-~.]|$) ]] ||
    { echo 'Missing or ambiguous kernel version' >&2; exit 1; }
kernel=${BASH_REMATCH[1]}
kernel_bytes=$(tar -xOf "$sys" --wildcards 'sysupgrade-*/kernel' | wc -c)
(( kernel_bytes > 0 && kernel_bytes <= 6144 * 1024 ))
echo "Kernel $kernel ($kernel_bytes bytes)"
[[ -z ${GITHUB_ENV:-} ]] || echo "KVER=$kernel" >> "$GITHUB_ENV"

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
repo="$tmp/er1-apk"
mkdir "$repo" "$tmp/export"
cp "$sys" "$factory" "$manifest" er1-sources.txt public-key.pem "$tmp/export/"
cp .config "$tmp/export/er1.config"
for info in "$target"/*.buildinfo "$target"/profiles.json; do
    [[ ! -f $info ]] || cp "$info" "$tmp/export/"
done

# Build one self-contained signed index for this image, including optional packages.
find "$target/packages" bin/packages/aarch64_cortex-a53 -type f -name '*.apk' -print0 >"$tmp/apks"
while IFS= read -r -d '' pkg; do
    dest="$repo/${pkg##*/}"
    if [[ -e "$dest" ]]; then
        cmp "$pkg" "$dest"
    else
        cp "$pkg" "$dest"
    fi
done < "$tmp/apks"
required_apks=(hysteria geoview luci-app-vantage-traffic luci-i18n-vantage-traffic-zh-cn)
if [[ $fragments == *,after_install,* ]]; then
    for name in smartdns smartdns-ui luci-app-smartdns; do
        has_pkg "$name" || { echo "Missing package in image: $name" >&2; exit 1; }
        required_apks+=("$name")
    done
    required_apks+=(luci-app-passwall)
fi
for name in "${required_apks[@]}"; do
    files=("$repo/$name"-[0-9]*.apk)
    [[ ${#files[@]} == 1 ]] || { echo "Missing or ambiguous $name APK" >&2; exit 1; }
done
if [[ $fragments == *,after_install,* ]]; then

    # Include the upstream A53 package unchanged. Use APK's repository filename.
    fn=fn-knock-2.6.5-r1.apk
    curl -fsSL --retry 4 --max-time 180 -o "$repo/$fn" \
        https://github.com/kci-lnk/fn-knock-turborepo/releases/download/v2.6.5/fn-knock_2.6.5-r1_aarch64_cortex-a53.apk
    echo "67fc42eb79b470d932f96e143686c2c4fbfe5073c106bfc8b2b40904ad582a5d  $repo/$fn" | sha256sum -c -
    cp "$(dirname "$0")/packages/fn-knock.LICENSE" "$repo/"
    echo 'binary fn-knock https://github.com/kci-lnk/fn-knock-turborepo/releases/tag/v2.6.5 67fc42eb79b470d932f96e143686c2c4fbfe5073c106bfc8b2b40904ad582a5d' >> "$tmp/export/er1-sources.txt"
fi
build=$PWD
(
    cd "$repo"
    "$build/staging_dir/host/bin/apk" mkndx --root "$build" --keys-dir "$build" \
        --allow-untrusted --sign "$build/private-key.pem" --output packages.adb *.apk
    test -s packages.adb
    sha256sum ./*.apk packages.adb > SHA256SUMS
)
tar -C "$tmp" -czf "$tmp/export/er1-apk-$kernel.tar.gz" er1-apk
# Preserve the standalone module archive and its original build-tree paths.
(cd bin && find . -type f \( -name 'kmod-*.apk' -o -name 'kmod-*.ipk' \) | sort) >"$tmp/kmods"
test -s "$tmp/kmods"
tar -C bin -czf "$tmp/export/kmods_jdcloud_ipq60xx_libwrt_$kernel.tar.gz" -T "$tmp/kmods"
(cd "$tmp/export" && sha256sum * > sha256sums.txt)
[[ "$out" == "$(cd .. && pwd -P)/firmware" && ! -L "$out" ]]
mkdir -p "$out"
# Do not merge old releases, indexes or keys into a new build.
find "$out" -maxdepth 1 -type f \( -name '*.bin' -o -name '*.manifest' -o -name '*.buildinfo' \
    -o -name 'kmods_*.tar.gz' -o -name 'er1-apk-*.tar.gz' \) -delete
cp "$tmp/export/"* "$out/"
