#!/bin/sh
set -eu
repo=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$repo"

target=${1:-aarch64-unknown-linux-musl}
mkdir -p "$repo/build"

cargo test --quiet
cargo build --target "$target" --release

bin="$repo/target/$target/release/kindle-airprint"
cp "$bin" "$repo/build/kindle-airprint"

# Package drop-in KUAL extension zip
stage="$repo/build/kual-stage"
rm -rf "$stage" "$repo/build/kindle-airprint-kual.zip"
mkdir -p "$stage/kindle-airprint/bin"
cp "$repo/kual/config.xml" "$repo/kual/menu.json" "$stage/kindle-airprint/"
cp "$repo/kual/bin/"*.sh "$stage/kindle-airprint/bin/"
cp "$bin" "$stage/kindle-airprint/bin/kindle-airprint"
chmod 0755 "$stage/kindle-airprint/bin/"*.sh "$stage/kindle-airprint/bin/kindle-airprint"
(cd "$stage" && zip -q -r "$repo/build/kindle-airprint-kual.zip" kindle-airprint)
rm -rf "$stage"

ls -lh "$repo/build/kindle-airprint" "$repo/build/kindle-airprint-kual.zip"
