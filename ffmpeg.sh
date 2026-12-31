#!/bin/bash
# FFmpeg con las mismas piezas que ci/build-ffmpeg.sh de Native Jelly, para Android: ffmpeg.sh <abi> <triple> <salida>
set -euo pipefail
ABI=$1; OUT=$(realpath -m "$3"); B=$NDK/toolchains/llvm/prebuilt/linux-x86_64; V=9.0.2
T=$(mktemp -d); cd "$T"
curl -sfL --retry 3 https://ffmpeg.org/releases/ffmpeg-$V.tar.xz -o f.tar.xz
echo "8c3850283eb25fa026482078a04051e0be17347b09ef81a0849bec15a96e002e  f.tar.xz" | sha256sum -c -
tar xf f.tar.xz; cd ffmpeg-$V
case $ABI in armeabi-v7a) A="--arch=arm --cpu=armv7-a";; arm64-v8a) A="--arch=aarch64";; *) A="--arch=x86_64 --disable-x86asm";; esac
./configure --prefix=/plx --target-os=android --enable-cross-compile $A --cc="$B/bin/${2}23-clang" --nm="$B/bin/llvm-nm" --ar="$B/bin/llvm-ar" --ranlib="$B/bin/llvm-ranlib" --strip="$B/bin/llvm-strip" \
  --extra-ldflags="-Wl,-z,max-page-size=16384" --build-suffix=-plx \
  --enable-shared --disable-static --enable-pic --disable-programs --disable-doc --disable-avdevice --disable-avfilter --disable-network --disable-swresample --disable-swscale \
  --disable-debug --enable-small --disable-everything --disable-autodetect --enable-zlib \
  --enable-demuxer=matroska,mov,mpegts,h264,hevc --enable-parser=h264,hevc,aac,ac3,dvdsub,dvbsub,mlp,flac \
  --enable-bsf=h264_mp4toannexb,hevc_mp4toannexb,extract_extradata \
  --enable-decoder=pgssub,dvdsub,dvbsub,ass,srt,subrip,text,mov_text,webvtt,truehd,mlp,flac,alac,vorbis,pcm_s16le,pcm_s16be,pcm_s24le,pcm_s24be,pcm_s32le,pcm_bluray,pcm_dvd \
  --enable-encoder=ac3 --enable-protocol=file || { tail -30 ffbuild/config.log; exit 1; }
make -j"$(nproc)" > /dev/null; make install DESTDIR="$T/i" > /dev/null
mkdir -p "$OUT"; cp -L "$T"/i/plx/lib/lib{avutil,avcodec,avformat}-plx.so "$OUT/"; ls -la "$OUT"
