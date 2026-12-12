# État d'avancement — Overfit Inc.

Document de passation : il permet à un agent (ou un humain) qui reprend le projet sur une autre machine de continuer sans rien re-découvrir. À mettre à jour à chaque fin de session de travail.

Dernière mise à jour : 12/12/2026, version **v0.52.0** (commit `49c43cf`).

## 1. Le jeu en bref

**Overfit Inc.** (titre de travail d'origine : « AI Simulator ») est un tycoon 3D solo stylisé. Le joueur fonde une startup d'IA dans un garage, avec une RX 6600 et beaucoup trop d'optimisme.

- Il incarne un vrai personnage, à la Big Ambitions : vue à la première personne, un lit, du temps accéléré. Un jour de jeu dure 10 minutes réelles en x1, avec les vitesses x1, x2, x3 et une pause.
- Il sert des modèles open-weight parodiques (Lama/Metta, Qwan/Alibubba, DeepSick…) à des clients sous contrat avec SLA, et gagne de la réputation.
- Plus tard :
  - louer des serveurs (hébergeur cher et fiable, ou hébergeur chinois douteux et drôle), puis acheter du matériel et un datacenter ;
  - 4 à 6 concurrents PNJ, classements par bench et classement composite par saison ;
  - environ 20 événements, 5 paliers débloqués par l'argent seulement, 3 emplacements de sauvegarde et une sauvegarde automatique par jour.
- Ton : humour. Le matériel douteux et les modèles chinois bancals ont chacun une phrase drôle (`flavor_text` dans les JSON).

Décisions de design complètes, jalons et arborescence : `docs/PLAN_MVP.md`. Formules : `docs/FORMULES.md`. Direction artistique : `docs/ART_DIRECTION.md`.

## 2. Règles de travail (obligatoires)

- **Une modification = un commit = un push.** Messages en Conventional Commits, description en français à l'infinitif, par exemple `feat(sim): …`, `fix(ui): …`. Chaque push déclenche la CI, qui teste, exporte (Windows et Web) et publie une release `vX.Y.Z`. Détails : `docs/VERSIONING.md`.
- Footer des commits écrits par Claude : `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Lancer les tests avant chaque push. Un commit dont les tests échouent n'a pas de release.
- Code :
  - GDScript à typage strict : `untyped_declaration` est une erreur, donc tout doit être typé ;
  - un fichier = une responsabilité ;
  - commentaires et textes du jeu en français ;
  - la simulation pure (`RefCounted`) va dans `src/sim/` et ne dépend jamais des scènes.
- Données d'équilibrage dans `data/*.json`, jamais en dur dans le code.
- Avant de pousser une modification de `.github/workflows/`, attendre la fin des runs CI en cours, sinon le tag est refusé avec une erreur 403.

## 3. Mise en route sur une nouvelle machine

1. Cloner le dépôt privé : `gh repo clone Lololegeek/overfit-inc`.
2. Installer **Godot 4.8 stable** (version standard, pas .NET). Sur la machine d'origine, il se trouve dans `D:\Downloads\Godot_v4.8-stable_win64.exe\` (fichiers `Godot_v4.8-stable_win64.exe` et `_console.exe`).
3. Importer puis lancer les tests :

   ```bash
   godot --headless --path . --import
   godot --headless --path . -s addons/gut/gut_cmdln.gd
   ```

   Résultat attendu : **164 tests, tous verts**. GUT 9.7.1 est inclus dans `addons/gut`.
4. Lancer le jeu : `godot --path .`. La scène principale est `src/game/main.tscn`.
5. Équilibrage des contrats en console :

   ```bash
   godot --headless --path . -s tools/contract_balance.gd -- 30 qwan_2_5_7b q4 1
   ```

   Les arguments sont : jours, modèle, quantification, seed.
6. Blender (optionnel, pour les modèles 3D) : la source est `art/blender/garage.blend`. Le pipeline Blender → glb est décrit dans `docs/ART_DIRECTION.md`. Les textures Poly Haven se récupèrent avec `python tools/polyhaven_fetch.py model|texture <id> --res 1k`.

Piège : un script lancé avec `-s` n'a pas les autoloads (`EventBus`). Pour tester une scène complète hors GUT, passer par une petite scène `.tscn`. Les fichiers `tools/_*` sont ignorés par git et servent aux captures locales.

## 4. Ce qui est fait

### M0 et M1 : socle et simulation

- Projet Godot avec le renderer Compatibility, dépôt GitHub privé, CI avec une release par commit.
- Simulation pure dans `src/sim/` :
  - horloge (`GameClock`, `TimeScale`), aléatoire seedé (`RngService`), grand livre en centimes (`Ledger`) ;
  - catalogues JSON : 20 GPU, 18 modèles, 7 quantifications, 4 benchs ;
  - performances d'inférence (`InferencePerf`) et scores de bench (`BenchScore`).
- Déterminisme testé : même seed = même partie.

### 3D et jeu à la première personne

- Garage détaillé : modèles faits dans Blender et assets CC0 de Poly Haven (crédits dans `docs/CREDITS.md`). Contenu :
  - rack 42U configurable (`ServerRack3D` et `RackLayout`) ;
  - PC, écrans à image émissive, lit, bureau, lampes ;
  - cycle jour/nuit (`DaylightCycle`).
- Joueur à la première personne (`FirstPersonPlayer`) : marche, course, interactions avec la touche E par raycast sur des `Interactable` :
  - dormir jusqu'à 7 h ;
  - s'asseoir au PC ;
  - phrases drôles sur le rack, les portes et le tableau électrique.
- HUD :
  - horloge, vitesse du temps, trésorerie ;
  - réticule, invite E, notifications, fondu au noir.
- Menu pause.
- Contrôles (touches physiques) : ZQSD/WASD, Maj pour courir, E, Échap, Espace pour la pause du temps, 1/2/3 pour la vitesse.

### M2 : contrats, clients, réputation (fait, critère validé)

- Données :
  - `data/clients.json` : 5 types de clients (étudiant fauché, startup « disruptive », PME du coin, labo de recherche, grand compte), chacun avec ses fourchettes d'exigences, de paie, une réputation minimale, des noms et des demandes drôles ;
  - `data/economy.json` : 1 500 € de départ, réputation 10, loyer 15 €/jour, électricité 0,25 €/kWh, RX 6600 de départ, cadence des offres, gains et pertes de réputation.
- `src/sim/clients/` :
  - `ClientProfile` et `ClientCatalog` ;
  - `Contract` (statuts : offre, en cours, terminé, résilié, expiré) ;
  - `ContractGenerator` (tirage pondéré, paie selon la difficulté) ;
  - `SlaCheck` et `SlaResult` (vérifie débit, latence, score de bench et VRAM).
- `src/sim/reputation/reputation.gd` : réputation de 0 à 100, avec des libellés.
- `src/sim/company/` :
  - `Company` : état de l'entreprise, actions `deploy`, `accept`, `cancel`, et `end_day` qui paie les contrats ou applique les pénalités, prélève loyer et électricité, fait expirer les offres et en génère de nouvelles ;
  - `Deployment` : une machine qui sert un modèle, partagée entre plusieurs contrats ;
  - `DayReport` et `Money` (formatage « 1 234,50 € »).
- Côté jeu :
  - `src/game/game_session.gd` (`GameSession`, nœud de `main.tscn`) relie `Company` aux jours de jeu ;
  - à chaque `day_started`, la journée précédente est close et son bilan s'affiche en notification.
- Interface actuelle, **à refaire** (voir section 5) : `src/ui/computer/` contient une fenêtre « Overfit OS » centrée avec trois onglets :
  - Contrats : cartes avec prévision de SLA, boutons Accepter et Résilier (résilier demande deux clics) ;
  - Machine : choix du modèle et de la quantification, aperçu VRAM, débit et scores, puis déploiement ;
  - Finances : chiffres clés, bilan de la veille, transactions.
- Équilibrage mesuré avec `tools/contract_balance.gd` : avec Qwan 2.5 7B en Q4 sur la RX 6600, environ 1 500 € deviennent 11 000 à 14 000 € en 30 à 40 jours. La réputation monte à 40–70 puis oscille quand la machine sature. C'est volontaire : la saturation pousse à louer des serveurs (M3).

## 5. Tâche en cours : vraie interface de PC

Demande du joueur : « fais une vraie UI PC à la PC Building Simulator un peu ». Prévu, rien n'est commencé :

- Remplacer la fenêtre centrée par un **bureau plein écran** :
  - fond d'écran ;
  - icônes d'applications sur le bureau (double-clic pour ouvrir) ;
  - **barre des tâches** avec menu Démarrer, applications ouvertes, zone de notification (trésorerie, réputation, horloge).
- **Fenêtres d'applications** déplaçables par la barre de titre, avec boutons réduire et fermer, et mise au premier plan au clic.
- Applications :
  - réutiliser les pages existantes (`ContractsPage`, `MachinePage`, `FinancePage`) comme contenu de fenêtres, par exemple « ClientHub » (contrats), « GPU Manager » (machine) et « Banque » (finances) ;
  - éventuellement une messagerie où les offres arrivent comme des courriels drôles.
- Contraintes :
  - garder `OsStyle` ;
  - les boutons restent en `focus_mode = FOCUS_NONE` pour qu'Espace reste la pause du temps ;
  - E ou Échap fait toujours se lever du bureau ;
  - les tests `tests/game/test_main_scene.gd` cherchent les boutons « Déployer », « Accepter » et « Résilier », et utilisent `ComputerOverlay.show_tab(Tab.X)` : à adapter, par exemple en remplaçant par une fonction d'ouverture d'application.
- Vérification visuelle : une scène locale `tools/_ui_shot.tscn` (non commitée) qui instancie `main.tscn`, s'assoit au PC et enregistre des PNG de chaque écran.

## 6. Prochaines étapes (ordre conseillé)

1. Terminer la vraie interface de PC (section 5).
2. **M3, économie et fournisseurs** :
   - location de serveurs chez deux fournisseurs (fiable et cher, ou douteux, drôle et sujet aux pannes) ;
   - coûts récurrents, faillite, prêt ;
   - choisir la machine lors de l'acceptation d'un contrat (aujourd'hui tout part sur `Company.HOME_DEPLOYMENT`).
3. M6, sauvegarde : `Company` n'a pas encore de `to_dict` et `from_dict` (`Ledger`, `Reputation`, `RngService` et `GameClock` en ont déjà).
4. M4 (concurrents et classements), puis M5 (événements et paliers), puis M9 (équilibrage et performance).
5. Dette connue :
   - le build Windows pèse environ 160 Mo (textures Poly Haven en 1k) ;
   - l'export web n'a jamais été testé dans un navigateur ;
   - les `flavor_text` des GPU et des modèles ne s'affichent que dans l'onglet Machine.

## 7. Carte rapide du code

| Où | Quoi |
|----|------|
| `src/sim/` | Simulation pure, testable sans scène |
| `src/game/` | Orchestration : `main.gd`, `GameTime`, `GameSession`, `EventBus` (autoload), `InputActions` |
| `src/ui/hud/`, `src/ui/menus/`, `src/ui/computer/` | Interfaces |
| `src/world3d/` | Garage, joueur, rack, éclairage, interactions |
| `data/` | Catalogues et équilibrage JSON |
| `assets/` | glb, textures, écrans |
| `art/` | Sources Blender, ignorées par Godot (`.gdignore`) |
| `tests/` | Tests GUT, rangés comme `src/` |
| `tools/` | Outils console : `contract_balance.gd`, `bench_table.gd`, `polyhaven_fetch.py` |
