#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
FLUTTER_ROOT="$REPO_ROOT/flutter"
NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_LATEST_HOME:-${ANDROID_NDK_ROOT:-}}}"
if [[ -z "$NDK" || ! -d "$NDK" ]]; then
  NDK="$(ls -d "${ANDROID_SDK_ROOT:-$ANDROID_HOME}"/ndk/* 2>/dev/null | sort -V | tail -1)"
fi
[[ -d "$NDK" ]] || { echo "Android NDK not found" >&2; exit 1; }
BIN="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
API=26
OUT="$FLUTTER_ROOT/android/app/src/main/jniLibs"
mkdir -p "$OUT"
build_one() {
  local target="$1" linker="$2" abi="$3"
  local upper
  upper="$(echo "$target" | tr 'a-z-' 'A-Z_')"
  export "CARGO_TARGET_${upper}_LINKER=$BIN/${linker}${API}-clang"
  export "CARGO_TARGET_${upper}_RUSTFLAGS=-C link-arg=-Wl,-z,max-page-size=16384"
  export "CC_${target//-/_}=$BIN/${linker}${API}-clang"
  export "AR_${target//-/_}=$BIN/llvm-ar"
  cargo build --manifest-path "$REPO_ROOT/rust/Cargo.toml" --release --target "$target"
  mkdir -p "$OUT/$abi"
  cp "$REPO_ROOT/rust/target/$target/release/libpixelcore.so" "$OUT/$abi/"
}
rustup target add aarch64-linux-android armv7-linux-androideabi
build_one aarch64-linux-android aarch64-linux-android arm64-v8a
build_one armv7-linux-androideabi armv7a-linux-androideabi armeabi-v7a
