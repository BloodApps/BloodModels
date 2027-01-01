#!/usr/bin/env bash
# Runs every check of the code. Run it before each pull request; CI runs it, too.
# Needs Blood 0.0.30, Clang 19 or newer and wgpu-native. In CI (CI=true) they are installed here.
set -euo pipefail
cd "$(dirname "$0")"

blood_version=0.0.30
blood_sha256=634709a5df3dcea0b6922ad6d48c426cfe92987f1457c4a13e678ab4915cf1ab
wgpu=29.0.1.1
wgpu_sha256=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a

# fetch URL FILE SHA256
fetch() {
  curl -fsSL --retry 3 -o "$2" "$1"
  echo "$3  $2" | sha256sum --check --quiet
}

if [ "${CI:-}" = true ]; then
  sudo apt-get -q update
  sudo apt-get -q install -y --no-install-recommends clang-19 lld-19 unzip pkg-config libwayland-dev \
    libxcb1-dev libxcb-randr0-dev libxcb-imdkit-dev libxkbcommon-dev libfreetype-dev libharfbuzz-dev \
    libfontconfig-dev libfribidi-dev mesa-vulkan-drivers
  mkdir -p build/blood build/wgpu build/cc
  fetch "https://github.com/anomalyco/blood/releases/download/v$blood_version/blood-$blood_version-linux-x86_64.tar.gz" \
    build/blood.tar.gz "$blood_sha256"
  tar -xzf build/blood.tar.gz -C build/blood
  fetch "https://github.com/gfx-rs/wgpu-native/releases/download/v$wgpu/wgpu-linux-x86_64-release.zip" \
    build/wgpu.zip "$wgpu_sha256"
  unzip -qo build/wgpu.zip -d build/wgpu
  # Blood refuses headers from outside a package unless they are system headers, so wgpu-native
  # goes where the system keeps them. Only the static library, so the program needs no extra file.
  sudo cp -r build/wgpu/include/. /usr/include/
  sudo cp build/wgpu/lib/libwgpu_native.a /usr/lib/
  printf '#!/bin/sh\nexec clang-19 -DUI_LINUX_HAS_WGPU=1 "$@"\n' > build/cc/clang
  chmod +x build/cc/clang
  export BLOOD_CC="$PWD/build/cc/clang"
  blood_bin=$(dirname "$(find "$PWD/build/blood" -type f -name blood | head -n 1)")
  export PATH="$blood_bin:$PATH"
fi

bash -n install.sh
# A public address lets anyone start the GPU at the owner's cost.
if grep -nE 'unauthenticated *=' serve.py; then echo 'serve.py must not accept unauthenticated requests' >&2; exit 1; fi
cd dashboard
blood pkg fetch
blood check
blood lint
blood test
blood build -o dashboard
