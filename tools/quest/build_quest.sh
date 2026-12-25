#!/usr/bin/env bash
# Construit l'APK autonome pour Meta Quest (3S, 3, 2, Pro).
#
#   tools/quest/build_quest.sh [X.Y.Z] [sortie.apk]
#
# Le projet n'est pas touché : tout se passe dans une copie (dossier BUILD_DIR),
# où l'on ajoute le plugin OpenXR de Meta, les réglages XR et le préréglage
# d'export « Quest ». Il faut Godot 4.8 avec ses modèles d'export dans le PATH,
# Java 17 ou plus (JAVA_HOME) et le SDK Android 36 (ANDROID_HOME).
#
# Signature : la clé de développement de ce dossier, publique par convention.
# Elle ne protège rien mais reste la même d'une version à l'autre, pour
# installer une mise à jour par-dessus l'ancienne sans perdre ses sauvegardes.
set -euo pipefail

VERSION="${1:-0.0.0}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="${2:-$ROOT/build/quest/OverfitInc-VR.apk}"
BUILD_DIR="${BUILD_DIR:-${TMPDIR:-/tmp}/overfit-quest}"
PROJECT="$BUILD_DIR/project"
SDK="${ANDROID_HOME:?Il faut le SDK Android (ANDROID_HOME)}"
JAVA="${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")}"
TEMPLATES="${GODOT_TEMPLATES:-$HOME/.local/share/godot/export_templates/4.8.stable}"

PLUGIN_VERSION="5.2.1-stable"
PLUGIN_SHA="feeac18cae3274b007607ddd032bdf4aaf3f1f60cba13619b7d7e02019dee2f8"
PLUGIN_URL="https://github.com/GodotVR/godot_openxr_vendors/releases/download/$PLUGIN_VERSION/godotopenxrvendorsaddon.zip"

echo "== Copie du projet"
mkdir -p "$PROJECT"
# On garde .godot d'une fois sur l'autre : seuls les fichiers changés sont réimportés.
find "$PROJECT" -mindepth 1 -maxdepth 1 ! -name .godot ! -name android -exec rm -rf {} +
tar -C "$ROOT" -cf - --exclude=./.git --exclude=./.godot --exclude=./build --exclude=./dist --exclude=./tests \
  --exclude='./tools/_*' --exclude=./art --exclude=./docs --exclude=./android --exclude=./addons/godotopenxrvendors \
  --exclude=./addons/gut . | tar -C "$PROJECT" -xf -

echo "== Plugin OpenXR de Meta"
ZIP="$BUILD_DIR/vendors-$PLUGIN_VERSION.zip"
[[ -f "$ZIP" ]] || curl -fsSL -o "$ZIP" "$PLUGIN_URL"
echo "$PLUGIN_SHA  $ZIP" | sha256sum -c --quiet
rm -rf "$BUILD_DIR/plugin" && mkdir -p "$BUILD_DIR/plugin" && unzip -q "$ZIP" -d "$BUILD_DIR/plugin"
mkdir -p "$PROJECT/addons" && cp -r "$BUILD_DIR/plugin/asset/addons/godotopenxrvendors" "$PROJECT/addons/"

echo "== Réglages XR et préréglage d'export"
python3 "$ROOT/tools/quest/configure.py" "$PROJECT" "$VERSION"

echo "== Modèle de compilation Android"
mkdir -p "$PROJECT/android/build"
unzip -q -o "$TEMPLATES/android_source.zip" -d "$PROJECT/android/build"
touch "$PROJECT/android/build/.gdignore"
chmod +x "$PROJECT/android/build/gradlew"
echo "4.8.stable" > "$PROJECT/android/.build_version"

SETTINGS_DIR="$HOME/.config/godot"
mkdir -p "$SETTINGS_DIR"
for settings in "$SETTINGS_DIR/editor_settings-4.8.tres" "$SETTINGS_DIR/editor_settings-4.tres"; do
  [[ -f "$settings" ]] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$settings"
  sed -i -E '/^export\/android\/(android_sdk_path|java_sdk_path) = /d' "$settings"
  printf 'export/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "$SDK" "$JAVA" >> "$settings"
done
export JAVA_HOME="$JAVA"
for kind in DEBUG RELEASE; do
  export "GODOT_ANDROID_KEYSTORE_${kind}_PATH=$ROOT/tools/quest/debug.keystore"
  export "GODOT_ANDROID_KEYSTORE_${kind}_USER=androiddebugkey"
  export "GODOT_ANDROID_KEYSTORE_${kind}_PASSWORD=android"
done

echo "== Import et export"
mkdir -p "$(dirname "$OUT")"
# Un APK resté d'une fois précédente ferait passer un export raté pour bon.
rm -f "$BUILD_DIR/quest.apk"
godot --headless --path "$PROJECT" --import > "$BUILD_DIR/import.log" 2>&1 || true
godot --headless --path "$PROJECT" --export-release "Quest" "$BUILD_DIR/quest.apk" 2>&1 | tee "$BUILD_DIR/export.log" | grep -vE "^(\[|savepack|reimport)" | tail -40
[[ -f "$BUILD_DIR/quest.apk" ]] || { echo "Export manquant, voir $BUILD_DIR/export.log" >&2; exit 1; }
cp "$BUILD_DIR/quest.apk" "$OUT"
ls -lh "$OUT"
