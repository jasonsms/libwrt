#!/usr/bin/env bash
set -euo pipefail

BASE_PATH=$(cd "$(dirname "$0")" && pwd -P)
source "$BASE_PATH/modules/network.sh"
source "$BASE_PATH/modules/repo.sh"

[[ "$1" == jdcloud_ipq60xx_libwrt ]]
source "$BASE_PATH/compilecfg/$1.ini"
BUILD_DIR=$(cd "$BASE_PATH/.." && pwd -P)/action_build
ensure_build_repo
printf 'Pinning %s at %s\n' "$REPO_URL" "$COMMIT_HASH"
