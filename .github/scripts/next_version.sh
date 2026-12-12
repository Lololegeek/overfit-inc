#!/usr/bin/env bash
# Calcule la prochaine version SemVer à partir des commits depuis le dernier tag vX.Y.Z.
# Règles : voir docs/VERSIONING.md.
#   - footer "Release-As: X.Y.Z"                  -> version forcée
#   - avant 1.0.0 : feat ou changement cassant     -> MINOR +1, PATCH remis à 0
#                   tout autre type                -> PATCH +1
#   - à partir de 1.0.0 : changement cassant       -> MAJOR +1
#                         feat                     -> MINOR +1
#                         tout autre type          -> PATCH +1
set -euo pipefail

last_tag="$(git describe --tags --abbrev=0 --match 'v[0-9]*.[0-9]*.[0-9]*' 2>/dev/null || true)"
if [[ -z "$last_tag" ]]; then
  range="HEAD"
  base="0.0.0"
else
  range="${last_tag}..HEAD"
  base="${last_tag#v}"
fi

messages="$(git log --format='%B' "$range")"
if [[ -z "$(git rev-list "$range")" ]]; then
  echo "Aucun nouveau commit depuis ${last_tag}." >&2
  exit 1
fi

forced="$(grep -oE '^Release-As: *[0-9]+\.[0-9]+\.[0-9]+' <<<"$messages" | head -n1 | sed -E 's/^Release-As: *//' || true)"
if [[ -n "$forced" ]]; then
  echo "$forced"
  exit 0
fi

IFS=. read -r major minor patch <<<"$base"

breaking=false
feature=false
if grep -qE '^[a-z]+(\([^)]*\))?!:|^BREAKING CHANGE:' <<<"$messages"; then breaking=true; fi
if grep -qE '^feat(\([^)]*\))?!?:' <<<"$messages"; then feature=true; fi

if (( major == 0 )); then
  if $breaking || $feature; then
    minor=$((minor + 1)); patch=0
  else
    patch=$((patch + 1))
  fi
else
  if $breaking; then
    major=$((major + 1)); minor=0; patch=0
  elif $feature; then
    minor=$((minor + 1)); patch=0
  else
    patch=$((patch + 1))
  fi
fi

echo "${major}.${minor}.${patch}"
