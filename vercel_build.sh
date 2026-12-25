#!/usr/bin/env bash
# Build Vercel de la branche `web` : recolle les fichiers découpés par
# publish_web.sh et range le jeu dans site/, le dossier servi.
set -euo pipefail

rm -rf site
mkdir site
for file in *; do
  case "$file" in
    site | vercel.json | vercel_build.sh | README.md | *.part[0-9][0-9]) ;;
    *) cp "$file" site/ ;;
  esac
done
for first in *.part00; do
  [[ -e "$first" ]] || continue
  name="${first%.part00}"
  cat "${name}".part[0-9][0-9] > "site/${name}"
done
ls -la site
