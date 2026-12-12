#!/usr/bin/env bash
# Écrit les notes de release (Markdown) sur la sortie standard :
# la liste des commits depuis le dernier tag vX.Y.Z, groupés par type.
set -euo pipefail

last_tag="$(git describe --tags --abbrev=0 --match 'v[0-9]*.[0-9]*.[0-9]*' 2>/dev/null || true)"
range="${last_tag:+${last_tag}..}HEAD"

declare -A titles=(
  [feat]="Nouveautés"
  [fix]="Corrections"
  [perf]="Performance"
  [refactor]="Refactorisation"
  [test]="Tests"
  [docs]="Documentation"
  [ci]="CI"
  [build]="Build"
  [chore]="Maintenance"
)
order=(feat fix perf refactor test docs ci build chore)

subjects="$(git log --format='%s (%h)' "$range")"

for type in "${order[@]}"; do
  section="$(grep -E "^${type}(\([^)]*\))?!?:" <<<"$subjects" || true)"
  if [[ -n "$section" ]]; then
    echo "### ${titles[$type]}"
    sed -E 's/^/- /' <<<"$section"
    echo
  fi
done

others="$(grep -vE "^($(IFS='|'; echo "${order[*]}"))(\([^)]*\))?!?:" <<<"$subjects" || true)"
if [[ -n "$others" ]]; then
  echo "### Autres"
  sed -E 's/^/- /' <<<"$others"
  echo
fi

if [[ -n "$last_tag" ]]; then
  echo "Depuis ${last_tag}."
fi
