#!/usr/bin/env bash
# Écrit les notes de release (Markdown) d'un commit (HEAD par défaut).
# Une release correspond à un commit : les notes reprennent son message.
# Usage : release_notes.sh [commit]
set -euo pipefail

target="${1:-HEAD}"

declare -A titles=(
  [feat]="Nouveauté"
  [fix]="Correction"
  [perf]="Performance"
  [refactor]="Refactorisation"
  [test]="Tests"
  [docs]="Documentation"
  [ci]="CI"
  [build]="Build"
  [chore]="Maintenance"
)

subject="$(git log -1 --format='%s' "$target")"
body="$(git log -1 --format='%b' "$target" | grep -vE '^Co-Authored-By:' || true)"
sha="$(git rev-parse --short "$target")"

type="${subject%%[(:!]*}"
label="${titles[$type]:-Autre}"

echo "**${label}** · \`${sha}\`"
echo
echo "### ${subject}"
if [[ -n "${body//[[:space:]]/}" ]]; then
  echo
  echo "$body"
fi
