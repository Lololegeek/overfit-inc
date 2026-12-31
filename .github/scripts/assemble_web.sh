#!/usr/bin/env bash
# Range le site complet : la page d'accueil (site/) à la racine, le jeu dans jouer/.
# Usage : assemble_web.sh <build web du jeu> <dossier de sortie> <version> <dossier des builds à télécharger>
set -euo pipefail

build_dir="$1"
out="$2"
version="$3"
dist_dir="$4"
scripts="$(cd "$(dirname "$0")" && pwd)"
site_dir="$(cd "${scripts}/../.." && pwd)/site"

mkdir -p "$out/jouer"
cp -r "${site_dir}/." "$out/"
rm -f "$out/.gdignore"
cp -r "${build_dir}/." "$out/jouer/"
python3 "${scripts}/render_site.py" "$out/index.html" "$version" "$dist_dir"
python3 "${scripts}/check_site.py" "$out"
