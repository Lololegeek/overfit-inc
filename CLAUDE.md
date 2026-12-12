# Overfit Inc. — instructions pour les agents

Avant tout travail, lire **`docs/ETAT_AVANCEMENT.md`** : il contient l'état du projet, la tâche en cours, la mise en route et les prochaines étapes. Le mettre à jour en fin de session.

Règles :
- Répondre en français.
- Une modification = un commit Conventional Commits en français = un push. Chaque push produit une release CI (`docs/VERSIONING.md`).
- Lancer les tests GUT avant chaque push : `godot --headless --path . -s addons/gut/gut_cmdln.gd`.
- GDScript à typage strict, un fichier par responsabilité, simulation pure dans `src/sim/`, équilibrage dans `data/*.json`.

Documents de référence : `docs/PLAN_MVP.md` (design et jalons), `docs/FORMULES.md`, `docs/ART_DIRECTION.md`, `docs/CREDITS.md`.
