#!/usr/bin/env bash
# Exporte les builds Windows et Web d'une version et les zippe dans dist/.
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
godot --headless --path . --export-release "Web" build/web/index.html

for file in build/windows/OverfitInc.exe build/web/index.html; do
  [[ -f "$file" ]] || { echo "Export manquant : $file" >&2; exit 1; }
done

(cd build/windows && zip -qr "../../dist/OverfitInc-v${version}-windows.zip" .)
(cd build/web && zip -qr "../../dist/OverfitInc-v${version}-web.zip" .)

ls -lh dist
