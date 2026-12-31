#!/bin/bash
# libass (subtítulos con estilo) con la receta de ci/build-libass.py, para Android: ass.sh <abi> <triple> <código de Native Jelly> <salida>
set -euo pipefail
ABI=$1; TR=$2; NJ=$(realpath "$3"); OUT=$(realpath -m "$4"); B=$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin; T=$(mktemp -d); P=$T/i; cd "$T"
python3 - "$NJ/ci/libass-dependencies.json" <<'P'
import hashlib, json, subprocess, sys
for d in json.load(open(sys.argv[1])):
    for u in [d['url'], *d.get('mirrors', [])]:
        if subprocess.call(['curl', '-sfL', '--retry', '3', '-o', d['archive'], u]) == 0 and hashlib.sha256(open(d['archive'], 'rb').read()).hexdigest() == d['sha256']: break
    else: sys.exit('no baja ' + d['id'])
    subprocess.check_call(['tar', 'xf', d['archive']])
P
F="-O2 -fPIC -fvisibility=hidden"
c() { local d; d=$(ls -d $1-*/ | head -1); cmake -G Ninja -S "$d" -B "b-$1" -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" -DANDROID_ABI="$ABI" -DANDROID_PLATFORM=android-23 \
  -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_PREFIX_PATH="$P" -DCMAKE_FIND_ROOT_PATH="$P" -DCMAKE_INSTALL_PREFIX="$P" \
  -DCMAKE_C_FLAGS="$F" -DCMAKE_CXX_FLAGS="$F" -DCMAKE_POLICY_VERSION_MINIMUM=3.5 "${@:2}" > /dev/null; cmake --build "b-$1" > "$1.log" || { tail -30 "$1.log"; exit 1; }; cmake --install "b-$1" > /dev/null; }
a() { local d; d=$(realpath "$(ls -d $1-*/ | head -1)"); mkdir "b-$1"; (cd "b-$1"; "$d/configure" --prefix="$P" --libdir="$P/lib" --disable-shared --enable-static --with-pic --host="${TR/armv7a/arm}" "${@:2}" > c.log || { tail -30 c.log; exit 1; }); }
export PKG_CONFIG_LIBDIR=$P/lib/pkgconfig
c brotli -DBROTLI_BUILD_TOOLS=OFF -DBROTLI_DISABLE_TESTS=ON
c freetype -DFT_REQUIRE_BROTLI=ON -DFT_DISABLE_ZLIB=ON -DFT_DISABLE_BZIP2=ON -DFT_DISABLE_PNG=ON -DFT_DISABLE_HARFBUZZ=ON -DFT_DISABLE_HVF=ON
export CC="$B/${TR}23-clang" CXX="$B/${TR}23-clang++" AR="$B/llvm-ar" RANLIB="$B/llvm-ranlib" CFLAGS="$F" CXXFLAGS="$F"
a fribidi; make -C b-fribidi/lib -j4 install > /dev/null; make -C b-fribidi install-pkgconfigDATA > /dev/null
c harfbuzz -DHB_HAVE_FREETYPE=ON -DFREETYPE_LIBRARY="$P/lib/libfreetype.a" -DFREETYPE_INCLUDE_DIRS="$P/include/freetype2" -DHB_BUILD_UTILS=OFF -DHB_BUILD_SUBSET=OFF -DHB_BUILD_RASTER=OFF -DHB_BUILD_VECTOR=OFF -DHB_BUILD_GPU=OFF
a libass --disable-asm --disable-fontconfig --disable-require-system-font-provider --disable-libunibreak --disable-test --disable-compare --disable-profile
make -C b-libass -j4 > /dev/null; make -C b-libass install > /dev/null
echo '{ global: plx_ass_*; local: *; };' > m
"$CC" -O2 -fPIC -I"$NJ/include" -I"$P/include" -I"$P/include/freetype2" -c "$NJ/src/ass.c" -o ass.o
"$CXX" -shared -static-libstdc++ -Wl,-soname,libass-plx.so -Wl,--no-undefined -Wl,--exclude-libs,ALL -Wl,--version-script=m -Wl,-z,max-page-size=16384 -o libass-plx.so ass.o "$P"/lib/lib{ass,harfbuzz,fribidi,freetype,brotlidec,brotlicommon}.a -lm
"$B/llvm-strip" --strip-unneeded libass-plx.so; mkdir -p "$OUT"; cp libass-plx.so "$OUT/"; ls -la "$OUT"; "$B/llvm-readelf" -d libass-plx.so | grep NEEDED
