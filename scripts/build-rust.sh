#!/usr/bin/env bash
# Compila el núcleo Rust (rust/) para Android y deja libpixelcore.so en app/src/main/jniLibs/<abi>/
# Usa el NDK directamente (sin cargo-ndk). Requiere: rustup, ANDROID_NDK_HOME o ANDROID_NDK_LATEST_HOME.
set -euo pipefail
cd "$(dirname "$0")/.."

NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_LATEST_HOME:-${ANDROID_NDK_ROOT:-}}}"
if [ -z "$NDK" ] || [ ! -d "$NDK" ]; then
  NDK=$(ls -d "${ANDROID_HOME:-$ANDROID_SDK_ROOT}"/ndk/* 2>/dev/null | sort -V | tail -1 || true)
fi
[ -d "$NDK" ] || { echo "No se encontró el Android NDK"; exit 1; }
BIN="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
API=26
echo "NDK: $NDK"

# target-rust | prefijo-clang | abi
TARGETS="aarch64-linux-android:aarch64-linux-android:arm64-v8a
armv7-linux-androideabi:armv7a-linux-androideabi:armeabi-v7a
x86_64-linux-android:x86_64-linux-android:x86_64"

rustup target add $(echo "$TARGETS" | cut -d: -f1 | tr '\n' ' ')

OUT=app/src/main/jniLibs
rm -rf "$OUT"
while IFS=: read -r T CL ABI; do
  UP=$(echo "$T" | tr 'a-z-' 'A-Z_')
  export "CARGO_TARGET_${UP}_LINKER=$BIN/${CL}${API}-clang"
  # Páginas de 16 KB (Android 15+)
  export "CARGO_TARGET_${UP}_RUSTFLAGS=-C link-arg=-Wl,-z,max-page-size=16384"
  export "CC_${T//-/_}=$BIN/${CL}${API}-clang"
  export "AR_${T//-/_}=$BIN/llvm-ar"
  cargo build --manifest-path rust/Cargo.toml --release --target "$T"
  mkdir -p "$OUT/$ABI"
  cp "rust/target/$T/release/libpixelcore.so" "$OUT/$ABI/"
  echo "✔ $ABI"
done <<< "$TARGETS"
ls -la "$OUT"/*/
