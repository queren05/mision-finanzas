#!/bin/bash
# SDL2, SDL2_ttf y curl para un ABI de Android: libs.sh <abi> <salida>
set -euo pipefail
ABI=$1; OUT=$(realpath -m "$2"); T=$(mktemp -d); cd "$T"
baja() { curl -sfL --retry 3 "$1" | tar xz; }
baja https://github.com/libsdl-org/SDL/releases/download/release-2.30.9/SDL2-2.30.9.tar.gz
baja https://github.com/libsdl-org/SDL_ttf/releases/download/release-2.22.0/SDL2_ttf-2.22.0.tar.gz
baja https://github.com/curl/curl/releases/download/curl-8_11_0/curl-8.11.0.tar.gz
c() { cmake -G Ninja -S "$1" -B "b-$1" -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" -DANDROID_ABI="$ABI" -DANDROID_PLATFORM=android-23 \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_INSTALL_PREFIX="$T/i" -DCMAKE_FIND_ROOT_PATH="$T/i" -DBUILD_SHARED_LIBS=ON -DCMAKE_SHARED_LINKER_FLAGS=-Wl,-z,max-page-size=16384 "${@:2}"
  cmake --build "b-$1"; cmake --install "b-$1"; }
c SDL2-2.30.9 -DSDL_STATIC=OFF -DSDL_TEST=OFF
c SDL2_ttf-2.22.0 -DSDL2TTF_VENDORED=ON -DSDL2TTF_HARFBUZZ=OFF -DSDL2TTF_SAMPLES=OFF
# solo HTTP por ahora: el servidor de casa va por HTTP
c curl-8.11.0 -DBUILD_CURL_EXE=OFF -DCURL_ENABLE_SSL=OFF -DCURL_USE_LIBPSL=OFF -DCURL_USE_LIBSSH2=OFF -DUSE_LIBIDN2=OFF -DCURL_ZLIB=ON -DBUILD_TESTING=OFF -DBUILD_LIBCURL_DOCS=OFF -DBUILD_MISC_DOCS=OFF -DENABLE_CURL_MANUAL=OFF
mkdir -p "$OUT"; cp -L i/lib/libSDL2.so i/lib/libSDL2_ttf.so i/lib/libcurl.so "$OUT/"
mkdir -p "$OUT/../java"; cp -r SDL2-2.30.9/android-project/app/src/main/java/org "$OUT/../java/"
