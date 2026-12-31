#!/bin/bash
# junta todo en un APK sin firmar: empaqueta.sh <carpeta con lib/ y java/> <código de Native Jelly> <versión> <número>
set -euo pipefail
D=$(realpath "$1"); NJ=$(realpath "$2"); BT=$(ls -d "$ANDROID_HOME"/build-tools/3[4-6]* | sort -V | tail -1); PL="$ANDROID_HOME/platforms/android-35/android.jar"
rm -rf o; mkdir -p o/clases o/assets/app o/apk/lib
cp -r "$NJ"/pkg/{appfont.ttf,appfont-bold.ttf,appfont-cjk.ttc,fonts,resources,appinfo.json,OFL.txt} o/assets/app/
cp "$NJ"/LICENSE "$NJ"/THIRD-PARTY-NOTICES.md o/assets/app/
"$BT/aapt2" compile --dir android/res -o o/res.zip
"$BT/aapt2" link -I "$PL" --manifest android/AndroidManifest.xml -A o/assets --min-sdk-version 23 --target-sdk-version 34 --version-code "$4" --version-name "$3" -o o/base.apk --java o/gen o/res.zip
javac -nowarn -source 11 -target 11 -classpath "$PL" -d o/clases $(find "$D/java" android/java o/gen -name '*.java')
"$BT/d8" --release --min-api 23 --lib "$PL" --output o/apk $(find o/clases -name '*.class')
cp -r "$D"/lib/* o/apk/lib/
cp o/base.apk o/sin.apk; (cd o/apk && zip -qr ../sin.apk classes.dex lib)
"$BT/zipalign" -f -P 16 4 o/sin.apk MedusaTV-sin-firmar.apk
