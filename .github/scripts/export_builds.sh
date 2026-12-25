#!/usr/bin/env bash
# Exporte les builds Windows et Web d'une version et les zippe dans dist/
# (textures 3D plafonnées à 512 px pour le Web et Android),
# puis tente l'APK Android (un échec Android n'empêche pas la release).
# Usage : export_builds.sh X.Y.Z   (Godot doit être dans le PATH)
set -euo pipefail

version="${1:?Usage : export_builds.sh X.Y.Z}"

# La version affichée en jeu vient de project.godot.
sed -i -E "s|^config/version=.*|config/version=\"${version}\"|" project.godot
grep -q "^config/version=\"${version}\"" project.godot || {
  echo "config/version introuvable dans project.godot" >&2
  exit 1
}

godot --headless --path . --import

mkdir -p build/windows build/web dist

godot --headless --path . --export-release "Windows Desktop" build/windows/OverfitInc.exe

# Web et téléphone : textures 3D plafonnées pour charger plus vite (Windows garde le 1024 px).
bash "$(dirname "$0")/limit_textures.sh" 512
godot --headless --path . --import

godot --headless --path . --export-release "Web" build/web/index.html

for file in build/windows/OverfitInc.exe build/web/index.html; do
  [[ -f "$file" ]] || { echo "Export manquant : $file" >&2; exit 1; }
done

# Raccourci qui ouvre le jeu directement dans un casque relié au PC.
cp "tools/windows/Overfit Inc VR.bat" build/windows/
(cd build/windows && zip -qr "../../dist/OverfitInc-v${version}-windows.zip" .)
(cd build/web && zip -qr "../../dist/OverfitInc-v${version}-web.zip" .)

# Le build Android est un bonus : s'il échoue, Windows et Web sortent quand même.
bash "$(dirname "$0")/export_android.sh" "$version" || echo "::warning::Export Android échoué, release sans APK."

ls -lh dist
