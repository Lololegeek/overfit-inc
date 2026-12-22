#!/usr/bin/env bash
# Range le contenu d'un dossier sur une branche orpheline `ci-out/<nom>`
# (un seul commit, écrasé à chaque fois), pour le relire hors des artefacts.
# Usage : push_ci_out.sh <nom> <dossier>
set -euo pipefail

name="$1"
source_dir="$2"
branch="ci-out/${name}"

if [[ ! -d "$source_dir" ]] || [[ -z "$(ls -A "$source_dir")" ]]; then
  echo "Rien à publier dans ${source_dir}."
  exit 0
fi

work="$(mktemp -d)"
cp -r "${source_dir}/." "$work/"
# Ces branches ne doivent jamais créer de déploiement Vercel.
printf '{\n  "git": { "deploymentEnabled": false }\n}\n' > "$work/vercel.json"
cd "$work"
git init -q
git checkout -q -b "$branch"
git add -A
git -c user.name="github-actions[bot]" -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
  commit -qm "ci-out: ${name} (${GITHUB_SHA:0:7})"
git push -q --force "https://x-access-token:${GITHUB_TOKEN}@github.com/${GITHUB_REPOSITORY}.git" "HEAD:refs/heads/${branch}"
echo "Publié sur ${branch}."
