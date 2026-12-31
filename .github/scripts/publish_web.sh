#!/usr/bin/env bash
# Pousse le site d'une version (page d'accueil et build Web du jeu) sur la branche orpheline `web`, que Vercel
# déploie à chaque push (voir docs/DEPLOIEMENT_WEB.md).
# Usage : publish_web.sh <sha du commit> <version>
set -euo pipefail

sha="$1"
version="$2"
build_dir="build/web"
branch="web"
# GitHub refuse les fichiers de plus de 100 Mo : on découpe au-delà de cette taille.
chunk_size="90m"
chunk_bytes=$((90 * 1024 * 1024))

if [[ ! -f "${build_dir}/index.html" ]]; then
  echo "Pas de build Web, branche ${branch} inchangée."
  exit 0
fi

# Un run plus ancien qui finit après un plus récent ne doit pas écraser le jeu en ligne.
main_head="$(git ls-remote origin refs/heads/main | cut -f1)"
if [[ "$main_head" != "$sha" ]]; then
  echo "Le commit ${sha} n'est plus en tête de main, branche ${branch} inchangée."
  exit 0
fi

work="$(mktemp -d)"
bash .github/scripts/assemble_web.sh "$build_dir" "$work/public" "$version" dist
cp .github/web/vercel.json .github/web/vercel_build.sh .github/web/README.md "$work/"

# Empreinte du site : si rien n'a changé, on ne repousse pas 100 Mo.
build_id="$(cd "$work/public" && find . -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-16)"
echo "$build_id" > "$work/BUILD_ID"
echo "$version" > "$work/VERSION"
if git fetch -q --depth 1 origin "refs/heads/${branch}" 2>/dev/null \
  && [[ "$(git show FETCH_HEAD:BUILD_ID 2>/dev/null)" == "$build_id" ]]; then
  echo "Build Web identique à celui en ligne, branche ${branch} inchangée."
  exit 0
fi

while IFS= read -r -d '' big; do
  split -b "$chunk_size" -d -a 2 "$big" "${big}.part"
  rm "$big"
  echo "Découpé : ${big#"$work"/}"
done < <(find "$work" -type f -size +"${chunk_bytes}"c -print0)

index="$(mktemp -u)"
tree="$(GIT_INDEX_FILE="$index" git --work-tree="$work" add -A . && GIT_INDEX_FILE="$index" git write-tree)"
commit="$(git -c user.name="github-actions[bot]" \
  -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
  commit-tree "$tree" -m "web: build v${version} (${sha:0:7})")"
git push -q -f origin "${commit}:refs/heads/${branch}"
echo "Branche ${branch} : v${version} publiée."
