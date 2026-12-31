# État d'avancement — Overfit Inc.

Document de passation : il permet à un agent (ou un humain) qui reprend le projet sur une autre machine de continuer sans rien re-découvrir. À mettre à jour à chaque fin de session de travail.

Dernière mise à jour : 31/12/2026 (robots rentables, agences, Gratte-Cloud et Folies visibles dans la rue, sur la branche `feat/robots-et-gratte-cloud` : voir la fin de la section 4). Avant : 25/12/2026 (modèles 3D refaits, établi, version Quest 3S : voir la fin de la section 4 ; avant cela, grosse mise à jour vers la 1.0 : robots, agents IA, assistant IA et gadgets IA vendus au public, objets à attraper ; nuit du 23 au 24 : parties complètes jouées par un bot, écrans de fin, notifications, vitrine et écran de bord du garage, saison 9). Tout est sur `main` et **publié** : la CI refonctionne depuis le 24/12 (le blocage de facturation du compte GitHub est levé), chaque push redonne une release (v0.227.0 et suivantes).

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
- Pas de branche ni de PR : le joueur veut un push direct sur `main` à chaque commit.
- Piège : un `class_name` qui porte le nom d'une classe native de Godot 4.8 (par exemple `VirtualJoystick`) casse les tests en silence (GUT ignore le fichier). Chercher `SCRIPT ERROR` dans la sortie des tests, pas seulement le total.

## 3. Mise en route sur une nouvelle machine

1. Cloner le dépôt privé : `gh repo clone Lololegeek/overfit-inc`.
2. Installer **Godot 4.8 stable** (version standard, pas .NET). Sur la machine d'origine, il se trouve dans `D:\Downloads\Godot_v4.8-stable_win64.exe\` (fichiers `Godot_v4.8-stable_win64.exe` et `_console.exe`).
3. Importer puis lancer les tests :

   ```bash
   godot --headless --path . --import
   godot --headless --path . -s addons/gut/gut_cmdln.gd
   ```

   Résultat attendu : **plus de 800 tests, tous verts** (866 le 31/12), et aucune ligne `SCRIPT ERROR`. GUT 9.7.1 est inclus dans `addons/gut`. Pendant `--import`, une erreur « No loader found for resource Inter-Medium.otf » peut apparaître : elle est sans gravité (la police n'est pas encore importée à ce moment-là).
4. Lancer le jeu : `godot --path .`. La scène principale est `src/game/boot.tscn` (écran titre), qui charge ensuite `src/game/main.tscn`.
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
- HUD (refait, voir « Interface, logo et polices ») : réticule, invite E, notifications, fondu au noir.
- Menu pause.
- Contrôles (touches physiques) : ZQSD/WASD, Maj pour courir, E, Échap, Espace pour la pause du temps, 1/2/3 pour la vitesse ; au volant, H pour klaxonner et V pour changer de vue.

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
- Les trois écrans de gestion sont des applications du bureau du PC (voir plus bas) :
  - ClientHub (contrats) : cartes avec prévision de SLA, boutons Accepter et Résilier (résilier demande deux clics) ;
  - GPU Manager (machine) : choix du modèle et de la quantification, aperçu VRAM, débit et scores, puis déploiement ;
  - Banque (finances) : chiffres clés, bilan de la veille, transactions.
- Équilibrage mesuré avec `tools/contract_balance.gd` : avec Qwan 2.5 7B en Q4 sur la RX 6600, environ 1 500 € deviennent 11 000 à 14 000 € en 30 à 40 jours. La réputation monte à 40–70 puis oscille quand la machine sature. C'est volontaire : la saturation pousse à louer des serveurs (M3).

### Bureau du PC « Overfit OS » (fait)

- S'asseoir au PC ouvre un bureau plein écran (`src/ui/computer/computer_overlay.gd`) :
  - fond d'écran, icônes à gauche (double-clic, ou un toucher sur téléphone), pastille sur ClientHub quand des offres attendent ;
  - barre des tâches : menu Démarrer (avec « Se lever du bureau »), une entrée par application ouverte, zone de notification avec vitesse du temps, trésorerie, réputation et horloge ;
  - fenêtres déplaçables par la barre de titre, réduire, fermer, premier plan au clic, une seule fenêtre par application ;
  - notifications en bas à droite (bilan du jour, offres en attente).
- Code : `src/ui/computer/desktop/` (bureau, fenêtres, barre des tâches, menu Démarrer) et `src/ui/computer/apps/` (`OsApps` liste les applications ; chaque page hérite de `OsAppPage`). Ajouter une application = une page + une ligne dans `OsApps`.
- Les tests ouvrent une application avec `ComputerOverlay.open_app(OsApps.X)`.

### Paramètres graphiques (fait)

- Menu pause → « Graphismes » : préréglage Bas, Moyen, Élevé ou Personnalisé, résolution 3D, anticrénelage, ombres, halo, limite d'images par seconde, synchro verticale.
- Enregistrés dans `user://settings.cfg`. Par défaut : Élevé sur ordinateur, Moyen et 30 images/s sur téléphone.
- Code : `src/game/settings/` (`GraphicsSettings`, `GraphicsSettingsStore`, `GraphicsApplier`, `GraphicsController`) et `src/ui/menus/graphics_settings_panel.gd`.

### Téléphone : commandes tactiles et build Android

- Commandes tactiles (`src/ui/touch/`), actives seulement sur téléphone ou tablette : joystick à gauche (pousser au bord pour courir), glisser à droite pour regarder, boutons E, pause du temps, vitesse et Menu. Elles se cachent quand on est assis au PC ou en pause. Pour les essayer sur ordinateur : activer `input_devices/pointing/emulate_touch_from_mouse`.
- Écran : paysage, `stretch/aspect = expand` pour remplir les écrans 20:9.
- La CI exporte un APK Android (arm64) avec chaque release (`.github/scripts/export_android.sh`). Si l'export Android échoue, Windows et Web sortent quand même.
- Signature : sans les secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD` et `ANDROID_KEY_ALIAS`, chaque APK est signé avec une clé jetable, donc il faut désinstaller l'ancienne version avant d'installer la nouvelle (la sauvegarde est perdue). Pour une clé stable :

  ```bash
  keytool -genkeypair -v -keystore overfit.keystore -alias overfit -keyalg RSA -keysize 2048 -validity 10000
  base64 -w0 overfit.keystore   # à coller dans le secret ANDROID_KEYSTORE_BASE64
  ```

  Garder `overfit.keystore` en lieu sûr : sans lui, plus aucune mise à jour possible sur les téléphones.

### M3 : serveurs loués, prêts, faillite (fait)

- Application CloudShop : deux hébergeurs dans `data/providers.json`.
  - Nimbus : fiable, cher, rembourse les pannes.
  - Alibubba Cloud ULTRA PRO MAX : pas cher, pannes absurdes (serveur dans un placard, SLA « 99,9 % » mensonger, support à côté de la plaque, frais surprises). Une offre peut livrer un autre GPU que celui annoncé. C'est la vitrine humoristique du jeu : l'humour porte sur l'hébergeur, pas sur un peuple.
- Choix de la machine quand on accepte un contrat (`MachinePicker`), déplacement d'un contrat, rendre un serveur.
- Prêts (`data/loans.json`) dans la Banque. Faillite après `bankruptcy_grace_days` jours dans le rouge : écran de fin (`GameOverOverlay`) avec bouton Recommencer.
- Code : `src/sim/providers/`, `src/sim/economy/` (prêts, faillite).

### M4 : concurrents et classements (fait)

- Trois labos rivaux (`data/competitors.json`) sortent des modèles à intervalles réguliers, avec une annonce dans les actualités.
- Application Classements : un classement par bench, le joueur y figure avec son meilleur modèle déployé. Saisons de `season_days` jours avec réputation offerte au podium.
- Code : `src/sim/competitors/`, `src/sim/market/`.

### M5 : événements et paliers (fait)

- Huit événements aléatoires (`data/events.json`) : coupure de courant, fuite de poids, pénurie de GPU, faillite d'Alibubba, post viral, contrôle fiscal… Chacun a une RNG séparée pour ne pas changer les contrats.
- Paliers d'entreprise (`data/tiers.json`, Garage → Hyperscaler) selon le chiffre d'affaires : ils débloquent les gros serveurs et augmentent le nombre d'offres.
- Code : `src/sim/events/`, `src/sim/progression/`.

### Messagerie Mail (fait)

- Première application du bureau. Les offres arrivent par mail, écrites dans le style de chaque client (`data/mail.json`), avec bouton Accepter. Le support d'Alibubba écrit aussi pendant les pannes. Pastille de non-lus.
- Code : `src/sim/mail/`, `src/ui/computer/apps/mail_page.gd`.

### M6 : sauvegarde (fait)

- Application Sauvegardes : trois emplacements (`user://saves/slot_N.json`), enregistrer, charger, supprimer. Sauvegarde automatique chaque matin dans l'emplacement actif.
- Un codec par sous-système dans `src/sim/save/`, champ `version` et `SaveMigrator` pour les futures versions. Les floats passent par `ExactFloats` (64 bits exacts) car le lecteur JSON de Godot arrondit parfois : une partie rechargée continue exactement comme l'originale (testé).
- Ajouter un champ à sauvegarder = le mettre dans le codec concerné et, si l'ancien format doit rester lisible, une étape dans `SaveMigrator`.

### Écran titre, campagne et victoire (fait)

- Écran titre : Continuer, Nouvelle partie, Sandbox, Charger (un bouton par emplacement), Quitter.
- Campagne de 15 objectifs (`data/goals.json`), du garage au numéro 1 mondial, chacun avec récompense et mail. Application Objectifs. Victoire = gagner une saison au classement, puis mode libre.
- Code : `src/sim/goals/`, `src/ui/menus/title_screen.gd`, `victory_overlay.gd`.

### Contenu : labos parodiques, événements, clients (fait)

- 12 labos concurrents parodiques (Anthropomorphe, Gogol DeepThink, Méga, Mistrale IA, Groquette Labs, DeepSick Labs, Perplexe, Microsouple, Pomme…), chacun avec ses polémiques qui font l'actualité. La Gazette de l'IA arrive par mail chaque semaine.
- 24 événements au total, dont des effets de multiplicateur de paie, d'électricité et de coup de pouce à un rival (canicule, guerre des prix, chat du voisin, mamie investisseuse…).
- 9 types de clients (nouveaux : influenceur crypto, mairie de village, studio indé, cabinet d'avocats), 23 modèles, 23 GPU.
- Règle d'humour : noms parodiques uniquement, jamais de vraie marque ni de logo ; l'humour vise l'hébergeur absurde, pas un peuple.

### Labo d'entraînement (fait)

- Application Labo : fine-tuning ou entraînement de zéro, recettes de données, spécialités, grappes louées à la journée, incidents. Le modèle sorti arrive par mail, dans les actualités et au classement, et se déploie comme les autres. Données contaminées : ça peut payer ou finir en scandale.
- La grappe doit avoir assez de mémoire ; le labo se met en pause si la trésorerie ne couvre pas la journée.
- Code : `data/training.json`, `src/sim/lab/`, `LabCodec`. Formules : `docs/FORMULES.md`.

### Équilibrage (M9, fait côté simulation)

- Concurrents qui progressent en logit (les derniers points sont les plus durs), paliers à 5 000 / 25 000 / 120 000 / 600 000 €, réputation des SLA plafonnée par jour, cache KV partagé entre les contrats d'une même machine (avertissement avant de signer un contrat qui ferait lâcher les autres).
- Test `tests/sim/balance/test_balance.gd` : un joueur automatique prudent joue 360 jours sur trois seeds. Il ne fait pas faillite, atteint au moins le palier 2, entraîne un modèle et remplit au moins 8 objectifs. Résultat actuel : Hyperscaler vers le jour 120 ; une seed gagne au jour 180, les deux autres ne gagnent pas en un an.
- Détails chiffrés : `docs/FORMULES.md`, section « Équilibrage vérifié ».

### Mode Sandbox (fait)

- Bouton Sandbox sur l'écran titre : un milliard d'euros remis chaque soir, tous les paliers débloqués, ni faillite ni objectifs. Le HUD affiche « ∞ Sandbox ». Le mode est enregistré dans la sauvegarde.
- Code : `Company.enable_sandbox`, `GameSession.start_sandbox`.

### Interface, logo et polices (fait)

- Logo : emblème « courbe qui overfitte » sur un carré violet vers cyan, et mot-symbole « OVERFIT INC. » (`assets/branding/`). Utilisés pour l'écran titre, l'écran de démarrage, l'icône du projet et les icônes Android adaptatives (`export_presets.cfg`).
- Police Inter (OFL, `assets/fonts/`) pour toute l'interface.
- `src/ui/ui_kit.gd` (`UiKit`) : palette, panneaux en verre fumé, boutons, pastilles, touches dessinées, animations d'apparition. Tout nouvel écran devrait s'en servir.
- HUD en cartes (`src/ui/hud/`) : carte entreprise (palier, réputation, mails, objectif), carte état (heure, avancée du jour, vitesse, trésorerie animée), pile de messages, aide des touches.
- Écran titre au fond animé, menus pause, victoire et faillite restylés, Overfit OS aux couleurs du logo.

### Matériel et datacenter : appli Matos (fait)

- Acheter ses propres GPU, puis déménager : garage, local, entrepôt, datacenter maison. Données dans `data/infrastructure.json`, code dans `src/sim/infra/`, page `infra_page.gd`.
- Tous ses serveurs d'un coup (v0.92) : GPU Manager propose « Déployer sur les N serveurs de <lieu> » (`SiteDeploy`, `Company.deploy_site`) ; un serveur où le modèle ne tient pas garde le sien. Le labo propose la grappe « Vos serveurs » (`OwnCluster`, bloc `own_servers` de `data/training.json`) : chaque jour, tous les serveurs achetés sans contrat ni produit, 0,02 PF-jour par TFLOPS, sans loyer (l'électricité est déjà payée), en pause si aucun n'est libre.

### Équipe : appli LinkedOut (fait)

- Candidats renouvelés chaque semaine, 6 métiers (stagiaire, community manager, MLOps, chercheur, commercial, juriste) et des manies absurdes qui changent leur efficacité. Effets : plus d'offres, meilleure paie, moins de pannes, labo plus rapide, hype, réputation. Salaires payés chaque soir, indemnités au licenciement.
- Données `data/staff.json`, code `src/sim/staff/`, page `staff_page.gd`.

### Saga Alibubba : Jean-Michel (fait)

- 11 mails à choix de « Jean-Michel, Responsable Bonheur Client » (mug, offre Ultra+, bateau, procès des pigeons, IPO d'Alibubba, pressing…). Les réponses coûtent ou rapportent de l'argent, changent les pannes d'Alibubba, et Jean-Michel finit par démissionner pour rejoindre l'équipe.
- Données `data/saga.json`, code `src/sim/saga/`, réponses dans l'appli Mail (`MailMessage.choices`).

### Levées de fonds et Bourse : appli Pitchr (fait)

- Hype (contrats, modèles publiés, podiums), 5 tours : love money, seed, série A, série B, IPO sur le « NASDOQ des Placards ». 7 investisseurs parodiques et 3 styles de pitch (sérieux, buzzwords, démo live). Après l'IPO, l'action OVFT bouge chaque jour.
- L'argent levé ne compte pas pour les paliers (`CompanyTier.check` reçoit la trésorerie moins le total levé). Valorisation plafonnée par `max_premium`.
- Données `data/funding.json`, code `src/sim/funding/`, page `funding_page.gd`. 19 objectifs de campagne, dont « Entrer en Bourse ».

### Applis du PC refaites et téléphone (fait)

- Chaque appli s'ouvre sur une bannière avec ses chiffres clés (`OsStyle.app_hero`, tuiles qui passent à la ligne sur petit écran).
- Téléphone : fenêtres en plein écran (`WindowManager.always_maximize`), aussi sur ordinateur quand une fenêtre ne rentre pas ; icônes du bureau sur plusieurs colonnes ; réglage « Taille de l'interface » (×1 à ×1,75, ×1,5 par défaut sur téléphone).

### Boutiques bancales de la rue (fait)

- Sept boutiques (`data/street_shops.json`) : GPU d'occasion chez Kévin, point relais Alibubba, kebab du Prompt, Faux Avis & Fils, tabac-presse-crypto, pressing, agence Buzz & Buzzwords. 16 articles moins chers que les applis du PC, avec une chance de rater (`fail_chance`, `fail_value`).
- Effets : `cash`, `reputation`, `hype`, `lab_speed` (bonus du labo pendant `days` jours), `outage` (facteur de pannes pendant `days` jours). Un achat par article et par jour.
- Code : `src/sim/street/` (`StreetMarket` dans `Company.street`, sauvegardé), `GameSession.buy_street_item`, comptoir `src/ui/street/street_shop_panel.gd`.
- Trois lieux en plus dans `data/infrastructure.json` : coworking, péniche, tour Overfit (8 lieux au total).

### Monde 3D : la rue, les bureaux et la voiture (fait)

- La porte d'entrée du garage (`enter_street`) mène à la rue. Le garage reste la scène de `garage.tscn` ; la rue et les intérieurs sont construits en code à partir des données :
  - `data/props.json` : 89 modèles en formes simples (boîte, cylindre, cône, sphère), avec couleur, pièce « peinte » (teinte par pose), lumière, solide ou non, distance d'affichage ;
  - `data/offices.json` : l'intérieur de chaque lieu (taille, couleurs, coin PC, porte, décors avec `repeat`, textes, objets à viser) ;
  - `data/street.json` : la route, les 18 bâtiments (`garage`, `site`, `shop`, `decor`), la voiture, les décors, les textes et les objets à viser.
- Code : `src/world3d/kit/` (lecture et construction des décors), `offices/`, `street/`, `vehicle/` (voiture arcade, `CarPhysics` pur), `world/` (`WorldData`, `OutdoorLook` : ciel, soleil, brouillard), et `src/game/world/` (`WorldZones` : zones et visibilité ; `WorldController` : portes, boutiques, objets qui parlent, voiture, refus du PC d'un lieu non acheté).
- `main.gd` passe chaque interaction au `WorldController` d'abord. Le joueur a un état `DRIVING` (corps caché, sans collision, caméra de la voiture).
- Ajouter un décor : une entrée dans `props.json` puis une pose dans `offices.json` ou `street.json`. Ajouter un objet drôle : une entrée `talks` (zone à viser et répliques). Les générateurs Python utilisés pour écrire ces JSON ne sont pas dans le dépôt : éditer les JSON directement.
- Perfs téléphone :
  - une seule zone visible à la fois, posées loin les unes des autres (rue en z = 600, bureaux en z = -600) ;
  - rue et bureaux construits à la première visite seulement ;
  - les poses répétées 3 fois ou plus passent en `MultiMeshInstance3D` (`PropBuilder.build_row`), comme les lampes des plafonds ;
  - `visibility_range_end` par décor (`cull`), pas d'ombre pour les petites pièces et les lumières ;
  - lampes de bureau sans ombre ; seul le soleil de la rue en projette (45 m), et le réglage Ombres s'applique aussi aux zones construites plus tard ;
  - ciel recalculé au plus une fois par quart d'heure de jeu (`Sky.RADIANCE_SIZE_128`).

### Rue réaliste : façades en kit, matières PBR, boutiques où l'on entre (fait)

- Matières : `SurfaceLibrary` (`src/world3d/kit/surface_library.gd`) donne des matériaux PBR triplanaires (scans Poly Haven 1K dans `assets/textures/surfaces/`, copiés par `tools/surface_textures.py`) : chaussée, trottoirs, pelouse, briques, enduits, béton, carrelage. `SceneKit.surface_block` pose un bloc avec l'une d'elles. Chaque bâtiment a un `facade` dans `street.json`.
- Ciel : ciel physique le jour (`OutdoorLook`), ambiance tirée du ciel, perspective atmosphérique, ombres du soleil à 80 m.
- Bâtiments : `FacadeLayout` (plan pur) + `WallBuilder` (murs percés, ou seulement leurs collisions). Les bâtiments marqués `"kit": true` sont habillés par `FacadeKitPlan` avec les modules `fk_*` (kit Poly Haven « Modular Urban Apartments Facade » recentré par `art/blender/facade_kit.py`) : fenêtres à encadrements, porte d'immeuble, bandeaux, corniche, piliers d'angle ; le crépi (matériau « Plaster ») est remplacé en jeu par la matière `facade` du bâtiment. Les autres (garage, tour, entrepôt, bunker, péniche, laverie, data center) gardent les murs simples.
- Boutiques : devanture propre à chacune (clé `front` de `street.json`, lue par `ShopFrontStyle` : `style` wood/metal/tile, `paint`, `sign` = enseigne en relief, `items` = drapeau, stores, étal), modules `front_*` de `assets/models/shopfronts/`. On entre à pied ; on parle au vendeur au comptoir (zone `Interior/Vendor`, action `open_shop`). Mobilier dans `interior` (x depuis l'axe, z depuis le mur du fond), modèles dans `assets/models/shops/` (`art/blender/studio/make_shop_*.py`) et scans dans `assets/models/street/shop/`. Laisser libre l'allée devant la porte : `test_shop_interiors.gd` le vérifie.
- Petits commerces fermés entre les bâtiments : `infill_shops` de `street.json` (nom, style, peinture, vitrine `niche_*`), posés par `InfillShopfronts`.
- Outil de capture local (non versionné) : `tools/_street_shot.tscn` enregistre des vues de la rue en PNG ; rediriger sa sortie vers un fichier (avec un pipe, Godot quitte sans rien enregistrer).

### Gens, boutiques garnies et squat (fait)

- Personnages : corps Quaternius (CC0) habillés et animés par `art/blender/people_kit.py` (`assets/models/people/person_*.glb`). Allures dans `data/people.json` (`looks`), personnes placées dans `street.json` (`people` de chaque bâtiment : `look`, `pos`, `rot`, `anim`, `prompt`, `lines`). `PersonBuilder` teinte peau, cheveux et vêtements, joue l'animation (en pause hors écran) et ajoute une zone pour parler si la personne a des répliques. Chaque boutique a un vendeur derrière le comptoir et des clients.
- Chutes de toit : `RoofFallDirector` (nœud `RoofFalls` de la rue) fait tomber de temps en temps quelqu'un d'un toit devant le joueur (`RoofFallPlan` choisit le toit, `RoofFaller` joue cri, saut, chute, relevé et réplique). Réglages dans `people.json` (`roof_falls`).
- Boutiques : la clé `inside` donne sol, murs, soubassement, comptoir (`counter`) et couleur de lumière (`light`), lus par `InteriorStyle`. Sans `counter`, le comptoir en bois et la vieille caisse (`ShopInterior.COUNTER_AT`). `InteriorShell` partage murs, plafond, plinthes, mobilier, personnages et lumières.
- Squat « Stealth Labs » (sorte `squat`, côté sud près de la gare) : porte arrachée, fenêtres condamnées (`boarded_window`), graffitis (clé `tags` d'un bâtiment, textes dans son repère), intérieur décrépi meublé par `art/blender/squat_props.py`, ampoule nue et lueur du poêle (`SquatInterior`), trois squatteurs qui parlent.

### Ambiance et chaos de rue (fait)

- Passants : `StreetWalkers` (nœud `Walkers`) fait marcher les passants de `people.json` (`walkers` : nombre, allure, répliques, place des décors du trottoir) sur deux couloirs par trottoir (`SidewalkLanes`, calcul pur). Ils contournent les décors, font demi-tour au bout de la rue, s'arrêtent parfois, et parlent quand on leur barre la route. Deux livreurs (`walkers.courier`, `CourierDef`) sprintent sans s'arrêter et crient en doublant le joueur.
- Sons : tous synthétisés par `tools/make_sounds.py` dans `assets/audio/` (aucune licence). `SoundLibrary` les charge (les `*_loop` bouclent, réglé dans leur `.import`), `LoopingSound` ne joue que lorsque sa zone est affichée. Rumeur de la ville dans la rue, son des décors (`props.json` clé `sound` : feux, poêle, radio du DJ), cri et choc des chutes, moteur qui monte avec la vitesse, klaxon (touche H), alarme de voiture, envol de pigeons.
- Squat utile : le laptop du fondateur ouvre les « deals » de Stealth Labs (`street_shops.json`, boutique `stealth_squat`, `ref` du bâtiment squat). Un échec peut frapper ailleurs que le gain (`fail_effect` d'un article : la descente de police coûte de la réputation).
- Locaux où l'on entre à pied : porte ouverte et hall d'accueil (`SiteLobby`) avec une cloison au fond ; franchir la porte « BUREAUX » (`WalkThrough`, déclenché par le seul joueur) ou E sur elle fait entrer dans les bureaux (`offices.json`, zone à part). Réceptionnistes via `people` des bâtiments `site`.
- Chaos : une chute sur trois environ vise la voiture garée (`roof_falls.car_chance`) : bosse, carrosserie tassée, alarme et réplique (`OverfitCar.take_hit`). Les pigeons (`PigeonFlock`, pris parmi les décors `pigeon`) s'envolent quand on approche et reviennent ; juste après un achat au kebab, l'un d'eux emporte l'en-cas.
- Performance : `tools/street_fps.tscn` mesure la rue depuis six vues (`-- low|medium|high|ultra`, et `--rendering-method gl_compatibility` pour le cas téléphone). Les intérieurs ne sont pas dessinés au-delà de 32 m (`InteriorShell.limit_draw_distance`) ; un décor peut avoir une version de loin (`props.json` `far`, `far_at`), utilisée par les fenêtres. Mesures RX 6600 en 1080p : 150 à 210 images/s en Élevé (Forward+), 250 à 560 en Moyen rendu compatible ; la rue vue en enfilade reste la vue la plus lourde (environ 1 300 à 1 800 appels de dessin, 1,2 à 1,3 million de primitives).

### API au token et abonnements : appli Overfit Cloud (fait)

- Phase 2 du plan : `src/sim/products/` (`Products`, `ApiService`, `ChatService`, `ProductMarket`, `ServiceLevel`), réglages dans `data/products.json`, formules dans `docs/FORMULES.md` (« API et abonnements »).
- Overfit API (dès le Garage) : prix par million de tokens et quota de requêtes simultanées choisis dans une grille. Les développeurs viennent selon réputation, hype, palier et prix comparé au prix juste du modèle servi ; le quota refuse l'excédent (des devs partent), une panne ou une lenteur ne facture rien.
- Overfit Chat (palier Startup) : gratuits et abonnés Pro, prix de l'abonnement, quota gratuit (généreux : plus d'inscrits et plus de charge ; radin : plus de conversions). Les abonnés paient un trentième du mois chaque jour, même un jour de panne, mais beaucoup partent.
- Les produits partagent le débit et le cache KV de leur machine avec les contrats (`Company._predict`, `concurrent_on`) : une API débordée fait rater les SLA. Impossible de rendre ou revendre une machine qui sert un produit.
- Le revenu des produits compte dans `daily_revenue_cents`, donc dans la valorisation des levées. Coups du sort (`events` : startup qui revend votre API, influenceur, hallucination virale…).
- Appli Overfit Cloud sur le bureau (`ProductsPage`, `ProductLauncher`, `StepPicker`) : machine, mise en ligne, prix et quotas en boutons − et +, bilan de la veille et courbes.

### Version web sur Vercel (en ligne : https://overfit-inc.vercel.app)

- **Page d'accueil depuis le 31/12/2026** : `site/` (bande-annonce, présentation, téléchargements) est servie à la racine, le jeu est passé dans `/jouer/`. Les sauvegardes suivent. Détails : `docs/DEPLOIEMENT_WEB.md`.
- Chaque release pousse le build Web sur la branche orpheline `web`, que le projet Vercel `overfit-inc` (équipe « Loévan's projects ») déploie. Détails et raisons : `docs/DEPLOIEMENT_WEB.md`.
- Les textures extraites des modèles sont passées de « Lossless » à « Lossy » (WebP 0.8) : build web 268 → 117 Mo (`.pck` 236 → 85 Mo), APK 263 → 112 Mo, zip Windows 257 → 108 Mo.
- La branche de production du projet Vercel est `web` : chaque release met le jeu à jour sur `https://overfit-inc.vercel.app`, public.
- Plantage au lancement corrigé (v0.91.5) : la constante `Array[PackedStringArray]` de l'aide des touches du HUD corrompait la mémoire dans le build web (« index out of bounds »). Piège noté dans `docs/DEPLOIEMENT_WEB.md`.
- Démarrage plus rapide (v0.92.3) : la scène principale est `src/game/boot.tscn` (`boot.gd`). Elle affiche l'écran titre tout de suite, puis charge `main.tscn` (en arrière-plan sur PC et Android, en `load()` direct sur le web sans threads, où le chargement en thread n'aboutit pas) ; le choix du titre et les données déjà lues passent par `BootHandoff`. Si l'on clique avant la fin, `LoadingCard` affiche la progression. Le téléchargement du `.pck` (environ 80 Mo la première fois) reste avant tout le reste.
- Textures 3D en 512 px pour le web et Android depuis la v0.97.1 : `.pck` de 44 Mo, 40 Mo transférés.
- Vérifié dans Firefox (rendu logiciel) jusqu'au bureau du PC dans le garage. FPS pas encore mesurés sur une vraie carte graphique.

### Journée du 17/12/2026 (v0.92.4 → v0.145.0)

- v0.93.0 : volume des sons réglable (`AudioVolume`, panneau « Graphismes et son » du menu pause, sauvé avec les réglages).
- v0.94.0 : la sauvegarde garde la zone et la position du joueur, la voiture et ses bosses (`WorldState`, clé optionnelle : les vieilles sauvegardes se chargent).
- v0.95.0 : saison 2 de la saga Jean-Michel et Alibubba, dix chapitres de mails à choix (drapeau `hired_jm`).
- v0.96.0 : événements d'équipe (`src/sim/staff/team_event*.gd`, 13 événements dans `data/staff.json`, 8 % de chance par jour) avec de vrais effets (argent, réputation, départs).
- v0.97.0 : mégaprojets de fin de partie, appli Folies (`src/sim/megaprojects/`, `data/megaprojects.json`) : neuf achats de 150 k€ à 5 M€ (hotline WeChat, statue du fondateur, bunker, réacteur au jardin, data center sur la Lune, rachat de Pioupiou…) qui multiplient paie, offres, électricité, pannes ou vitesse du labo. Répond au point « grosses dépenses de fin de partie » de l'équilibrage.
- v0.97.1 : textures 3D limitées à 512 px pour le web et Android (`.github/scripts/limit_textures.sh`, appelé par `export_builds.sh` après l'export Windows) : `index.pck` 85 → 44 Mo, 40 Mo transférés en brotli au lieu de 71.
- v0.98.0 : dix-huit trophées drôles (`src/sim/achievements/`, `data/achievements.json`, deux secrets), affichés dans l'appli Objectifs, annoncés par un toast. `CompanyStats` compte les pannes et les licenciements ; `GoalCondition` gagne six types (pannes, licenciements, achats de rue, mégaprojets, sites, hype).
- v0.99.0 : réseau social parodique Pioupiou (`src/sim/feed/`, `data/pioupiou.json`, appli Pioupiou) : chaque soir 2 à 4 posts de comptes parodiques, plus des réactions à vos pannes, SLA, paliers, objectifs et Folies ; j'aime selon la hype, triplés si vous avez racheté Pioupiou.
- v0.99.1 : sur le bureau du PC, un clic sur une icône déjà sélectionnée l'ouvre (le double-clic échouait dans le navigateur à faible nombre d'images par seconde).
- v0.100.0 : Pioupiou n'est plus vide au jour 1 : `Feed.welcome` publie deux posts d'ambiance et deux réactions « launch » à l'ouverture du garage.
- v0.102.0 : le joueur publie lui-même un post par jour (carte « Publier aujourd'hui », `FeedPlayerPost`, compte `you` et liste `player_posts` dans `data/pioupiou.json`) : mème, annonce fracassante, pique à ClosedMind, recrutement, excuses (seulement le lendemain d'une panne). Chaque post donne de la hype ou de la réputation, avec une chance de bad buzz (réponse d'un compte qui en coûte). Deux trophées de plus (20 au total) : « Influenceur·se de garage » (10 posts) et « Bad buzz en série » (3 bad buzz), via les conditions `feed_posts` et `feed_backfires`.
- v0.103.1 : saison 3 de la saga Jean-Michel, six chapitres (27 au total) qui bifurquent selon le rachat d'Alibubba : conseil d'administration du nouveau propriétaire, ou PigeonCloud sans rachat ; puis mème du mug, sommet du bonheur et finale. (La v0.103.0 n'existe pas : un vieux test de la saison 2 a échoué en CI et a été corrigé.)
- v0.104.0 : après une publication, un message annonce le bad buzz et qui a répondu.
- v0.105.0 : Pioupiou réagit au classement de fin de saison (déclencheurs `podium` pour les places 1 à 3, `season_flop` au-delà).
- v0.106.0 : Pioupiou annonce les sorties de modèles des concurrents (réactions `rival_release`) ; v0.106.1 : compte « Client·e mécontent·e ».
- v0.107.0 : quatre trophées de plus (24) : premier au classement de saison, premier sur un bench, 10 modèles entraînés, 4 levées.
- v0.108.0 : les montants des événements d'argent grandissent avec le palier (`cash_scale_by_tier` dans `data/events.json`, balise `{amount}` dans les phrases) ; v0.109.0 : pareil pour les événements d'équipe. v0.108.1 : phrases d'équipe en écriture neutre.
- v0.110.0 : 21 nouveaux drames de concurrents. v0.111.0 : trois clients de plus (12) : ferme connectée, DAO crypto, ministère de la Simplification, avec leurs mails.
- v0.112.0 : moral de l'équipe (`src/sim/staff/team_morale.gd`, `morale_settings.gd`, bloc `morale` de `data/staff.json`) : de 0 à 100, il multiplie les effets des métiers (×0,8 à ×1,15, ×1 à la cible 60), revient doucement vers la cible, baisse avec les pannes du jour et les licenciements ; sous 25, une chance de démission chaque soir. Fête d'équipe payante (40 € par personne, × le palier) une fois par semaine. Carte et jauge dans LinkedOut (`morale_card.gd`). Les événements d'équipe gagnent un champ `morale`.
- v0.113.0 : deux trophées (26) : « Chief Happiness Officer » (5 fêtes, condition `parties`) et « Ambiance de start-up » (moral à 90, condition `morale`).
- v0.114.2 : cinq événements de moral (effet `morale`, seulement avec une équipe) : canicule au garage, chat de bureau, article sur les start-ups toxiques, pizzas livrées par erreur, team building offert par l'hébergeur. (v0.114.0 et v0.114.1 n'existent pas : identifiant en double, corrigé.)
- v0.115.0 : Pioupiou réagit aux fêtes d'équipe et aux démissions (`party`, `team_quit`).
- v0.116.1 : une alerte dans le bilan du jour quand le moral passe sous le seuil (une par passage, `TeamMorale.take_low_warning`).
- v0.117.0 : dix posts Pioupiou de plus, surtout du support Alibubba.
- v0.118.0 : deux achats de rue à effet `morale` : plateau kebab pour l'équipe (Kebab du Prompt) et séminaire de motivation (agence Buzz & Buzzwords), refusés sans équipe, avec un ratage qui fait baisser le moral.
- v0.118.2 : le test d'équilibrage imprime les recettes et dépenses des 30 derniers jours par catégorie (tous les 90 jours).
- v0.118.3 : paliers corrigés. Ils comptent `Company.tier_progress_cents()` : trésorerie moins l'argent levé et les prêts encore dus, plus ce qui a été investi (`CompanyStats.invested_cents` : labo, lieux, matériel, moins les reventes). Avant, entraîner des modèles avec l'argent des levées faisait reculer, et un prêt faisait avancer. La Banque affiche la vraie progression (« dès 5 000 € gagnés, vous en êtes à… »).
- v0.118.4 : palier Hyperscaler à 1,2 M€ gagnés (au lieu de 600 k€). Bot d'équilibrage : Bourse vers le jour 110 et victoire au jour 180 sur les trois graines (avant : jour 184, jamais, jour 283).
- v0.119.0 : saison 4 de la saga Alibubba, 11 mails (38 chapitres) : BubbaThink, l'AGI (« Alibubba Gère l'Imprimante »), le datacenter dans un volcan, l'action BUBA cotée à Rungis et son assemblée au karaoké, le Syndicat des Pigeons du Cloud (grève ou accord selon le rachat), le TEDx ou le livre de Jean-Michel, la fusion finale en ClosedBubba. Nouveaux drapeaux : `bubbathink_beta`, `bubba_shareholder`.
- v0.120.0 : bilan de fin de partie sur les écrans de victoire et de faillite (`src/sim/career/`, `data/careers.json`, `src/ui/menus/career_card.gd`) : un titre drôle selon la façon de jouer (11 titres, le premier qui correspond l'emporte, « Âme du garage » par défaut) et 8 tuiles de chiffres.
- v0.121.0 : deux trophées de la saga (28 au total), condition `saga_mails` (`Saga.received`, sauvegardé).
- v0.122.0 : Jean-Michel a un compte Pioupiou et annonce chaque mail de la saga (réaction `saga`).
- v0.123.0 : offres de rachat (`src/sim/acquisitions/`, `data/acquisitions.json`) : dès le palier Licorne, hors Sandbox et hors Bourse, ClosedMind, Gogol, Nvidio ou Alibubba (paiement en tasses) peuvent écrire pour racheter Overfit Inc. (3 % de chance par jour, 45 jours entre deux offres, 10 jours pour répondre). Prix : le plus haut entre un plancher par palier et 4 ans de revenu du jour, × le coefficient de l'acheteur ; le fondateur touche sa part après dilution. Accepter termine la partie sur l'écran « Vendu ! » (`VictoryOverlay.show_exit`, signal `GameSession.sold`) ; refuser donne de la hype et un peu de réputation. Titre « Exit doré », trophées secrets « Pas à vendre » et « Exit ! », conditions `sold` et `buyouts_refused`.
- v0.124.0 : rumeurs de rachat sur Pioupiou (réaction `buyout`).
- v0.125.0 : saison 5 de la saga, l'ère ClosedBubba, 10 mails (48 chapitres) : conditions d'utilisation de 412 pages et article 47 sur les mugs, logo penché, data center « lunaire » à Villeurbanne, le pigeon PDG, podcast ou promotion de Jean-Michel, enquête européenne, défusion. Drapeaux `accepted_tos`, `moon_investor`.
- v0.126.0 : défi de la semaine (`src/sim/challenges/`, `data/challenges.json`, carte `ChallengeCard` dans Objectifs) : à partir du jour 3, un petit objectif de 7 jours tiré au hasard (mode `gain` : faire monter un compteur, ou `cap` : le garder bas), prime × le palier (`cash_scale_by_tier` des événements) et hype. Trophée « Hebdo-maniaque » (5 défis), condition `challenges`. v0.127.1 : le bilan du jour annonce chaque nouveau défi. v0.128.0 : 14 défis (dont 3 réservés aux paliers hauts) et réactions Pioupiou `challenge`.
- v0.128.1 : le bilan du jour rappelle une offre de rachat deux jours avant qu'elle n'expire.
- v0.127.0 : titres « Incorruptible », « Bête de défis », « Client n°1 pour toujours » (14 titres) et trophée « Cinq saisons de mugs » (33 mails de la saga, atteignable sur tous les chemins).
- v0.129.0 : le défi de la semaine s'affiche dans le HUD, sous l'objectif (`hud_company_card.gd`, ligne « DÉFI · titre · progression »), masqué en Sandbox.
- v0.130.0 : Pioupiou commente le refus d'une offre de rachat (réaction `buyout_refused`, `Acquisitions.last_refuse_day`).
- v0.131.0 : saison 6 de la saga, 11 mails (59 chapitres) : Roucoule AI, le labo du pigeon (Roucoule-7B qui répond « rou », entraîné ensuite sur vos journaux), Jean-Michel 2.0 l'agent IA qui commande à votre place (et peut épouser votre propre agent), Jean-Michel remplacé par lui-même (deux variantes selon l'embauche), Mug Points, GPU brûlés, entrée en Bourse du pigeon et dividende en graines, fusion Roucoubba. Trophée « Six saisons de roucoulements » (40 mails, 33 trophées). Formules d'appel « Cher … » rendues épicènes dans les anciens mails.
- v0.132.0 : 13e concurrent, Roucoule AI (sorties au hasard entre 8 et 40 jours, bonds de 0 à 5 points), avec son compte Pioupiou. `MarketCodec` ajoute aux vieilles sauvegardes les concurrents arrivés avec une mise à jour.
- v0.133.0 → v0.133.2 : 9 événements (injection de prompt, déploiement « vibe-codé », agent qui fait des achats, sortie de Roucoule AI, démo accélérée de Gogol, poids publiés le week-end, bug du tarif d'électricité, conférence, visite du pigeon), 38 au total. Les lignes d'un événement `cash` doivent contenir `{amount}`. Roucoule AI calmé (sorties tous les 14 à 45 jours, bonds de 0 à 2,2 points).
- v0.134.0 : 4 Folies de fin de partie : essaim d'agents (2,5 M€), rachat de Roucoule AI (8 M€), usine de puces (12 M€), annonce de l'AGI (20 M€, la réputation en prend un coup). Le trophée « toutes les Folies » demande les 13.
- v0.134.1 → v0.134.2 : le bot d'équilibrage affiche le palmarès des saisons ; Groquette bridée (bonds max 4 points, événement de calcul à 3) : les seeds 11, 22 et 33 regagnent au jour 180.
- v0.134.3 : le HUD affiche « Étape n sur 19 » pour l'objectif en cours.
- v0.135.0 : posts Pioupiou du joueur : lancement d'agent, graphique de benchmark, poids ouverts (réputation).
- v0.135.1 : textes des clients, de la levée de fonds et de la saga sans genre imposé.
- v0.136.0 : 4 traits d'employé (code « aux vibes », prompts en alexandrins, obsession des benchmarks, ami·e des pigeons), noms de traits et descriptions de métiers rendus épicènes.
- v0.137.0 : saison 7 de la saga, 11 mails (70 chapitres) : Règlement IA-Rou (formulaire de 300 pages et audit, ou amende au roucoulement), modèle distillé par Roucoubba et procès devant une IA, robot humanoïde Jean-Robot, Slop Premium, GPU quantique, Jean-Michel qui demande une augmentation en mugs (ou ouvre un food truck), finale « Roucoubba-AGI ». Trophée « Sept saisons, une miette » (48 mails, 34 trophées).
- v0.138.0 : 6 défis de la semaine (20 au total) : course au calcul, semaine à six chiffres, rush commercial, marathon de livraison, tempête de hype, « presque stable » (une panne tolérée).
- v0.139.x : 4 clients (16 types) : Boulangerie 2.0, startup « wrapper » d'IA, essaim d'agents autonomes, Roucoule AI en sous-traitance, chacun avec son style de mail.
- v0.139.5 : l'objectif final `season_winner` compte `listed_season_rank` (meilleur rang de fin de saison une fois en Bourse, `CompanyStats.best_listed_season_rank`). Avant, une saison 1 gagnée tôt validait la victoire dès l'entrée en Bourse (jour 111 sur la seed 22). Les trois seeds gagnent au jour 180.
- v0.140.0 : 5 événements d'équipe liés aux nouveaux traits (retour arrière du code « aux vibes », prompt en alexandrins viral, scandale de benchmark, pigeon coursier, stand-up d'agents dès 3 personnes).
- v0.141.0 : comptes Pioupiou « Agent Autonome n°7 » et « Boulangerie 2.0 », 8 posts de plus (44 au total).
- v0.142.0 : 5 trophées de longue haleine (39 au total) : 20 défis, 50 posts, 200 contrats, 100 pannes, deux ans de jeu.
- v0.143.0 : 6 événements (44 au total) : contrat rédigé par l'IA, chasseur de bugs, vente de vieux logs, fuite du benchmark de Méga, keynote de Pomme, test par un influenceur.
- v0.144.0 : saison 8 de la saga, 11 mails (81 chapitres) : lancement précipité (correctif en alexandrins) ou patient (RouBench), centrale à pédales, syndicat des agents IA et sa fête, mémoires ou food truck viral de Jean-Michel, pub dans les réponses, lunettes Roucou-Vision, retraite du pigeon. Trophée « Huit saisons, un pot de départ » (56 mails, 40 trophées).
- v0.144.2 : `vercel.json` à la racine de `main` (`git.deploymentEnabled`) : les pushs sur `main` ne créent plus de déploiement Vercel. Le 17/12, le quota de 100 déploiements par jour a été atteint : le site en ligne est resté en v0.141.0 (vérifié à l'écran : nouvelle partie, garage, HUD). Le prochain push après la remise à zéro du quota publiera la dernière version.
- v0.145.0 : 6 posts Pioupiou sur la saison 8 (50 au total).
- Chargement web : les textures sont déjà en WebP 512 px et les .glb ne sont pas exportés (textures extraites) ; pas de gain simple restant hors du moteur lui-même (`index.wasm`).
- Joué en ligne dans Firefox (rendu logiciel) : écran titre, nouvelle partie, garage, marche jusqu'au PC et bureau Overfit OS avec toutes les icônes ; Pioupiou, Folies et Objectifs (trophées) ouverts et lisibles en v0.99.1 ; en v0.105.0, posts de bienvenue au jour 1, boutons « Publier aujourd'hui » (excuses grisées sans panne), publication d'un post et hype qui monte, vérifiés à l'écran ; en v0.113.0, embauche, carte de moral (70/100, +4 % de rendement) et fête d'équipe (85/100, bouton grisé ensuite) vérifiées à l'écran ; en v0.118.4, la Banque montre « dès 5 000 € gagnés (vous en êtes à 1 500 €) » ; en v0.125.0, démarrage, PC et Mail vérifiés. En rendu logiciel, le temps de jeu avance très lentement (2 h 30 de jeu en 5 minutes réelles à x3, au lieu d'un jour et demi) : impossible d'atteindre le jour 3 pour voir le défi de la semaine à l'écran.

### Journée du 22/12/2026 : rue, garage et conduite (v0.145 → v0.164)

- Ciel photo (jour, crépuscule, nuit) qui suit l'heure, immeubles du fond en rangées de ville française (`SkylinePlan`, `SkylineBuilder`, 8 rangées, fenêtres qui s'allument la nuit par `NightGlass`), immeubles mitoyens dans les trous de la rue, cheminées posées sur les toits.
- Devantures au rez-de-chaussée (`ShopfrontKit`) : piliers, enseigne, vitrine qui s'allume la nuit, porte vitrée, store rayé ou rideau métallique.
- Sols : place pavée, allées de gravier, pelouse verte (`sparse_grass` recoloré), muret et grille autour de la rue, halos des lampadaires la nuit (`StreetLighting`), plaques d'égout, armoires électriques, jardinières, voiture bâchée.
- Arbres feuillus : `island_tree_02` de Poly Haven allégé à 70 000 triangles par `tools/assets/decimate_polyhaven.py` (Blender en CI).
- Voitures arrondies (`art/blender/car_v2.py`, caisse lissée, passages de roues, vitrage, optiques).
- Panneaux sur plaque et poteaux (`SignDef.panel`, `SignBoard`) ; paroles des passants dans une bulle sombre, cachée derrière les murs et au-delà de 16 m (`SpeechBubble`).
- Garage encombré de startup : établi, servante, échelle, cartons, tableau noir « TODO », affiches, câbles, panneau « NE PAS DÉBRANCHER ».
- Conduite refaite (`CarPhysics`, modèle bicyclette) : pneus qui adhèrent selon leur dérive jusqu'à une limite (l'arrière plus que l'avant, donc pas de tête-à-queue), volant progressif et braquage limité à 0,95 g à haute vitesse, au pas la voiture tourne autour de son essieu arrière (rayon d'environ 4 m), freins à 10,5 m/s², frein moteur, glissade le long des murs au lieu de rebondir. La caisse penche dans les virages et au freinage, la caméra suit avec un temps de retard, l'angle de vue s'ouvre avec la vitesse, et au tactile accélérateur et volant sont deux axes séparés.
- Outils : `tools/street_shots.tscn` (captures jour et nuit, rue et garage, plus une conduite filmée avec mesures dans le journal), workflows `captures.yml` et `assets.yml` qui publient sur des branches `ci-out/*`.
- Poids v0.164.3 : web 59 Mo, Android 79 Mo, Windows 122 Mo (v0.145.1 : 47, 67 et 102 Mo).
- Reste visible : la camionnette du kebab est encore un bloc, le tableau noir est petit vu de loin.

### Journée du 23/12/2026 : grosse mise à jour vers la 1.0

- **Robots IA (appli RoboFab)** : on conçoit une gamme (6 corps de l'aspirateur au mécha, 9 métiers du ménage au salon pro, un cerveau = modèle + quantification qui doit tenir dans la puce), on fabrique par unités, ils travaillent chaque soir (réussite selon la qualité du modèle), font des bêtises, peuvent s'évader. Les robots se promènent dans la rue en 3D (`StreetRobots`, 10 au plus). Code : `src/sim/robots/`, `src/world3d/robots/`, `data/robots.json`.
- **Agents IA employés (appli AgentOps)** : 7 rôles, 3 niveaux d'autonomie jusqu'au YOLO, 4 outils (dont la carte bancaire). Ils prennent de la place sur une machine comme un contrat. `src/sim/agents/`, `data/agents.json`.
- **Assistant IA vendu au public (appli Persona)** : le joueur a précisé le 23/12 qu'il voulait surtout des agents IA à vendre au public, comme les assistants grand public du moment. On lance jusqu'à 4 assistants à son nom (5 caractères, 6 talents dont la voix en direct qui charge beaucoup la machine), prix mensuel, abonnés qui arrivent et partent, bêtises selon les talents. `src/sim/consumer/` (`AssistantDesk`, `ConsumerMarket`, `ConsumerStore`), `data/consumer.json`.
- **Gadgets IA (appli Bidule)** : inspirés des petits objets où vit un assistant (breloque porte-clés à écran, broche, lunettes…). 7 formes, 6 options (écran, caméra, 4G/5G, micro, batterie, coque à oreilles), prototype puis lots à l'« Usine Shenzou n°7 » (remise de volume), ventes selon le prix et la qualité de l'assistant, acheteurs qui s'abonnent à l'assistant, défauts et rappels. Les prototypes s'affichent en 3D sur l'étagère du garage (`GadgetShelf`, `GadgetModel`). `GadgetDesk`.
- **Objets à attraper** : ballon, cartons, cônes, caddie, pneus… dans le garage et la rue (`src/world3d/loose/`), à prendre, lancer, ou renverser en voiture (`CarBumper`).
- Contenu : 13 trophées (robots, agents, assistants, gadgets), 16 posts Pioupiou, compte parodique « Méga · Muze », réactions au lancement d'un assistant ou d'un gadget, mails de Méga et de l'usine.
- Outils de capture locaux : `tools/app_shots.tscn` (applis du PC, partie de démo `AppShotsDemo`), `tools/robot_shots.tscn`, `tools/gadget_shots.tscn`.
- Équilibrage indicatif (partie test, palier Startup, RX 6600) : un assistant plafonne vers 900 abonnés (la VRAM sature), environ 300 € par jour ; une breloque se vend environ 8 par jour, 36 au palier Licorne.
- **Passe de finition du 23/12** : étiquettes de l'étagère sur le bord de la planche, formes lisses (`MeshCache.smooth()`), robots refaits en formes arrondies, camionnette à kebab régénérée (`tools/assets/food_truck_v2.py`), 21 noms trop proches de vrais personnages ou marques remplacés (ChatGPT → ClosedChat, OpenAI → ClosedMind…), « Méga » partout avec l'accent, plus de candidats en double sur LinkedOut, fenêtres du PC qui s'ouvrent à droite des icônes, assistant en panne de SLA sans recette ce jour-là. Bot d'équilibrage grand public (`tests/sim/balance/test_consumer_balance.gd`, 240 jours, 3 seeds) : assistants et gadgets font 35 à 39 % des recettes, pas de faillite.
- **Charte « néon de nuit » d'Overfit OS** : `OsStyle` (tailles HERO 34, TITLE 23, BODY 17), boutons lumineux, pastilles à cocher `OsStyle.chip()` (aussi pour le tactile), en-têtes d'appli en dégradé (`HeroGlow`), icônes dessinées (`OsGlyphs`, `OsIcon`) sur le bureau, les fenêtres, le menu et la barre des tâches, aperçu 3D qui tourne (`ModelPreview`) dans RoboFab et Bidule, visage de l'assistant (`AssistantAvatar`) dans Persona. HUD agrandi avec un liseré lumineux ; au tactile, la carte de l'heure passe sous les boutons pause, vitesse et menu.
- **Refonte de toutes les applis (23/12 après-midi)** : briques visuelles dans `src/ui/computer/visuals/` (`OsAvatar` initiales colorées, `OsRing` anneau, `OsMeter`/`MeterBar` jauges, `OsBars` barres ou courbe, `OsGlyphBadge` médaillon, `StepDot` frise, `GpuArt` carte graphique aux ventilateurs qui tournent, `RackArt` baie de serveurs). Chaque appli a un visuel à elle : Mail (avatars, lecteur), Objectifs (anneau + frise de campagne + trophées en tuiles), ClientHub (fiches clients, exigences en pastilles), GPU Manager (carte graphique, VRAM, scores en barres), Overfit Cloud (en-têtes de produit, anneaux Pro), Labo (anneau d'entraînement, scores en barres), AgentOps (tête d'agent `AgentFace`), CloudShop (vitrine en fiches), Matos (baies), LinkedOut (fiches de profil), Pitchr (anneaux hype/capital, frise des levées, cartes d'investisseurs), Pioupiou (fil social), Folies (catalogue), Classements (`LeaderboardPodium` + barres), Sauvegardes (médaillons), Banque (courbe de trésorerie `FinancePage.balance_history`, flux, anneau de palier). Écran titre (emplacements en médaillons, nouveautés avec icônes), menu pause (logo), réglages graphiques groupés et qui défilent sur téléphone. Test `tests/ui/computer/test_os_visuals.gd`. Listes déroulantes : toutes passent par `OsStyle.option_button()`, habillées par `OsSelect` (chevron et coche dessinés, menu `PopupMenu` sombre arrondi, lignes plus hautes au tactile, 560 px de haut au plus puis défilement) ; `OsSelect.style_popup()` sert pour tout futur menu.
- Outils de capture locaux en plus (ignorés par git, à recréer au besoin) : HUD et menu pause, et mode téléphone (tactile émulé, `ui_scale` 1,5, fenêtres en plein écran).

### Nuit du 23 au 24/12/2026 : vérifications et finitions

- **Vérifié en faisant jouer un bot dans la vraie scène** (outil local `tools/_playthrough`, HUD, PC, mails et fenêtres) : deux parties de 180 jours (graines 7 et 22), victoire au jour 180, aucune erreur de script ; robots, agents, assistants et gadgets lancés pendant la partie, chaque appli ouverte tous les 7 jours. Observé (non changé) : avec les levées de fonds du bot, la trésorerie passe ~6 M€ vers le jour 40 et ~30 M€ après l'entrée en Bourse.
- **Anciennes sauvegardes** : une partie v0.164.3 du jour 12 (fixture `tests/fixtures/saves/v0_164_jour12.json`, test `tests/sim/save/test_old_saves.gd`) se recharge, se rejoue 28 jours avec Persona et se réécrit ; une partie du jour 90 a été rechargée dans le vrai jeu, jouée 6 jours, nouvelles applis ouvertes et resauvegardée (capture).
- **Prendre et lancer avec les vraies touches** : `tests/world3d/test_grab_with_input.gd` (touche Interagir et bouton tactile).
- Correctif : le lissage d'écran (FXAA) n'existe pas en rendu compatible (web, téléphone) ; la ligne est cachée dans les réglages (`GraphicsApplier.supports_screen_aa()`).
- **Notifications refaites** (`HudToastCard`) : médaillon selon le sujet (bilan → Banque, panne → « ! » rouge, trophée, objectif, robot, agent…), titre court, barre de temps ; même style pour la notification du PC (`OsNotifier`).
- **Écrans de fin refaits** : confettis (`EndingConfetti`) et trophée doré pour la victoire, billet pour « Vendu ! », logo éteint pour la faillite, courbe de trésorerie de la partie (`EndingChart`). Sur téléphone, le bilan défile et les boutons restent visibles (`EndingFrame`, trouvé en capture : les boutons étaient coupés).
- **Comptoir des boutiques de rue refait** (`StreetShopPanel`) : bandeau aux couleurs de la boutique, vendeur et bulle, articles en fiches numérotées, ticket de caisse.
- **Garage vivant** : vitrine RoboFab sur l'établi vert (`RobotShowcase`, un modèle réduit par gamme, deux au plus, plaque devant chaque socle), écran de bord au mur du fond (`MachineBoard` : agents, abonnés, gadgets vendus, robots au travail, recettes de la veille), robots qui font leur ronde (`GarageRobots`/`GarageRobot`, aspirateur, chien ou humanoïde au sol, drone sous le plafond, deux au plus ; animation partagée avec la rue dans `RobotMotion`) et vieille télé qui montre le visage de l'assistant en ligne (`AssistantTv`, `SubViewport` rendu une fois) et le fait parler quand on approche (`tv_lines` par caractère dans `data/consumer.json`). Tout apparaît avec la première activité. Viser la vitrine, l'étagère des gadgets, la télé ou l'écran de bord et appuyer sur Interagir assoit le joueur au PC avec RoboFab, Bidule, Persona ou la Banque ouverte (`AppShortcut`, action `open_app`).
- **Gadgets dans la rue** : des passants tiennent le gadget le plus vendu du joueur dans la main droite (`StreetWalkers.sync_gadgets`, `StreetWalker.carry`, os `hand_r`), un de plus tous les 150 vendus, au plus un tiers des passants, jamais les livreurs.
- **Entretien des robots en boutique** : effet `robot_care` des articles de rue (`StreetMarket.robot_factor()`, sauvegardé), graisse chez Kévin (×0,5 sur les bêtises pendant 7 jours) et colliers GPS au point relais (×0,4 pendant 10 jours) ; refusé sans robots.
- **Astuces de Kévin** (`FeatureTips`, `CompanyStats.tips_sent`) : un mail au palier Startup pour AgentOps et Persona, un au palier Scale-up pour RoboFab et Bidule, une seule fois, pas si le joueur s'en sert déjà (une vieille sauvegarde les reçoit le lendemain du chargement).
- **Défi de la semaine** : carte refaite (médaillon selon le sujet, jauge, frise des 7 jours, `WeekStrip`) ; 6 défis robots/agents/assistants/gadgets avec un prérequis (`requires` dans `data/challenges.json`) pour n'être tirés que si le joueur a déjà l'activité.
- **Contenu** : 7 événements robots/agents/assistants/gadgets (`requires` dans `data/events.json`), réactions Pioupiou au premier robot et au premier agent (`robot_launch`, `agent_launch`, pas de réannonce pour une vieille sauvegarde), **saisons 9 et 10 de la saga** (le pigeon consultant, 9 mails dont une branche, trophée « Neuf saisons » à 64 mails ; le film « Le Pigeon et le Garage », 8 mails dont une branche selon que l'on joue son propre rôle, trophée « Dix saisons » à 71 mails ; 55 trophées).
- Partie de contrôle finale (graine 7, 200 jours, tout le contenu de la nuit) : 0 erreur, Hyperscaler et réputation 100, mais pas de victoire avant le jour 200 (le bot finit 2e de saison depuis la Bourse ; les nouveaux événements et défis décalent le hasard). En sim pure, les graines 7, 22 et 33 gagnent toujours au jour 180. Corrigé au passage : le dernier objectif affichait « 2 / 1 » au lieu du rang.
- **Mesure, sans changement** (`tools/_no_raise.gd`, local) : sans aucune levée de fonds, le bot passe les paliers presque aussi vite (palier 4 au jour 104 ou 216 selon la graine) mais finit avec ~0,8 à 2 M€ au lieu de 28 à 37 M€, et ne gagne pas en 240 jours (la Bourse demande des levées). Les levées font donc l'essentiel de la trésorerie de fin de partie : à décider en jouant.
- Outils locaux de la nuit (ignorés par git) : `_playthrough` (partie complète jouée par un bot), `_ending_shot` (notifs, boutique, fins, défi), `_showcase_shot`, `_old_save_play`, `_topdown`.

#### Deuxième moitié de la nuit (24/12, 1 h à 4 h 30, 695 tests)

- **Le hasard, pas le contenu** : la 4e partie de contrôle ne gagnait plus avant le jour 200. Sur 8 graines, avant et après la nuit : avant, toutes gagnent au jour 180 ; après, 5 au jour 180, 2 au jour 90 et une sans victoire. Avec les nouveaux événements réglés à zéro effet, les résultats ne bougent pas : c'est le tirage décalé par les événements en plus, pas leur effet. Avant la nuit, d'autres graines donnaient déjà 90 ou pas de victoire. Rien changé.
- **Version web vérifiée en local, sans rien déployer** : modèles d'export Godot 4.8 installés sur la machine de test, export « Web » avec textures à 512 px (`index.pck` 58 Mo, 53 Mo compressé ; `index.wasm` 32 Mo, 9,5 Mo compressé). Le pack se lance dans Godot (900 images, aucune erreur de script). Pas de navigateur disponible sur la machine de test : le jeu web n'a pas été joué dans un navigateur.
- **Perfs en réglage téléphone** (outil local `_draw_audit`, rendu compatible, logiciel : les FPS ne veulent rien dire ici, seul le nombre d'appels de dessin compte, et ça ne remplace pas un vrai téléphone) :
  - robots : les pièces fixes d'un robot sont fusionnées en un maillage par matière (`RobotModel._merge_static`), et les robots de la rue utilisent des formes moins détaillées (`MeshCache.smooth(..., light)`). Rue ouest : robots 176 → 111 surfaces, 144 000 → 29 000 triangles ;
  - ombre du soleil : hors du réglage haut, deux tranches et 45 m de portée au lieu de quatre tranches et 80 m (`GraphicsApplier._shape_sun`), et les intérieurs des boutiques ne projettent plus d'ombre. Rue ouest en réglage moyen (celui des téléphones) : **2 655 → 1 376 appels de dessin** ;
  - modèles glb : les petits morceaux ordinaires d'un modèle sont fusionnés en un maillage par matériau (`ModelCache._merged`), sans toucher aux surfaces peintes, aux vitres de nuit, aux affiches, au transparent ni aux gros morceaux. Rue ouest en moyen : **1 376 → 1 220**. Les 24 captures de `street_shots` sont identiques avant/après ;
  - intérieurs des boutiques dessinés jusqu'à 22 m au lieu de 32 (`InteriorShell.DRAW_DISTANCE`) : rue ouest **1 220 → 1 093** ;
  - triangles réellement dessinés par image, ombres comprises (`_draw_audit` les affiche maintenant) : en réglage moyen, le seuil de simplification des modèles lointains suit la définition de l'image 3D (`GraphicsApplier.lod_threshold` : 1 px en Élevé, 2 px en Moyen, 4 px en Bas) et l'ombre du soleil s'arrête à 30 m. Rue ouest **1,40 → 1,23 million**, rue est 1,34 → 1,07 million, garage 444 k → 395 k ; appels de dessin rue ouest **1 020**. En réglage Bas (sans ombre) : 610 k triangles, 718 appels. Les plus gros restent les arbres (modèle de 70 000 triangles, 10,9 Mo) et l'ombre du soleil (la moitié des triangles en Moyen) ;
  - garage en moyen : 548 ; datacenter du lac (60 baies) : 121. Mémoire vidéo du build PC : ~1 Go, surtout des textures (le web et l'APK les plafonnent à 512 px).
- **Débuts de partie** : au jour 1, le bureau du PC ne montre plus que Mail, Objectifs, ClientHub, GPU Manager, Banque et Sauvegardes. Les autres applis arrivent avec les objectifs et les paliers (`AppUnlocks`, règles en tête du fichier), annoncées par une notification et une étiquette NOUVEAU (`AppArrivals`, `AppUnlockWatcher`). Rien n'est sauvegardé : une vieille partie retrouve chaque appli dont elle se sert, le Sandbox montre tout. Les 9 premiers objectifs disent où aller sous l'objectif du HUD (champ `how` de `data/goals.json`). Correctif : le menu Démarrer dépassait de l'écran une fois toutes les applis là, il défile maintenant.
- **Sons** (synthétisés par `tools/make_sounds.py`, les anciens inchangés) : clic, fenêtre qui s'ouvre et se ferme, notification, encaissement, objectif, trophée, erreur, appli débloquée, pas sur béton, souffle des serveurs du garage. `FeedbackSounds` choisit le son de chaque notification et message d'appli, `PlayerFootsteps` fait un pas tous les 0,72 m. Volumes réglés à la mesure (crête et niveau moyen), **pas encore écoutés**. Les pas ont été remontés à -8 dB pour sonner au niveau de la rumeur de la rue.
- **Commandes de flotte RoboFab** (`FleetOrders`, `FleetOrder`, `FleetSettings`, section `fleet` de `data/robots.json`, carte `FleetOrderCard`) : dès la première gamme, un client écrit tous les 5 jours pour louer des dizaines de robots d'un métier pendant 7 à 14 jours (plus au fil des paliers). On accepte avec une gamme qui a assez de robots libres et un cerveau assez bon ; les robots loués quittent le marché libre, sont payés 1,5 fois le métier, une prime tombe à la fin (et de la réputation). Deux jours sans les robots promis : pénalité. Bot de contrôle : 24 à 26 commandes en 200 jours, 275 à 310 k€, victoire toujours au jour 180. Seule la première offre arrive aussi par mail (les suivantes sont dans le bilan du soir). Corrigé après la partie de contrôle : le client demandait un cerveau hors de portée en milieu de partie (marge 8 → 4, et les offres visent un métier qu'une gamme atteint).
- **Commandes de revendeurs Bidule** (`RetailOrders`, `RetailOrder`, `RetailSettings`, section `retail` des gadgets dans `data/consumer.json`, carte `RetailOrderCard`) : dès qu'un gadget se vend, une enseigne propose tous les 10 jours de prendre un lot (2 jours de ventes, 250 au plus) au prix de gros (moitié du prix public, jamais sous 1,3 fois le coût d'usine), à livrer avant une date. Le lot part tout seul dès que le stock suffit, avant les ventes du jour ; en retard, 15 % de pénalité. Bot de contrôle : 18 lots en 200 jours, environ 320 k€.
- **Premier jour vu en jouant** : chaque offre de ClientHub disait « Aucun modèle déployé » sans dire quoi faire. ClientHub montre maintenant « D'abord, faites tourner un modèle » avec un bouton qui ouvre GPU Manager (signal `app_requested` des pages), comme la ligne du premier objectif et le mail de bienvenue.
- Corrections vues en capture : pancarte écrite par-dessus le nom du lieu dans le datacenter du lac et le siège (et nom illisible sur mur blanc), défi « Personne ne s'échappe » qui affichait « 0 sur 0 au maximum ».
- **Partie de contrôle dans la vraie scène** (graine 7, 130 jours, avec commandes de flotte) : 0 erreur de script, Hyperscaler au jour 130, 21 commandes de flotte livrées, aucune ratée. Vieille sauvegarde v0.164.3 du jour 90 rechargée à nouveau dans le vrai jeu en fin de nuit : 6 jours joués, applis ouvertes, resauvegardée, aucune erreur.
- **Meubles en blocs biseautés** : les 61 décors sans modèle (bureaux, canapés, baies, frigos…) ont des arêtes chanfreinées (`RoundedBox`, `MeshCache.part()`).
- Outils locaux en plus : `_draw_audit` (surfaces et triangles par groupe), `_first_minutes` (premières minutes), `_fleet_shot`, `_fleet_balance`, `_unlock_days`, `_props_gallery`.

### Matin du 24/12/2026 : prologue, niveaux et todo du tableau

Demande de Loévan : un vrai tutoriel prologue comme dans les vrais jeux, le todo bien posé sur le tableau (il flottait), et des niveaux avec des choses à débloquer pour qu'il y en ait moins au début.

- **Niveaux de l'entreprise** (`data/levels.json`, `LevelCatalog`, `LevelDef`, `CompanyLevel` dans `src/sim/progression/`) : 15 niveaux aux titres drôles. L'XP se déduit de ce que l'entreprise a fait (contrat signé +15, terminé +25, objectif +60 et plus, trophée +20, défi +50, journée +5) : **rien n'est sauvegardé**, une ancienne partie retrouve son niveau d'elle-même (sauvegarde v0.164.3 du jour 12 : niveau 7, du jour 90 : niveau 13). Un objectif qui devient l'objectif en cours accorde d'office le niveau dont son appli a besoin (champ `goal`), un objectif n'attend donc jamais son appli (test).
  - Niveau 1 : le garage, le PC et ses 6 applis du premier objectif. Niveau 2 (premier client) : la rue, CloudShop, Pioupiou. 3 : Overfit Cloud et les défis de la semaine. 4 : LinkedOut et la voiture. Puis Matos, Labo, Classements et AgentOps, Persona, Pitchr, RoboFab, Bidule, Folies (niveau 12). 13 à 15 : titres seulement.
  - Bot de contrôle (graines 7, 22, 33) : niveau 5 vers le jour 9, 10 vers le jour 45, 15 vers le jour 150 ; victoire toujours au jour 180.
  - `AppUnlocks` suit les niveaux (au lieu des paliers et objectifs) et garde toujours les applis dont une vieille partie se sert. La porte de la rue et la voiture refusent avec la phrase de `LevelGate` (« La rue arrive au niveau 2. Atteignez l'objectif … »). Les défis de la semaine ne commencent qu'au niveau 3.
  - Écran « Niveau supérieur ! » (`src/ui/levels/level_up_card.gd`) avec chaque nouveauté et son icône (`LevelFeatures`, pictogrammes rue, voiture, défis et niveau dans `OsGlyphs`), notification et son. `LevelArrivals` remplace `AppArrivals`. Barre d'XP sous le nom de l'entreprise dans le HUD. Section « Niveaux et déblocages » dans Objectifs (`LevelLadder`).
- **Prologue** (`data/prologue.json`, `Prologue` et `PrologueCatalog` dans la simulation, `PrologueDirector` dans `src/game/prologue/`, `PrologueIntro` et `PrologueCard` dans `src/ui/prologue/`, `PrologueMarker` dans `src/world3d/interaction/`) : une nouvelle partie s'ouvre sur l'histoire (écran noir, phrases une à une, clic pour accélérer), puis « Jouer le prologue » ou « Passer ». Huit étapes : lire le tableau, s'asseoir au PC, lire le mail de Mamie, lancer un modèle, signer un premier client, se lever, sortir dans la rue, finir la journée. Carte en haut de l'écran (à droite au PC), flèche lumineuse au-dessus du tableau, du PC, de la porte ou du lit (de la porte du garage depuis la rue), icône à ouvrir qui clignote sur le PC avec « ICI », le temps en pause jusqu'au premier client, les étapes faites en avance comptent, l'objectif du HUD se cache pendant le prologue. On le passe depuis l'histoire, la carte ou le menu pause. L'avancée est dans la sauvegarde (`prologue`) ; une sauvegarde d'avant ne le rejoue pas. Joué de bout en bout dans la vraie scène (outil local `_prologue_shot`, `_prologue_mobile`).
- **Todo du tableau** (`ChalkTodo`, `src/world3d/machines/chalk_todo.gd`) : l'étiquette qui flottait devant le chevalet (dans `garage.tscn`) est remplacée par de la craie posée à plat sur l'ardoise penchée. Pendant le prologue, elle coche ses étapes ; ensuite : objectif en cours, prochain niveau, et les corvées (loyer de Mamie, RX 6600 de Kévin, AGI vendredi).
- Tests : 727 verts. Captures dans `/mnt/project-files/overfit-inc/prologue_*.jpg`.
- Pas vérifié : jouer le prologue manette en main ou au doigt sur un vrai téléphone ; le rythme des niveaux pour un humain (le bot va plus vite qu'un joueur).

### 24/12/2026 : modèles 3D, atelier, robots à monter et casque VR

- **Atelier Blender** (`art/blender/studio/`) : un script par famille (`make_*.py`), une boîte à outils commune (`kit.py`), usure et ombrage de contact calculés. `python art/blender/studio/build.py [noms]` (paquet `bpy`) refabrique les `.glb`. Refaits ainsi : meubles et machines des bureaux, voitures et mobilier de rue, matériel du garage, composants de PC et serveurs, établi, pièces des six robots, façades, vitrines et intérieurs des boutiques, habitacle de la voiture pour le casque.
- **Établi** (façon PC Building Simulator) : un PC, un serveur ou un robot acheté arrive en pièces et se monte à la main. Simulation dans `src/sim/workshop/` (`Workshop`, `WorkOrder`, `BuildPlanner`), plans dans `data/blueprints.json`, composants (dont les absurdes) dans `data/components.json`, scène dans `src/world3d/workshop/` (`AssemblyBench`, `AssemblyStage`), affichage dans `src/ui/workshop/`, boutique dans l'appli **Monte-Tout**.
- **Version Meta Quest 3S** : `docs/VR.md` (installation, gestes, fabrication de l'APK, code). Mains nues ou manettes, montre au poignet, clavier AZERTY, établi à deux mains, vraie conduite au volant. Vérifiée par `tests/vr/` (faux casque), par des captures et face au casque simulé de Monado (vrai moteur OpenXR). **Jamais essayée dans un vrai casque** : confort, taille des textes et cadence sont à sentir. Mesures dans la rue : environ 230 à 300 appels de dessin à pied, 700 dans le pire cas (au volant, toute la rue en enfilade).
- Tests : 784 verts, dont 24 pour la VR.

### Nuit du 24 au 25/12/2026 : nuit, garage et bureaux
- **Rue la nuit** : la lune remplace le soleil (`OutdoorLook`), quatre lampadaires sur le square, plaque du square lisible.
- **Fenêtres avec vue** : `WindowView` (`src/world3d/kit/`), un shader sans décor à modéliser derrière la vitre : `garden`, `canal`, `skyline`, `lake`. La vue suit l'heure ; dans le garage, le soleil entre aussi (`GarageWindow`).
- **Sept bureaux refaits** : `OfficeShell` (sol, murs, plinthes, poutres, fenêtres), `OfficeStyle` (clé `style` de `offices.json`), affiches encadrées (`SignBoard.hang`), ombres au sol, rack avec flancs et porte arrière détaillés.
- **APK Quest dans la CI** : chaque release reçoit `OverfitInc-vX.Y.Z-quest.apk` (jobs `quest` et `quest-release` de `release.yml`), toujours signé avec la même clé, donc installable par-dessus.
- Incident : le commit `05e2be6` a été poussé sans ses nouveaux fichiers. La CI l'a refusé (aucune release) et `e6e6be0` le corrige. Toujours vérifier `git status` avant de pousser : `git add -u` ignore les fichiers nouveaux.

### 25/12/2026 : conduite à la première personne
- **Au volant** (`src/world3d/vehicle/`) : on conduit depuis le siège. `CarCabin` (habitacle, volant, levier, compteurs à aiguilles) sert à la fois à l'écran (`DriverView` : regard à la souris ou au doigt, tête qui bouge, `CarMirror` : rétroviseur réel sur ordinateur, `DriverBody` : mains, manches, jambes) et au casque (`VrDrive`). V, ou le bouton « Vue », repasse derrière la voiture.
- **Habitacle remodelé** (`make_car.py`) : surfaces courbes subdivisées (`Model.sheet`, `Model.pad`), coutures (`Model.stitches`), ombrage calculé sur tout l'intérieur (`shade_reach`). Matières ajoutées à `PropMaterials` : `vinyl`, `nappa`, `cloth`, `piano`.
- **VR sur PC** (`docs/VR.md`) : même jeu Windows, bouton « Jouer en VR » ou `Overfit Inc VR.bat`, rendu Vulkan « mobile » dans le casque (Forward+ y trouait les mains), réglages graphiques à part, manettes Quest, Index, Vive, WMR et HP Reverb. Vérifié avec le jeu exporté face au casque simulé de Monado (Vulkan) ; essayé une première fois sur Windows avec un vrai casque (0.236.1 : le jeu s'ouvre, mains trouées, corrigé depuis) ; la correction reste à confirmer dans le casque.
- **Mains nues** (`make_hands.py`, `VrHandSkin`) : anatomie MakeHuman (`hand_source.py`), peau 2048 calculée par `hand_skin.py` (pores, plis, veines, ongles), manche de sweat, un os par articulation, dans tout le mode casque et au volant. **Montre** (`WristWatch`, `make_watch.py`) : ses aiguilles donnent l'heure du jeu. `RimGrip` referme la main sur la jante.
- **Confort du casque** :
  - levier qui garde l'allure (`CruiseLever`), pour rouler les deux mains sur le volant ;
  - menu « Confort du casque » (`VrComfort`, `VrComfortPanel`) : rotation par crans ou en continu, force de l'anti-nausée (`VrVignette`), mode gaucher (`VrRig.main_hand()`) ;
  - ombres de contact (`VrShadows`) : une tache douce sous ce qui touche le sol, en deux appels de dessin ;
  - conduite allégée (`VrDetail.set_driving`) : d'environ 740 à 545 appels de dessin au départ de la rue, mesurés sans casque. Coudre les façades en un maillage a été essayé et abandonné : peu d'appels gagnés, et les niveaux de détail perdus.
- **Déplacement à mains nues** (`VrHandTravel`, `VrAirStick`), refait après un premier essai jugé désagréable au casque :
  - la main de la montre, pincée dans le vide, est un joystick invisible (marche, course plus loin) ; elle n'agit plus que sur ce qu'elle touche ;
  - l'autre main tourne si on la tire de côté, ou téléporte si on la tient vers le sol ; le premier geste reconnu décide ;
  - réglage « Marcher sans manettes » dans le confort ; distances et délais à affiner au casque (constantes en tête des deux fichiers).
- **Les gens réagissent aux mains** (`VrSocial`, `Reactive`, `data/reactions.json`) : passants, commerçants, clients et robots répondent au doigt d'honneur, au pouce levé, au V, aux cornes, au coucou, et quand on les touche (corps, tête, nez, check, gifle). Ils s'énervent si l'on insiste, rendent le geste, tombent ou s'enfuient, et un voisin commente. Au volant, les signes marchent aussi. Seuils de reconnaissance (`VrHandSign`) et vitesse de gifle (`VrSocial.SLAP_SPEED`) à confirmer au casque.
- **Texte lisible sur le Quest seul** (retour du joueur : « limite illisible, surtout sur le PC ») : le PC, les menus et la montre sont affichés par le casque lui-même (`VrGlass`), tous les textes sont environ 40 % plus gros, l'image du jeu est plus fine. Vérifié avec le casque simulé Monado en rendu Compatibilité (netteté, objets devant et derrière l'écran). À confirmer sur un Quest : la netteté réelle et la cadence dans la rue (`VrGame.DEFINITION`, 1,2 ; à baisser si ça saccade).
- Pas vérifié : la fluidité, le dosage de l'anti-nausée et la prise du levier dans un vrai casque.

### 31/12/2026 : des robots rentables et de vrais trucs où mettre son argent

Constat de départ, mesuré avec des bots sur 180 jours : l'atelier de robots rapportait environ 1 M€ par mois, presque tout avec les méga-mechas, et 35 à 50 M€ dormaient en banque après l'entrée en Bourse. Les levées de fonds n'ont pas changé (demande du joueur).

- **Robots** (`src/sim/robots/`, `data/robots.json`) : prix et paies revus, RoboFab arrive au niveau 8 (au lieu de 10). `RobotYield` calcule tout au même endroit (gain net, places, jours pour se rembourser) pour la simulation et les écrans. `RobotCareer` : une gamme prend de l'expérience et monte en grade ; changer son cerveau ou son métier lui en fait oublier une partie. Après une commande de flotte, une gamme retrouve son métier.
- **Agences** (`RobotAgencies`, niveau 10) : 7 villes, 3 ouvertes au plus, un loyer et un caractère chacune.
- **Gratte-Cloud** (`src/sim/tower/`, `data/tower.json`, appli Gratte-Cloud, niveau 11) : 8 étages, 3 aménagements au choix par étage, chacun avec un défaut ; 50,75 M€ en tout ; refaire un étage coûte la moitié et le ferme 3 jours.
- **Investisseurs** : `Company.investor_revenue_cents()` plafonne les robots (`robot_revenue_cap_eur` dans `data/funding.json`) et ignore la tour, pour que les levées gardent leur taille.
- **Dehors** : `src/world3d/tower/` (`TowerSite`, étages, grue, enseignes, sommet) et `src/world3d/follies/` (`StreetFollies`, un décor par Folie, dont un dirigeable, un essaim et des satellites animés). Tout passe par `TowerKit`, qui regroupe les pièces en multimeshes. Ajouter une Folie demande un décor dans `FollyModels` (testé).
- **Ciel** : le trait pointillé vertical venait de la couture du panorama (`photo_sky.gdshader`), corrigé.
- Contenu : 4 trophées, 4 posts Pioupiou.
- **Bots** : `tests/sim/balance/robot_bot.gd` tient un atelier comme un joueur attentif ; `test_robot_balance.gd` garde l'équilibre.
- À savoir : miser toute la tour sur la réputation peut faire gagner dès la première saison (jour 90 sur 2 graines sur 4), contre le jour 180 sinon.
- Pas testé : vrai casque, vrai téléphone, partie jouée par un humain. Dans la vue la plus chargée essayée, 4 étages et toutes les Folies ajoutent 10 % d'appels de dessin (1 683 → 1 851).

## 5. Tâche en cours

Essayer l'APK Quest dans un vrai casque (`docs/VR.md`) et régler ce qui gêne : hauteur des écrans, sensibilité du pincement (`VrGesture`), force des lancers, cadence dans la rue et au volant (`VrDetail`), force de l'anti-nausée (`VrVignette`), course du levier (`VrDrive`).

Publier la grosse mise à jour du 23/12 dès que GitHub Actions remarche (facturation du compte à régler par le propriétaire). Pour la sortir en 1.0.0, ajouter le footer `Release-As: 1.0.0` au commit voulu (voir `docs/VERSIONING.md`). Points à vérifier en jouant :

- Persona, Bidule, RoboFab et AgentOps : vérifiés par les tests, des captures et deux parties complètes jouées par un bot dans la vraie scène (nuit du 23/12), pas encore par un humain (équilibrage à sentir) ;
- prendre et lancer un objet : testé par GUT avec les vraies touches (clavier et bouton tactile émulés), pas encore manette en main ni sur un vrai téléphone ;

- le HUD, l'écran titre, le bureau du PC et les applications ont été vérifiés par captures (PC et format téléphone émulé), pas encore en jouant ni sur un vrai écran tactile ;
- l'APK n'a jamais été installé sur un vrai téléphone (performances, taille des boutons, lisibilité du bureau sur petit écran) ;
- la rue, les bureaux 3D et la conduite n'ont été vérifiés que par les tests et des captures ; les boutiques, le squat, les halls des locaux, les passants et les pigeons l'ont été par captures, pas manette en main ; les sons n'ont jamais été écoutés en jeu (volumes à régler à l'oreille) : à régler à l'œil (hauteur des textes, couleurs du ciel la nuit, sensation de conduite, sortie de voiture contre un mur), et à mesurer en FPS sur téléphone, surtout dans le datacenter du lac (60 baies).

## 6. Prochaines étapes (ordre conseillé)

1. Essayer le jeu pour de vrai (section 5) et corriger ce qui gêne, surtout sur téléphone.
2. Équilibrer l'API et les abonnements en jouant (aujourd'hui : quelques euros par jour au Garage, 30 à 80 € par jour au palier Startup sur la RX 6600, qui sature vite en VRAM). Économie : depuis la v0.118.4, le bot d'équilibrage entre en Bourse vers le jour 110 et gagne au jour 180 ; il plafonne à 10 serveurs, un vrai joueur ira plus vite. Les Folies (v0.97.0) donnent de quoi dépenser ; reste à vérifier en jouant si les levées sont trop généreuses.
3. Monde : façades en kit pour l'entrepôt et le data center (kit Poly Haven « modular_factory_facade » déjà téléchargé), réduire encore les appels de dessin de la rue en enfilade (regrouper en rangées les décors identiques).
4. Contenu : saison 11 de la saga (le final de la saison 10 annonce une suite, « le retour du rack »). L'écran « Vendu ! » et la carte du défi de la semaine ont été vérifiés en capture (nuit du 23/12).
5. Mesurer les FPS sur un vrai téléphone (l'outil `tools/street_fps.tscn` existe, les chiffres RX 6600 sont en section 4).
6. Dette connue :
   - le zip Windows pèse environ 108 Mo (textures complètes) ; l'APK et le build web sont plus légers depuis la v0.97.1 ;
   - la version web n'a été vérifiée qu'en rendu logiciel et en export local lancé dans Godot (jamais jouée dans un navigateur ; FPS et son à tester dans un vrai navigateur) ;
   - les sons d'interface et les pas (nuit du 24/12) n'ont jamais été écoutés : volumes à régler à l'oreille dans `FeedbackSounds.VOLUMES` et `PlayerFootsteps.VOLUME_DB`.

## 7. Carte rapide du code

| Où | Quoi |
|----|------|
| `src/sim/` | Simulation pure, testable sans scène (dont `megaprojects/`, `achievements/`, `feed/` pour Folies, trophées et Pioupiou) |
| `src/game/` | Orchestration : `boot.gd` (démarrage, `BootHandoff`), `main.gd`, `GameTime`, `GameSession`, `EventBus` (autoload), `InputActions` |
| `src/ui/ui_kit.gd` | Palette et composants communs de l'interface |
| `src/ui/hud/`, `src/ui/menus/` | HUD en cartes, écran titre, menus pause, victoire, faillite, panneau Graphismes |
| `src/ui/computer/` | Bureau du PC : `desktop/` (fenêtres, barre des tâches) et `apps/` (21 applis, dont Gratte-Cloud, Matos, LinkedOut, Pitchr, Overfit Cloud, Pioupiou, Folies, AgentOps, RoboFab, Persona et Bidule) |
| `src/ui/touch/` | Commandes tactiles du téléphone |
| `src/game/settings/` | Paramètres graphiques |
| `src/vr/` | Version casque : corps, mains, écrans flottants, établi, conduite (voir `docs/VR.md`) |
| `src/sim/workshop/`, `src/world3d/workshop/`, `src/ui/workshop/` | Établi : commandes, plans, montage à la main |
| `tools/quest/` | Fabrication de l'APK Meta Quest |
| `art/blender/studio/` | Atelier Blender en Python : tous les modèles faits maison |
| `src/world3d/` | Garage, joueur, rack, éclairage, interactions ; kit de décors, bureaux, rue, voiture (`kit/`, `offices/`, `street/`, `vehicle/`, `world/`) |
| `src/game/world/` | Zones du monde et passage des portes (`WorldZones`, `WorldController`) |
| `src/ui/street/` | Comptoir des boutiques de la rue |
| `data/` | Catalogues et équilibrage JSON |
| `assets/` | glb, textures, écrans, logo (`branding/`), polices (`fonts/`) |
| `art/` | Sources Blender, ignorées par Godot (`.gdignore`) |
| `.github/scripts/` | Version, notes de release, exports Windows, Web et Android, publication web |
| `.github/web/` | Fichiers de la branche `web` déployée par Vercel |
| `tests/` | Tests GUT, rangés comme `src/` |
| `tools/` | Outils console : `contract_balance.gd`, `bench_table.gd`, `polyhaven_fetch.py` |
