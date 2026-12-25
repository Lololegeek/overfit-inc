#!/usr/bin/env bash
# Vérifie qu'un APK Quest s'installera et se lancera en VR : nom, version,
# processeur, suivi des mains, et la même signature que les versions d'avant
# (sinon la mise à jour demanderait de désinstaller, et perdrait la sauvegarde).
# Usage : check_apk.sh fichier.apk X.Y.Z
set -euo pipefail

apk="${1:?Usage : check_apk.sh fichier.apk X.Y.Z}"
version="${2:?Usage : check_apk.sh fichier.apk X.Y.Z}"
tools="$(find "${ANDROID_HOME:?SDK Android introuvable}/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)"
keystore="$(cd "$(dirname "$0")" && pwd)/debug.keystore"

fail() { echo "APK Quest refusé : $1" >&2; exit 1; }

badging="$("$tools/aapt2" dump badging "$apk")"
manifest="$("$tools/aapt2" dump xmltree --file AndroidManifest.xml "$apk")"
grep -q "^package: name='com.lololegeek.overfitinc.vr' .*versionName='${version}'" <<< "$badging" || fail "nom ou version"
grep -q "^native-code: 'arm64-v8a'" <<< "$badging" || fail "processeur"
grep -q "com.oculus.permission.HAND_TRACKING" <<< "$badging" || fail "suivi des mains absent"
grep -q "com.oculus.intent.category.VR" <<< "$manifest" || fail "ne se lancerait pas en VR"

expected="$("${JAVA_HOME:+$JAVA_HOME/bin/}keytool" -exportcert -keystore "$keystore" -storepass android \
  -alias androiddebugkey 2> /dev/null | sha256sum | cut -d' ' -f1)"
"$tools/apksigner" verify --print-certs "$apk" 2> /dev/null | grep -q "SHA-256 digest: ${expected}" || fail "signature"
echo "APK Quest vérifié : ${version}, $(du -h "$apk" | cut -f1)"
