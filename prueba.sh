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
python3 -u nj/tests/mock_jf.py --port 8096 --seed 7 > prueba/servidor.txt 2>&1 &
adb root > /dev/null; sleep 3; adb wait-for-device
adb shell 'setprop persist.sys.locale es-ES; stop; start'; sleep 5
timeout 200 adb shell 'while [ "$(getprop sys.boot_completed)" != 1 ] || ! pm path android > /dev/null 2>&1; do sleep 2; done'; sleep 15
adb install -r t.apk; adb logcat -c
adb shell am start -W -n es.queren.medusatv/.MainActivity
n=0; foto() { n=$((n+1)); adb exec-out screencap -p > "prueba/$(printf %02d $n)-$1.png"; }
t() { for k in "$@"; do adb shell input keyevent "$k"; sleep 1.2; done; }
sleep 25; foto inicio
t DPAD_CENTER; sleep 3; foto teclado
adb shell input text 10.0.2.2:8096; sleep 2; foto direccion
t ENTER; sleep 5; foto tras-intro
t DPAD_CENTER; sleep 2; adb shell input text prueba; sleep 2; foto usuario
t ENTER; sleep 3; adb shell input text clave; sleep 2; foto clave
t ENTER; sleep 4; foto tras-clave
[ "$(grep -c AuthenticateByName prueba/servidor.txt)" = 0 ] && { t DPAD_DOWN DPAD_CENTER; }
sleep 12; foto portada
t DPAD_DOWN DPAD_RIGHT DPAD_RIGHT; sleep 2; foto seguir-viendo
t DPAD_DOWN DPAD_DOWN DPAD_RIGHT; sleep 2; foto filas
t DPAD_CENTER; sleep 6; foto ficha
t BACK; sleep 3; foto atras
t BACK DPAD_UP DPAD_UP DPAD_UP DPAD_UP DPAD_RIGHT DPAD_CENTER; sleep 5; foto biblioteca
python3 -u pedir_falso.py > prueba/pedir.txt 2>&1 &
adb shell am force-stop es.queren.medusatv; adb shell am start -W -n es.queren.medusatv/.MainActivity; sleep 18
t DPAD_UP DPAD_UP DPAD_UP DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT DPAD_LEFT; foto sobre-pedir
t DPAD_CENTER; sleep 6; foto pedir
t DPAD_DOWN; sleep 2; foto pedir-mias
t DPAD_DOWN; sleep 2; foto pedir-tendencias
t DPAD_CENTER; sleep 5; foto pedir-serie
t DPAD_DOWN DPAD_RIGHT DPAD_CENTER DPAD_RIGHT DPAD_CENTER; sleep 1; foto pedir-temporadas
t DPAD_UP DPAD_CENTER; sleep 4; foto pedir-pedida
t DPAD_CENTER; sleep 1; foto pedir-cancelar
t BACK; sleep 3; t DPAD_RIGHT DPAD_CENTER; sleep 5; foto pedir-peli
t BACK; sleep 3; foto pedir-vuelta
t BACK; sleep 3; t DPAD_UP DPAD_UP DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT; foto sobre-buscar
t DPAD_CENTER; sleep 3; adb shell input text s1; t ENTER; sleep 5; t DPAD_DOWN DPAD_DOWN DPAD_DOWN DPAD_DOWN DPAD_DOWN DPAD_DOWN; sleep 2; foto buscar
adb logcat -d | grep -E 'medusa|MedusaTV|SDL|DEBUG  |AndroidRuntime|libc  ' | tail -400 > prueba/registro.txt
adb shell 'cat /data/data/es.queren.medusatv/files/datos/*events*' > prueba/eventos.txt 2>&1
adb emu kill || true
