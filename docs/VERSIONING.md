# Versionnage et releases

## Principe

Chaque push sur `main` déclenche la CI. Si les tests passent, elle calcule la version suivante, l'injecte dans `project.godot`, exporte le jeu et publie une release GitHub taguée `vX.Y.Z` avec les builds en pièces jointes.

## Numéro de version (SemVer)

`MAJOR.MINOR.PATCH`, calculé automatiquement par `.github/scripts/next_version.sh` à partir des messages de commit depuis le dernier tag.

**Avant 1.0.0** (phase de développement du MVP) :

| Commits depuis le dernier tag              | Effet                       |
|--------------------------------------------|-----------------------------|
| au moins un `feat` ou un changement cassant | `MINOR` +1, `PATCH` = 0     |
| sinon (`fix`, `docs`, `chore`, `ci`…)      | `PATCH` +1                  |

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

Une modification = un commit = un push. Chaque push produit sa propre release.
