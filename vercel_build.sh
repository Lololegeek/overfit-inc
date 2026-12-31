#!/usr/bin/env bash
# Build Vercel de la branche `web` : recolle sur place, dans public/ (le dossier
# servi), les gros fichiers découpés par publish_web.sh.
set -euo pipefail

while IFS= read -r -d '' first; do
  whole="${first%.part00}"
  cat "${whole}".part[0-9][0-9] > "$whole"
  rm "${whole}".part[0-9][0-9]
  echo "Recollé : ${whole}"
done < <(find public -type f -name '*.part00' -print0)
du -sh public public/jouer
