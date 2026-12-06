#!/usr/bin/env bash
# Lance l'APK debug sur l'émulateur et enregistre des captures dans screenshots/.
# Aucune connexion : seuls des écrans publics (recherche, onglets) sont capturés.
set -x
mkdir -p screenshots
adb shell wm size
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell monkey -p com.biblionantes -c android.intent.category.LAUNCHER 1
sleep 25
adb exec-out screencap -p > screenshots/01-lancement.png
# Recherche
adb shell input tap 150 118
sleep 2
adb shell input text 'harry%spotter'
adb shell input keyevent 66
sleep 15
adb exec-out screencap -p > screenshots/02-recherche.png
adb logcat -d -s flutter:V AndroidRuntime:E > screenshots/logcat.txt || true
