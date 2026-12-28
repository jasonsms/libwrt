#!/usr/bin/env bash
set -Ee -o pipefail
trap 'printf "Preparation failed at %s:%s (%s)\n" "$BASH_SOURCE" "$LINENO" "$BASH_COMMAND" >&2' ERR

BASE_PATH=$(cd "$(dirname "$0")" && pwd -P)
REPO_URL=$1
REPO_BRANCH=$2
BUILD_DIR=$3
COMMIT_HASH=$4
FRAGMENTS=,${5:-},
THEME_SET=vantage
LAN_ADDR=192.168.10.1

for module in network repo feeds custom_feed target_fixes luci_fixes service_fixes; do
    source "$BASE_PATH/modules/$module.sh"
done

has_fragment() {
    [[ "$FRAGMENTS" == *",$1,"* ]]
}

prepare_build_tree
EXTRA=$(mktemp -d)
trap 'rm -rf -- "$EXTRA"' EXIT
update_feeds
install_custom_feed

fix_default_set
change_dnsmasq2full
fix_mk_def_depends
update_default_lan_addr
remove_something_nss_kmod
change_cpuusage
update_nss_pbuf_performance
update_nss_diag
update_dnsmasq_conf
fix_kconfig_recursive_dependency
set_nginx_default_config
update_uwsgi_limit_as
update_nginx_ubus_module
configure_apk
install -Dm755 "$BASE_PATH/patches/er1-p27.init" files/etc/init.d/er1-p27
install -Dm755 "$BASE_PATH/patches/custom_task.init" files/etc/init.d/custom_task

install_feeds
update_script_priority
fix_openssl_ktls
fix_netfilter_kmod_clash
if has_fragment docker_deps; then
    source "$BASE_PATH/modules/docker.sh"
    docker_stack_sync_nftables_compat "$BUILD_DIR" 0
fi
cat er1-sources.txt
