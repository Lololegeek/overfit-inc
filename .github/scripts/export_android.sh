#!/usr/bin/env bash
# Exporte l'APK Android d'une version et le copie dans dist/.
# Usage : export_android.sh X.Y.Z   (Godot doit être dans le PATH, ressources déjà importées)
#
# Signature : avec les secrets ANDROID_KEYSTORE_BASE64, ANDROID_KEYSTORE_PASSWORD et
# ANDROID_KEY_ALIAS, l'APK garde la même signature d'une version à l'autre (mise à
# jour sans désinstaller). Sans eux, une clé jetable est créée à chaque build :
# l'APK s'installe, mais il faut désinstaller l'ancienne version avant chaque mise à jour.
set -euo pipefail

version="${1:?Usage : export_android.sh X.Y.Z}"

sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
java="${JAVA_HOME_17_X64:-${JAVA_HOME:-}}"
if [[ -z "$sdk" || -z "$java" ]]; then
  echo "SDK Android ou Java introuvable : pas d'APK pour cette version." >&2
  exit 1
fi

# Godot lit les chemins du SDK et de Java dans ses réglages d'éditeur.
for settings in "$HOME/.config/godot/editor_settings-4.8.tres" "$HOME/.config/godot/editor_settings-4.tres"; do
  mkdir -p "$(dirname "$settings")"
  [[ -f "$settings" ]] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$settings"
  sed -i -E '/^export\/android\/(android_sdk_path|java_sdk_path) = /d' "$settings"
  printf 'export/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "$sdk" "$java" >> "$settings"
done
export JAVA_HOME="$java"

# Code de version croissant : 1.2.3 donne 10203.
IFS=. read -r major minor patch <<< "${version%%-*}"
code=$(( major * 10000 + minor * 100 + patch ))
(( code > 0 )) || code=1
sed -i -E "s|^version/code=.*|version/code=${code}|; s|^version/name=.*|version/name=\"${version}\"|" export_presets.cfg

keystore_dir="$(mktemp -d)"
keystore="${keystore_dir}/release.keystore"
if [[ -n "${ANDROID_KEYSTORE_BASE64:-}" && -n "${ANDROID_KEYSTORE_PASSWORD:-}" && -n "${ANDROID_KEY_ALIAS:-}" ]]; then
  echo "$ANDROID_KEYSTORE_BASE64" | base64 -d > "$keystore"
  alias_name="$ANDROID_KEY_ALIAS"
  password="$ANDROID_KEYSTORE_PASSWORD"
else
  echo "::warning::Pas de clé de signature Android dans les secrets : APK signé avec une clé jetable."
  alias_name="overfit"
  password="$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')"
  "$java/bin/keytool" -genkeypair -v -keystore "$keystore" -alias "$alias_name" \
    -keyalg RSA -keysize 2048 -validity 10000 -storepass "$password" -keypass "$password" \
    -dname "CN=Overfit Inc., O=Overfit Inc., C=FR" > /dev/null
fi
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$alias_name"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$password"

mkdir -p build/android dist
godot --headless --path . --export-release "Android" build/android/OverfitInc.apk
rm -rf "$keystore_dir"

[[ -f build/android/OverfitInc.apk ]] || { echo "Export manquant : build/android/OverfitInc.apk" >&2; exit 1; }
cp build/android/OverfitInc.apk "dist/OverfitInc-v${version}-android.apk"
ls -lh dist
