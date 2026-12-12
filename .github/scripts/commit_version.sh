#!/usr/bin/env bash
# Calcule la version SemVer d'un commit (HEAD par défaut) de façon déterministe.
#
# On part de l'ancre (le dernier commit publié avant ce calcul, en v0.0.3)
# et on applique, dans l'ordre, la règle de bump de chaque commit suivant.
# Un commit donne donc toujours la même version, quel que soit l'ordre dans lequel
# les runs CI se terminent : plusieurs runs peuvent tourner en parallèle sans collision.
#
# Règles (voir docs/VERSIONING.md) :
#   - footer "Release-As: X.Y.Z"               -> version forcée pour ce commit
#   - avant 1.0.0 : feat ou changement cassant  -> MINOR +1, PATCH = 0
#                   tout autre commit           -> PATCH +1
#   - à partir de 1.0.0 : changement cassant    -> MAJOR +1
#                         feat                  -> MINOR +1
#                         tout autre commit     -> PATCH +1
#
# Usage : commit_version.sh [commit]
set -euo pipefail

readonly ANCHOR_COMMIT="38286a0"
readonly ANCHOR_VERSION="0.0.3"

readonly SUBJECT_FEAT='^feat(\([^)]*\))?!?:'
readonly SUBJECT_BREAKING='^[a-z]+(\([^)]*\))?!:'
readonly FOOTER_BREAKING=$'\n''BREAKING CHANGE:'
readonly FOOTER_RELEASE_AS=$'\n''Release-As: *([0-9]+)\.([0-9]+)\.([0-9]+)'

target="${1:-HEAD}"

if ! git merge-base --is-ancestor "$ANCHOR_COMMIT" "$target"; then
  echo "Le commit ${target} ne descend pas de l'ancre ${ANCHOR_COMMIT}." >&2
  exit 1
fi

IFS=. read -r major minor patch <<<"$ANCHOR_VERSION"

while IFS= read -r -d $'\x1e' record; do
  record="${record#$'\n'}"
  message=$'\n'"${record#*$'\x1f'}"
  subject="${record#*$'\x1f'}"
  subject="${subject%%$'\n'*}"

  if [[ "$message" =~ $FOOTER_RELEASE_AS ]]; then
    major="${BASH_REMATCH[1]}"; minor="${BASH_REMATCH[2]}"; patch="${BASH_REMATCH[3]}"
    continue
  fi

  breaking=false
  feature=false
  if [[ "$subject" =~ $SUBJECT_BREAKING || "$message" == *"$FOOTER_BREAKING"* ]]; then breaking=true; fi
  if [[ "$subject" =~ $SUBJECT_FEAT ]]; then feature=true; fi

  if (( major == 0 )); then
    if $breaking || $feature; then
      minor=$((minor + 1)); patch=0
    else
      patch=$((patch + 1))
    fi
  elif $breaking; then
    major=$((major + 1)); minor=0; patch=0
  elif $feature; then
    minor=$((minor + 1)); patch=0
  else
    patch=$((patch + 1))
  fi
done < <(git log --reverse --format='%H%x1f%B%x1e' "${ANCHOR_COMMIT}..${target}")

echo "${major}.${minor}.${patch}"
