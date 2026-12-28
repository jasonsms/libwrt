#!/usr/bin/env bash
# Only a dedicated clone directly under this project may be reset.
ensure_build_repo() {
    local root origin
    root=$(cd "$BASE_PATH/.." && pwd -P)
    case "$BUILD_DIR" in
        "$root/libwrt"|"$root/action_build") ;;
        *) echo "Refusing unexpected build path $BUILD_DIR" >&2; return 1 ;;
    esac
    [[ ! -L "$BUILD_DIR" ]] || return 1
    if [[ ! -e "$BUILD_DIR" ]]; then
        git_retry clone --no-checkout --depth 1 -b "$REPO_BRANCH" "$REPO_URL" "$BUILD_DIR"
    fi
    [[ -d "$BUILD_DIR/.git" && ! -L "$BUILD_DIR/.git" ]] || return 1
    [[ $(git -C "$BUILD_DIR" rev-parse --show-toplevel) == "$BUILD_DIR" ]] || return 1
    origin=$(git -C "$BUILD_DIR" remote get-url origin)
    # Accept an existing clone using the old name after the upstream rename.
    if [[ "$origin" == https://github.com/LiBwrt/openwrt-6.x.git &&
          "$REPO_URL" == https://github.com/LiBwrt/LibWrt.git ]]; then
        git -C "$BUILD_DIR" remote set-url origin "$REPO_URL"
        origin=$REPO_URL
    fi
    [[ "$origin" == "$REPO_URL" ]] || { echo "Unexpected origin $origin" >&2; return 1; }
    [[ "$COMMIT_HASH" =~ ^[0-9a-f]{40}$ ]] || return 1
    if ! git -C "$BUILD_DIR" cat-file -e "$COMMIT_HASH^{commit}" 2>/dev/null; then
        git_retry -C "$BUILD_DIR" fetch --no-tags --depth 1 origin "$COMMIT_HASH"
    fi
}

prepare_build_tree() {
    ensure_build_repo
    cd "$BUILD_DIR"
    git checkout -f --detach "$COMMIT_HASH"
    [[ $(git rev-parse HEAD) == "$COMMIT_HASH" ]] || return 1
    git clean -fd
    rm -rf -- feeds package/feeds custom_feed tmp logs
    rm -f -- feeds.conf .config
    mkdir -p tmp
    echo 1 >tmp/.build
    printf 'source libwrt %s %s\n' "$REPO_URL" "$(git rev-parse HEAD)" > er1-sources.txt
}

# Clone by immutable commit. Do not retain nested .git directories in feeds.
fetch_extra() {
    local name=$1 dest=$2 url sha
    read -r url sha < <(awk -v n="$name" '$1=="extra" && $2==n {print $3,$4}' "$BASE_PATH/sources.lock")
    [[ "$sha" =~ ^[0-9a-f]{40}$ && "$url" == https://github.com/* ]] || return 1
    git init -q "$dest"
    git -C "$dest" remote add origin "$url"
    git_retry -C "$dest" fetch --quiet --depth 1 --no-tags origin "$sha"
    git -C "$dest" checkout -q --detach FETCH_HEAD
    [[ $(git -C "$dest" rev-parse HEAD) == "$sha" ]] || return 1
    printf 'extra %s %s %s\n' "$name" "$url" "$sha" >> "$BUILD_DIR/er1-sources.txt"
    rm -rf -- "$dest/.git"
}
