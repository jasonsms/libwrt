#!/usr/bin/env bash

update_feeds() {
    # scripts/feeds accepts URL^commit for src-git.
    awk '$1=="feed" {print "src-git", $2, $3 "^" $4}' "$BASE_PATH/sources.lock" > feeds.conf
    network_retry ./scripts/feeds update -a
    local kind name url sha
    while read -r kind name url sha; do
        [[ "$kind" == feed ]] || continue
        [[ "$sha" =~ ^[0-9a-f]{40}$ && -d "feeds/$name/.git" ]] || return 1
        [[ $(git -C "feeds/$name" rev-parse HEAD) == "$sha" ]] || { echo "Unexpected revision for $name" >&2; return 1; }
        printf 'feed %s %s %s\n' "$name" "$url" "$sha" >> er1-sources.txt
    done < "$BASE_PATH/sources.lock"
}

install_feeds() {
    # Index only after the package replacements, including tcping, are complete.
    echo "src-link custom_feed $BUILD_DIR/custom_feed" >> feeds.conf
    ./scripts/feeds update custom_feed
    ./scripts/feeds update -i
    ./scripts/feeds install -a -f
    ./scripts/feeds install -f luci-theme-vantage luci-app-vantage luci-app-vantage-traffic
    local name
    for name in tcping chinadns-ng dns2socks ipt2socks microsocks hysteria geoview luci-app-emmc-health; do
        test -f "package/feeds/custom_feed/$name/Makefile"
    done
}
