#!/usr/bin/env bash
# Plafonne la taille des textures 3D (matières PBR et textures des modèles)
# avant les exports Web et Android : 512 px au lieu de 1024 divise par quatre
# le poids de ces textures, donc le téléchargement et la mémoire du téléphone.
# Le build Windows, exporté avant, garde la pleine résolution.
# Usage : limit_textures.sh [taille]   (512 par défaut), puis réimporter.
set -euo pipefail

limit="${1:-512}"
count=0
while IFS= read -r -d '' file; do
  grep -q '^importer="texture"' "$file" || continue
  sed -i -E "s|^process/size_limit=.*|process/size_limit=${limit}|" "$file"
  count=$((count + 1))
done < <(find assets/models assets/textures/surfaces \( -name '*.jpg.import' -o -name '*.png.import' \) -print0)
echo "Textures plafonnées à ${limit} px : ${count}"
# Les ciels en photo (panoramas 4096 px) passent à quatre fois la limite.
sky_limit=$((limit * 4))
for file in assets/textures/sky/*.jpg.import; do
  [[ -f "$file" ]] || continue
  sed -i -E "s|^process/size_limit=.*|process/size_limit=${sky_limit}|" "$file"
done
echo "Ciels plafonnés à ${sky_limit} px"
