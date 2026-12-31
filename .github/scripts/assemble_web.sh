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

# Étape provisoire : le jeu reste à la racine et la page attend dans apercu/,
# le temps de la contrôler en vrai. Tout ce bloc part au commit suivant.
mkdir "$out/apercu"
(cd "$out" && mv index.html css js img media fonts apercu/)
cp -r "${build_dir}/." "$out/"
cat > "$out/apercu/tel.html" <<'HTML'
<!doctype html><meta charset="utf-8"><title>Aperçu téléphone</title>
<style>body{margin:0;background:#888;display:flex;gap:12px}iframe{border:0;width:390px;height:960px;flex:none}</style>
<script>
const q = new URLSearchParams(location.search);
const y = Number(q.get("y") || 0);
for (let i = 0; i < 4; i++) {
  const f = document.createElement("iframe");
  f.src = "index.html";
  f.onload = () => {
    const d = f.contentDocument;
    if (q.get("a")) d.documentElement.dataset.appareil = q.get("a");
    d.querySelectorAll("img").forEach((m) => { m.loading = "eager"; });
    d.documentElement.style.scrollBehavior = "auto";
    setTimeout(() => f.contentWindow.scrollTo(0, y + i * 880), 1500);
  };
  document.body.append(f);
}
</script>
HTML
