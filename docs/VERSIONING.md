# Versionnage et releases

## Principe

Chaque push sur `main` déclenche la CI. Si les tests passent, elle calcule la version du commit, l'injecte dans `project.godot`, exporte le jeu et publie une release GitHub taguée `vX.Y.Z` avec les builds en pièces jointes (Windows, web, Android, puis Meta Quest quelques minutes plus tard : voir `docs/VR.md`). Une release = un commit, et ses notes reprennent le message du commit.

## Numéro de version (SemVer)

`MAJOR.MINOR.PATCH`, calculé par `.github/scripts/commit_version.sh`. Le calcul est **déterministe** : on part de l'ancre (le commit `38286a0`, publié en `v0.0.3` avant le passage à ce calcul) et on applique la règle de chaque commit suivant, dans l'ordre. Un commit a donc toujours la même version, même si plusieurs runs CI tournent en parallèle ou se terminent dans le désordre. Seul le commit en tête de `main` est marqué « Latest ».

**Avant 1.0.0** (phase de développement du MVP), chaque commit applique :

| Commit                                  | Effet                       |
|-----------------------------------------|-----------------------------|
| `feat` ou changement cassant            | `MINOR` +1, `PATCH` = 0     |
| tout autre type (`fix`, `docs`, `ci`…)  | `PATCH` +1                  |

**À partir de 1.0.0** : changement cassant = `MAJOR` +1, `feat` = `MINOR` +1, le reste = `PATCH` +1.

**Version forcée** : un footer `Release-As: 1.0.0` dans un message de commit impose la version. On l'utilisera pour sortir la 1.0.0 à la fin du MVP.

## Format des commits (Conventional Commits)

```
type(portée): description courte en français, à l'infinitif

Corps optionnel : le pourquoi du changement, ce qui n'est pas évident.
```

Types : `feat` (fonctionnalité du jeu), `fix` (correction), `perf`, `refactor`, `test`, `docs`, `ci`, `build`, `chore`.
Portées courantes : `sim`, `economy`, `hardware`, `bench`, `clients`, `market`, `ui`, `world3d`, `save`, `ci`, `godot`.
Changement cassant (sauvegardes incompatibles, par exemple) : `type!:` ou un footer `BREAKING CHANGE:`.

## Règle de travail

Une modification = un commit = un push. Chaque push produit sa propre release, à condition que les tests passent : un commit dont les tests échouent n'est pas publié, et son numéro de version est sauté.

**Commits qui modifient `.github/workflows/`** : le jeton de la CI n'a pas le droit `workflows`, et GitHub refuse de créer un tag sur un commit dont les workflows diffèrent de ceux de `main` (erreur 403 « Resource not accessible by integration »). Avant de pousser un tel commit, attendre que tous les runs précédents aient publié leur release. Si une release manque quand même, la créer à la main :

```powershell
gh release create vX.Y.Z --target <sha> --title "Overfit Inc. vX.Y.Z" --notes "..." --latest=false
```

`commit_version.sh <sha>` et `release_notes.sh <sha>` donnent la version et les notes du commit.
