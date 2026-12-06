#!/usr/bin/env bash
# Lance l'APK debug sur l'émulateur et enregistre des captures dans screenshots/.
set -x
mkdir -p screenshots
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell monkey -p com.biblionantes -c android.intent.category.LAUNCHER 1
sleep 25
adb exec-out screencap -p > screenshots/01-lancement.png
# Ouvre l'écran suivant au toucher du centre (zone de recherche / premier bouton)
adb shell input tap 540 1200
sleep 5
adb exec-out screencap -p > screenshots/02-apres-toucher.png
adb logcat -d -s flutter:V AndroidRuntime:E > screenshots/logcat.txt || true
