#!/bin/bash
# Build one release executable into the caller's staging directory.
set -euo pipefail
cd "$(dirname "$0")/.."
name=Tivvel
stage=${1:?staging directory required}
arch=${2:?architecture or host required}
shift 2
mkdir -p "$stage" .build/module-cache
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$PWD/.build/module-cache}"
export SWIFTPM_MODULECACHE_OVERRIDE="${SWIFTPM_MODULECACHE_OVERRIDE:-$CLANG_MODULE_CACHE_PATH}"

flags=(-c release --cache-path .build/shared --manifest-cache local)
if [[ "$arch" == host ]]; then
    arch=$(uname -m)
else
    flags+=(--arch "$arch" --scratch-path ".build/release-$arch")
fi
flags+=(--disable-sandbox)
flags+=("$@")
if swift build "${flags[@]}" --product "$name" 2>&1 | tee "$stage/build.log"; then
    bin_dir=$(swift build "${flags[@]}" --show-bin-path)
    cp "$bin_dir/$name" "$stage/$name"
elif grep -Eq 'permission to save the file “(manifest|output-file-map)\.json”|I/O error .*output-file-map\.json' "$stage/build.log"; then
    # On some volumes Foundation cannot atomically write SwiftPM build metadata.
    echo "SwiftPM could not write build metadata. Compiling the same targets with swiftc for $arch." >&2
    minimum=$(plutil -extract LSMinimumSystemVersion raw Resources/Info.plist)
    compiler=(-swift-version 5 -target "$arch-apple-macosx$minimum" -module-cache-path "$CLANG_MODULE_CACHE_PATH"
              -D SWIFT_PACKAGE -O -whole-module-optimization -Xfrontend -disable-sandbox)
    swiftc "${compiler[@]}" -parse-as-library -module-name TivvelCore -emit-library -static \
        -o "$stage/libTivvelCore.a" -emit-module -emit-module-path "$stage/TivvelCore.swiftmodule" \
        Sources/TivvelCore/*.swift
    swiftc "${compiler[@]}" -module-name "$name" -I "$stage" -L "$stage" -lTivvelCore \
        Sources/Tivvel/*.swift -o "$stage/$name"
else
    exit 1
fi
