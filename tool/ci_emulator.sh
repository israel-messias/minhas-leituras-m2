#!/usr/bin/env bash
# Executado dentro do Android Emulator no CI (ver .github/workflows/ci.yml).
set -euo pipefail
mkdir -p evidencias/ci evidencias/integracao
PKG=br.edu.unilavras.minhas_leituras

adb shell getprop ro.build.version.release | sed 's/^/Android /' > evidencias/ci/alvo.txt
adb shell getprop ro.product.model >> evidencias/ci/alvo.txt

# 1) Jornada de integração (build debug + Firebase Emulator Suite no host 10.0.2.2)
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/app_test.dart \
  --dart-define=USE_FIREBASE_EMULATOR=true \
  -d emulator-5554 2>&1 | tee evidencias/ci/integracao.txt

# 2) Instalação limpa do APK de release assinado, sem IDE
adb uninstall "$PKG" >/dev/null 2>&1 || true
adb install build/app/outputs/flutter-apk/app-release.apk 2>&1 | tee evidencias/ci/instalacao_apk.txt
adb shell dumpsys package "$PKG" | grep -E "versionName|versionCode" | head -2 | tee -a evidencias/ci/instalacao_apk.txt
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 15
adb shell pidof "$PKG" | sed 's/^/processo em execucao, pid=/' | tee -a evidencias/ci/instalacao_apk.txt
adb exec-out screencap -p > evidencias/integracao/20_release_aberto.png
echo "OK: APK release instalado e aberto" | tee -a evidencias/ci/instalacao_apk.txt
