# Overfit Inc. — Plan MVP et découpage modules

Référence des décisions : compréhension partagée validée (grill-me). Ce document est la base de travail, à mettre à jour quand une décision change.

## 1. Stack

- Moteur : Godot 4.8 stable, version standard (pas mono). Sur le PC de dev, les exécutables sont dans le dossier `D:\Downloads\Godot_v4.8-stable_win64.exe\` (`Godot_v4.8-stable_win64.exe` pour l'éditeur, `Godot_v4.8-stable_win64_console.exe` pour les tests en ligne de commande).
- Langage : GDScript 2 avec typage statique partout.
- Renderer : Compatibility (requis pour l'export web itch.io).
- Tests : GUT (addon), tests headless sur toute la logique de simulation.
- Données : fichiers JSON versionnés dans `data/`, chargés au démarrage (catalogues, formules de coefficients, événements, personas).
- Cible perf : 60 FPS en 1080p sur RX 6600, 30 FPS minimum sur une carte d'entrée de gamme.

## 2. Principes d'architecture

- **Simulation pure** : tout ce qui calcule (économie, perfs, benchs, contrats, classements, événements) vit dans `src/sim/`, en `RefCounted`, sans dépendance à un nœud ou à la scène. C'est ce qui permet de tester sans lancer le jeu.
- **Déterminisme** : le temps est un entier en ticks (1 jour in-game = N ticks), le RNG est seedé et sauvegardé. Même seed + mêmes actions = même partie.
- **Couche scène** : `src/game/` (liaison entre sim et Godot), `src/ui/` (panneaux Control), `src/world3d/` (bureau, salle serveurs, lit). La scène lit l'état et envoie des commandes à la sim, elle ne calcule rien.
- **Données, pas de code** : catalogues GPU, fournisseurs, benchs, modèles, événements et concurrents sont des JSON, pour équilibrer sans toucher au code.
- **Signaux** : un autoload `EventBus` pour les événements globaux (fin de journée, faillite, résultat de bench). Pas de signal inter-scènes en dur.

## 3. Arborescence cible

```
D:\Code 2\JeuIA\
├─ project.godot
├─ addons/gut/                     (GUT, testing)
├─ data/
│  ├─ gpus.json                    (GPU fictifs, specs réalistes)
│  ├─ quantizations.json           (FP16 à Q2 : bits par poids, pénalité de qualité)
│  ├─ perf_coefficients.json       (équilibrage des formules d'inférence)
│  ├─ scaling_coefficients.json    (loi d'échelle de Chinchilla)
│  ├─ providers.json               (fournisseurs vérifiés et bancals)
│  ├─ open_weight_models.json      (modèles open-weight fictifs)
│  ├─ benches.json                 (4 benchs MVP : raisonnement, code, maths, langues)
│  ├─ clients.json                 (5 types de clients)
│  ├─ competitors.json             (2-3 concurrents MVP, personnalités)
│  └─ events.json                  (5 événements MVP)
├─ src/
│  ├─ sim/
│  │  ├─ core/
│  │  │  ├─ game_clock.gd          (ticks, jours)
│  │  │  ├─ time_scale.gd          (temps réel → ticks, pause/x1/x2/x3)
│  │  │  ├─ rng_service.gd         (RNG seedé)
│  │  │  └─ game_state.gd          (état complet, sérialisable)
│  │  ├─ data/
│  │  │  ├─ data_reader.gd         (lecture validée des champs, erreurs accumulées)
│  │  │  ├─ json_loader.gd         (chargement des fichiers JSON)
│  │  │  ├─ catalog_index.gd       (index par identifiant des catalogues)
│  │  │  └─ game_data.gd           (toutes les données chargées en une fois)
│  │  ├─ economy/
│  │  │  ├─ transaction.gd         (ligne du grand livre)
│  │  │  ├─ ledger.gd              (trésorerie en centimes, transactions)
│  │  │  ├─ recurring_costs.gd     (électricité, loyers, salaires)
│  │  │  └─ bankruptcy.gd          (trésorerie à zéro = faillite)
│  │  ├─ hardware/
│  │  │  ├─ gpu_spec.gd            (VRAM, bande passante, TFLOPS, conso)
│  │  │  ├─ server.gd              (GPU(s), statut, pannes)
│  │  │  └─ gpu_catalog.gd         (chargement de gpus.json)
│  │  ├─ providers/
│  │  │  ├─ provider.gd            (prix, fiabilité, risque d'incident)
│  │  │  └─ rental.gd              (location horaire d'un serveur)
│  │  ├─ models/
│  │  │  ├─ model_spec.gd          (params, archi, contexte, données, cache KV)
│  │  │  ├─ model_catalog.gd       (open-weight de départ)
│  │  │  ├─ quantization.gd        (format de quantification)
│  │  │  └─ quantization_catalog.gd
│  │  ├─ perf/
│  │  │  ├─ inference_perf.gd      (tokens/s, VRAM, latence, batching)
│  │  │  ├─ inference_estimate.gd  (résultat d'une estimation)
│  │  │  ├─ workload.gd            (charge à servir)
│  │  │  └─ perf_coefficients.gd   (coefficients de jeu)
│  │  ├─ bench/
│  │  │  ├─ bench_def.gd           (définition d'un bench)
│  │  │  ├─ bench_catalog.gd
│  │  │  ├─ scaling_coefficients.gd
│  │  │  ├─ model_quality.gd       (perte du modèle, loi d'échelle)
│  │  │  └─ bench_score.gd         (score simulé à partir de la perte)
│  │  ├─ clients/
│  │  │  ├─ client_profile.gd      (type de client, budget, exigences)
│  │  │  ├─ contract.gd            (SLA, rémunération, pénalités, durée)
│  │  │  ├─ contract_generator.gd  (génération selon réputation et marché)
│  │  │  └─ sla_check.gd           (validation des métriques vs SLA)
│  │  ├─ reputation/
│  │  │  └─ reputation.gd
│  │  ├─ market/
│  │  │  ├─ leaderboard.gd         (classement par bench)
│  │  │  ├─ composite_ranking.gd   (classement composite)
│  │  │  └─ season.gd              (saison de 3 mois in-game)
│  │  ├─ competitors/
│  │  │  ├─ npc_company.gd         (état d'un concurrent)
│  │  │  └─ npc_release_plan.gd    (rythme de sortie selon personnalité)
│  │  ├─ events/
│  │  │  ├─ event_def.gd
│  │  │  └─ event_director.gd      (tirage et application des événements)
│  │  ├─ progression/
│  │  │  └─ company_tier.gd        (paliers, déblocages au seuil d'argent)
│  │  ├─ staff/
│  │  │  └─ employee.gd            (infra, commercial au MVP)
│  │  └─ save/
│  │     ├─ save_slots.gd          (3 slots)
│  │     ├─ save_migrator.gd       (migration de versions)
│  │     └─ save_codec.gd          (JSON ⇄ GameState)
│  ├─ game/
│  │  ├─ game_controller.gd        (boucle, vitesse, commandes joueur)
│  │  ├─ event_bus.gd              (autoload EventBus)
│  │  ├─ build_info.gd             (nom et version du build)
│  │  └─ main.tscn / main.gd       (scène de démarrage)
│  ├─ ui/
│  │  ├─ dashboard_panel.gd
│  │  ├─ contracts_panel.gd
│  │  ├─ servers_panel.gd
│  │  ├─ rankings_panel.gd
│  │  └─ time_controls.gd
│  └─ world3d/
│     ├─ office_room.tscn          (bureau, lit)
│     ├─ server_room.tscn          (racks)
│     └─ player_character.gd       (sommeil, énergie visibles)
├─ tests/                          (même arborescence que src/, un test_*.gd par module)
│  ├─ fixtures/                    (fichiers JSON de test)
│  └─ sim/...                      (test_game_clock.gd, test_ledger.gd, test_bench_score.gd...)
├─ tools/
│  └─ bench_table.gd               (table des scores attendus, pour l'équilibrage)
└─ docs/
   ├─ PLAN_MVP.md
   ├─ VERSIONING.md                (versions, commits, releases)
   └─ FORMULES.md                  (formules de simulation documentées)
```

## 4. Périmètre MVP

**Inclus :**
- Temps accéléré (1 jour = 10 min à x1, x1/x2/x3, pause), fin de journée déclenche autosave.
- Personnage : énergie et sommeil (le lit), influe sur la productivité.
- Location de serveurs : 2 fournisseurs (1 vérifié et cher, 1 bancal et drôle avec pannes).
- Modèles open-weight fictifs : 3 à 4 modèles de tailles différentes.
- Formules de perf : tokens/s, VRAM, latence, batching.
- Benchs : 3 à 4 benchs simulés (raisonnement, code, maths, langues).
- Contrats : 5 types de clients, SLA chiffrés (débit, latence, score de bench), rémunération, pénalités, réputation.
- Économie : revenus par contrat, électricité, location, loyer, salaires (1 ou 2 employés), emprunt, faillite.
- Concurrents : 2 ou 3 NPC avec personnalité et rythme de sortie, classements par bench et composite par saison.
- Événements : 5 événements (panne, fuite, contamination de bench, pénurie de GPU, faillite de fournisseur).
- Progression : 5 paliers, déblocage uniquement par seuil d'argent.
- Sauvegardes : 3 slots, autosave en fin de journée, JSON versionné avec migration.
- Interface minimale (5 panneaux listés ci-dessus) et une scène 3D de base (bureau avec lit, salle serveurs).

**Exclus du MVP (décision de lecture, à confirmer) :**
- Entraînement de modèles par le joueur : prévu en phase 1.5 (Q9 le veut, Q8 le reporte).
- Achat de matériel et datacenter : phase 1.5.
- API, abonnements, quotas, prix : phase 2.
- Équipe complète, moral, recrutement étendu : phase 2.
- Musique, sons, anglais : après le MVP.

## 5. Jalons

Chaque jalon a un critère de validation. On ne passe au suivant que si le critère est vérifié (tests verts ou test manuel documenté).

**M0 — Mise en place** ✅ terminé (v0.2.1)
- Projet Godot 4.8 créé dans `D:\Code 2\JeuIA`, renderer Compatibility, arborescence ci-dessus.
- GUT installé, un test vide qui passe, autoload `EventBus` vide.
- Critère : le projet s'ouvre sans erreur, `gut` lance les tests et les passe.
- En plus : dépôt GitHub privé, CI qui teste et publie une release (builds Windows et Web) à chaque commit, scène de démarrage 3D qui affiche la version.

**M1 — Cœur de simulation** (headless) ✅ terminé (v0.18.1)
- `game_clock`, `rng_service`, `ledger`, `gpu_spec`, `model_spec`, `inference_perf`, `bench_score`, chargement JSON.
- Formules documentées dans `docs/FORMULES.md`.
- Critère : tous les tests de `game_clock`, `ledger`, `inference_perf`, `bench_score` passent. Un même seed donne la même partie.
- Résultat : 104 tests verts, dont un test de déterminisme (même seed = même partie, y compris après sauvegarde et rechargement). Catalogues : 11 GPU, 9 modèles open-weight, 7 quantifications, 4 benchs calibrés sur les scores réels.

**M2 — Contrats et clients** ✅ terminé (v0.52.0)
- `client_profile`, `contract`, `contract_generator`, `sla_check`, `reputation`.
- Critère : un contrat généré est satisfait ou non selon les métriques simulées, rémunération et pénalité correctes, test de `sla_check` vert.
- Résultat : 5 types de clients (`data/clients.json`), réglages économiques (`data/economy.json`), `Company` qui clôt chaque journée, interface de gestion jouable sur le PC du garage. 164 tests verts. Suivi détaillé : `docs/ETAT_AVANCEMENT.md`.

**M3 — Économie et fournisseurs**
- `provider`, `rental`, `recurring_costs`, `bankruptcy`, `loan`, `employee` (infra et commercial).
- Critère : une journée complète se calcule (revenus - coûts), une trésorerie à zéro déclenche la faillite, le fournisseur bancal tombe en panne selon sa probabilité (test seedé).

**M4 — Concurrents et classements**
- `npc_company`, `npc_release_plan`, `leaderboard`, `composite_ranking`, `season`.
- Critère : les concurrents sortent des modèles selon leur personnalité, un classement par bench et le composite sont recalculés chaque saison.

**M5 — Événements et progression**
- `event_def`, `event_director`, `company_tier`, 5 événements, `events.json`.
- Critère : les événements se déclenchent avec le seed, les paliers se débloquent au seuil d'argent uniquement.

**M6 — Sauvegarde**
- `save_slots`, `save_codec`, `save_migrator`, autosave en fin de journée.
- Critère : save puis load redonne le même `GameState` (test de round-trip), une migration de v1 vers v2 passe.

**M7 — Interface minimale**
- 5 panneaux (`dashboard`, `contracts`, `servers`, `rankings`, `time_controls`), branchés sur `game_controller`.
- Critère : toutes les actions du joueur (accepter un contrat, louer un serveur, lancer un modèle, faire un bench) fonctionnent et se reflètent dans la sim.

**M8 — Scène 3D de base**
- `office_room.tscn` (bureau, lit), `server_room.tscn` (racks), `player_character.gd` (énergie et sommeil visibles).
- Critère : le personnage va dormir au lit en fin de journée, la salle serveurs reflète le nombre de serveurs loués.

**M9 — Équilibrage et performance** (simulation équilibrée et testée sur 360 jours, FPS à mesurer)
- Playtest de 3 saisons, tuning des coefficients JSON, mesure FPS sur RX 6600.
- Critère : 60 FPS en 1080p sur RX 6600, partie jouable sur 3 saisons sans blocage.

## 6. Post-MVP (phases suivantes)

- **Phase 1.5** : entraînement de modèles par le joueur (archi, données, budget GPU, échecs), achat de matériel, premier datacenter.
- **Phase 2** : API, abonnements, quotas, simulation de prix. ✅ fait (appli Overfit Cloud, `src/sim/products/`).
- **Phase 3** : équipe complète (moral, recrutement), plus de concurrents, plus d'événements, export itch.io (web).

## 7. Risques et points ouverts

- GDScript et performance : si la simulation ralentit avec beaucoup de serveurs, les modules `src/sim/` sont isolés et pourront être portés en GDExtension (Rust) sans toucher à l'interface.
- Export web : vérifier tôt (M9 au plus tard) que le renderer Compatibility et les threads passent sur itch.io.
- Noms des concurrents et fournisseurs : à valider un par un avant intégration (parodies de marques réelles).
- Audio et localisation anglaise : non décidés, hors MVP.
