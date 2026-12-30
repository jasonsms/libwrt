#!/usr/bin/env bash

install_custom_feed() {
    local name
    mkdir -p custom_feed
    fetch_extra pwpackages "$EXTRA/pwpackages"
    for name in tcping chinadns-ng dns2socks ipt2socks microsocks hysteria geoview; do
        test -f "$EXTRA/pwpackages/$name/Makefile"
        rm -rf "feeds/packages/net/$name"
        mv "$EXTRA/pwpackages/$name" custom_feed/
    done

    # Core files have exactly one owner in the APK database.
    rm -rf feeds/packages/net/{open-app-filter,xray-core,sing-box,v2ray-geodata,v2ray-geoip,v2ray-geosite}
    cp -R "$BASE_PATH"/packages/er1-* custom_feed/

    fetch_extra emmc "$EXTRA/emmc"
    local health=custom_feed/luci-app-emmc-health
    mkdir -p "$health"
    cp -R "$EXTRA"/emmc/{Makefile,root,htdocs,LICENSE} "$health/"
    sed -i 's/+luci-js-deps/+mmc-utils/;s/^PKG_RELEASE:=1$/PKG_RELEASE:=2/' "$health/Makefile"
    sed -i 's/opkg update && opkg install mmc-utils/apk add mmc-utils/' "$health/root/usr/libexec/emmc-health"
    install -m755 "$BASE_PATH/patches/emmc-health-install-mmc" "$health/root/usr/libexec/"

    if has_fragment kmods_zk; then
        fetch_extra oaf "$EXTRA/oaf"
        mv "$EXTRA/oaf/oaf" custom_feed/
    fi
    if has_fragment proxy || has_fragment after_install; then
        fetch_extra passwall "$EXTRA/passwall"
        rm -rf feeds/luci/applications/luci-app-passwall
        mv "$EXTRA/passwall/luci-app-passwall" custom_feed/
    fi
    if has_fragment after_install; then
        fetch_extra smartdns "$EXTRA/smartdns"
        fetch_extra smartdnsluci "$EXTRA/smartdnsluci"
        rm -rf feeds/packages/net/smartdns feeds/luci/applications/luci-app-smartdns
        mv "$EXTRA/smartdns" feeds/packages/net/smartdns
        mv "$EXTRA/smartdnsluci" feeds/luci/applications/luci-app-smartdns
        # jsmin truncates the 'https://' placeholder before the next 'match' field.
        patch -d feeds/luci/applications/luci-app-smartdns -p1 --fuzz=0 < "$BASE_PATH/patches/er1-smartdns-luci.patch"
        patch -d feeds/packages/net/smartdns -p1 --fuzz=0 < "$BASE_PATH/patches/er1-smartdns-ui.patch"
        install -Dm644 "$BASE_PATH/patches/100-smartdns-optimize.patch" \
            feeds/packages/net/smartdns/patches/100-smartdns-optimize.patch
    fi

    fetch_extra quickfile "$EXTRA/quickfile"
    mkdir -p package/emortal
    rm -rf package/emortal/quickfile
    mv "$EXTRA/quickfile" package/emortal/quickfile
    fetch_extra vantage "$EXTRA/vantage"
    rm -rf feeds/luci/themes/luci-theme-vantage feeds/luci/applications/luci-app-vantage{,-traffic}
    mv "$EXTRA/vantage/luci-theme-vantage" feeds/luci/themes/
    mv "$EXTRA/vantage/luci-app-vantage"{,-traffic} feeds/luci/applications/
    patch -d package/base-files/files -p1 --fuzz=0 < "$BASE_PATH/patches/er1-vantage.patch"
}
