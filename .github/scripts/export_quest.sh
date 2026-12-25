#!/usr/bin/env bash
# Construit l'APK Meta Quest d'une version et le range dans dist/.
# Usage : export_quest.sh X.Y.Z   (Godot et ses modèles d'export doivent être installés)
set -euo pipefail

version="${1:?Usage : export_quest.sh X.Y.Z}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
apk="$root/dist/OverfitInc-v${version}-quest.apk"

export ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT:?SDK Android introuvable}}"
export JAVA_HOME="${JAVA_HOME_17_X64:-${JAVA_HOME:?Java 17 introuvable}}"

# Versions demandées par le modèle Android de Godot 4.8 ; rien à faire si l'image les a déjà.
for package in "platforms;android-36" "build-tools;36.1.0"; do
  [[ -d "$ANDROID_HOME/${package/;//}" ]] || "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" "$package" > /dev/null
done

mkdir -p "$root/dist"
bash "$root/tools/quest/build_quest.sh" "$version" "$apk"
bash "$root/tools/quest/check_apk.sh" "$apk" "$version"
