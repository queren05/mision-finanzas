#!/bin/bash
# instala el APK en un emulador, abre la app y guarda capturas y registro en prueba/
set -uo pipefail
mkdir -p prueba "$HOME/avd"; export ANDROID_AVD_HOME=$HOME/avd; S=$ANDROID_HOME/cmdline-tools/latest/bin; BT=$(ls -d "$ANDROID_HOME"/build-tools/3[4-6]* | sort -V | tail -1); export PATH=$PATH:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator
yes | "$S/sdkmanager" emulator "system-images;android-34;google_apis;x86_64" > /dev/null
echo no | "$S/avdmanager" create avd -n t -k "system-images;android-34;google_apis;x86_64" -d tv_1080p --force
emulator -avd t -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect > prueba/emulador.txt 2>&1 &
timeout 400 adb wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done' || { echo 'no arranca el emulador'; cat prueba/emulador.txt; exit 1; }
keytool -genkeypair -keystore k.jks -storepass android -keypass android -alias k -dname CN=prueba -keyalg RSA -validity 30 2> /dev/null
"$BT/apksigner" sign --ks k.jks --ks-pass pass:android --out t.apk MedusaTV-sin-firmar.apk
adb install -r t.apk; adb logcat -c
adb shell am start -W -n es.queren.medusatv/.MainActivity
foto() { adb exec-out screencap -p > "prueba/$1.png"; }
sleep 25; foto 1-inicio
adb shell input keyevent DPAD_DOWN; sleep 2; foto 2-abajo
adb shell input keyevent DPAD_CENTER; sleep 4; foto 3-ok
adb logcat -d | grep -iE 'medusa|nativejelly|SDL|DEBUG|AndroidRuntime|libc ' | tail -400 > prueba/registro.txt
adb root > /dev/null; sleep 3; adb shell 'cat /data/data/es.queren.medusatv/files/datos/*events*' > prueba/eventos.txt 2>&1
adb emu kill || true
