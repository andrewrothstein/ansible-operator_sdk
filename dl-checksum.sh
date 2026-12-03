#!/usr/bin/env sh
set -e
# https://github.com/operator-framework/operator-sdk/releases/download/v1.3.0/operator-sdk_linux_amd64
MIRROR=https://github.com/operator-framework/operator-sdk/releases/download

DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

dl()
{
    local lchecksums="$1"
    local ver="$2"
    local os="$3"
    local arch="$4"
    local platform="${os}_${arch}"
    local file="operator-sdk_${platform}"
    local url="$MIRROR/$ver/$file"
    local sum

    sum=$(awk -v f="$file" '$2 == f || $2 == "*" f {print $1}' "$lchecksums")
    if ! printf '%s' "$sum" | grep -Eq '^[0-9a-f]{64}$'; then
        echo "ERROR: no valid sha256 for $file in $lchecksums ($ver)" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver() {
    local ver="$1"
    local rchecksums="${MIRROR}/${ver}/checksums.txt"
    local lchecksums="${DIR}/operatorsdk_${ver}_checksums.txt"
    if ! curl -fsSL --proto '=https' --tlsv1.2 -o "${lchecksums}" "${rchecksums}"; then
        echo "ERROR: failed to download $rchecksums" >&2
        exit 1
    fi

    printf "  # %s\n" "$rchecksums"
    printf "  %s:\n" "$ver"
    dl "$lchecksums" "$ver" darwin amd64
    dl "$lchecksums" "$ver" darwin arm64
    dl "$lchecksums" "$ver" linux amd64
    dl "$lchecksums" "$ver" linux arm64
    dl "$lchecksums" "$ver" linux ppc64le
    dl "$lchecksums" "$ver" linux s390x
}

for v in "${@:-v1.42.3}"; do
    dl_ver "$v"
done
