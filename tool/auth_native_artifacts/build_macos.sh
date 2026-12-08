#!/bin/bash
# Build and package the macOS native-v2 KDF archive.
#
# Usage: build_macos.sh <source-dir> <full-commit> <kdf-universal-binary> <output-dir>
#
# <source-dir> is an extracted `git archive` of <full-commit>.
# <kdf-universal-binary> is the `kdf` executable from the same commit's
# Nitride `kdf_<short>-mac-universal.zip`.
#
# native-v2 differs from native-v1 only in packaging: both dylib slices carry
# the install name @rpath/libkdflib.dylib, so the wallet's Swift Package
# prefetch and XCFramework creation accept them.
set -euo pipefail

if [ "$#" -ne 4 ]; then
  echo "usage: $0 <source-dir> <full-commit> <kdf-universal-binary> <output-dir>" >&2
  exit 2
fi
source_dir=$(cd "$1" && pwd)
commit=$2
kdf_binary=$3
output_dir=$4

[[ "$commit" =~ ^[0-9a-f]{40}$ ]] || { echo "commit must be a full SHA" >&2; exit 2; }
short=${commit:0:7}
archive="kdf-macos-universal2-$commit-native-v2.zip"
target_dir="$output_dir/target"
work="$output_dir/package"

test ! -e "$work" || { echo "exists: $work" >&2; exit 1; }
mkdir -p "$work/arm64" "$work/x86_64" "$work/zip"

export KDF_BUILD_TAG="$short" CARGO_TARGET_DIR="$target_dir"
cd "$source_dir"
for triple in aarch64-apple-darwin x86_64-apple-darwin; do
  nice -n 10 cargo +1.98.0 build --locked --release -p mm2_bin_lib --lib --target "$triple"
done

cp "$target_dir/aarch64-apple-darwin/release/libkdflib.dylib" "$work/arm64/"
cp "$target_dir/x86_64-apple-darwin/release/libkdflib.dylib" "$work/x86_64/"
for arch in arm64 x86_64; do
  lib="$work/$arch/libkdflib.dylib"
  install_name_tool -id @rpath/libkdflib.dylib "$lib"
  codesign --force -s - --timestamp=none "$lib"
done
lipo -create "$work/arm64/libkdflib.dylib" "$work/x86_64/libkdflib.dylib" \
  -output "$work/zip/libkdflib.dylib"

# Checks: both slices, @rpath install name, required exports, ad-hoc signature.
lib="$work/zip/libkdflib.dylib"
lipo "$lib" -verify_arch arm64 x86_64
for arch in arm64 x86_64; do
  id=$(otool -arch "$arch" -D "$lib" | tail -1)
  test "$id" = "@rpath/libkdflib.dylib" || { echo "$arch install name: $id" >&2; exit 1; }
  exports=$(nm -arch "$arch" -gU "$lib" | awk '{print $3}')
  for symbol in _mm2_main _mm2_main_status _mm2_stop; do
    grep -qx "$symbol" <<<"$exports" \
      || { echo "$arch missing export $symbol" >&2; exit 1; }
  done
done
codesign -v "$lib"

cp "$kdf_binary" "$work/zip/kdf"
lipo "$work/zip/kdf" -verify_arch arm64 x86_64
chmod 755 "$work/zip/kdf" "$work/zip/libkdflib.dylib"
(cd "$work/zip" && zip -X -q -9 "$output_dir/$archive" kdf libkdflib.dylib)
(cd "$output_dir" && shasum -a 256 "$archive" > "$archive.sha256")
cat "$output_dir/$archive.sha256"
