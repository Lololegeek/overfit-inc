# Version web sur Vercel

Le jeu se joue dans le navigateur grâce à l'export Web de Godot (renderer
Compatibility, sans threads, donc sans en-têtes COOP/COEP).

## Adresses

- `/` : la page d'accueil, avec la bande-annonce (dossier `site/`).
- `/jouer/` : le jeu. Jusqu'à la v0.239.0 il s'ouvrait directement à la racine.

Les sauvegardes du navigateur (IndexedDB `/userfs`) sont rangées par domaine et
non par page : une partie commencée quand le jeu était à la racine se retrouve
dans `/jouer/`. Changer de domaine, en revanche, les ferait disparaître.

## Page d'accueil (`site/`)

- HTML, CSS et JavaScript sans outil de build, un fichier par responsabilité.
  `.gdignore` la cache à Godot, donc elle n'entre pas dans les exports du jeu.
- `assemble_web.sh` copie `site/` à la racine et le jeu dans `jouer/`, puis
  `render_site.py` remplit les `{{REPÈRES}}` (version, liens et tailles des
  téléchargements) et `check_site.py` arrête la publication s'il manque un
  fichier. Le site en ligne reste alors celui d'avant.
- Bande-annonce : H.264, 1080p large (15 Mo) et 864 × 1536 verticale (11 Mo),
  réencodées depuis les exports d'origine. Rien n'est téléchargé avant l'appui
  sur le bouton.
- `js/appareil.js` choisit le gros bouton : jeu web sur ordinateur, APK sur
  Android, partage du lien sur iPhone. La version web n'a pas de commandes
  tactiles (`TouchInput.is_enabled()` est faux dans un navigateur).
- Les textes citent le jeu (`data/*.json`) : les relire si ces données changent.

## Chaîne de publication

1. Chaque push sur `main` lance la CI (`.github/workflows/release.yml`), qui
   exporte le build Web dans `build/web/`.
2. `.github/scripts/publish_web.sh` assemble la page et le jeu, puis les pousse sur la branche orpheline
   `web` (un seul commit, écrasé à chaque fois). Il saute la publication si le
   commit n'est plus en tête de `main` ou si le site est identique à celui en
   ligne. GitHub refuse les fichiers de plus de 100 Mo : les gros fichiers sont
   découpés en morceaux de 90 Mo (`index.pck.part00`, `part01`…).
3. Le projet Vercel `overfit-inc` (équipe « Loévan's projects ») est relié au
   dépôt. Il ignore tout sauf la branche `web` (commande « Ignored Build
   Step » : `[ "$VERCEL_GIT_COMMIT_REF" != "web" ]`).
   Depuis v0.144.2, le `vercel.json` à la racine de `main` désactive aussi les
   déploiements de `main` (`git.deploymentEnabled`). Sans lui, chaque push sur
   `main` créait un déploiement annulé qui comptait dans la limite de
   100 déploiements par jour de l'offre Hobby : le 17/12/2026, la limite a été
   atteinte et la version en ligne est restée en v0.141.0 jusqu'au lendemain.
4. Sur `web`, Vercel lance `bash vercel_build.sh`, qui recolle les morceaux
   dans `public/`, le dossier servi. Les fichiers de la branche
   viennent de `.github/web/`.

## Pourquoi pas un `vercel deploy` depuis la CI

L'envoi direct par la CLI est limité à 100 Mo sur l'offre Hobby et demande un
jeton Vercel en secret GitHub. Un déploiement Git n'a pas cette limite et
n'a besoin d'aucun secret.

## Poids du build

Le navigateur télécharge tout le `.pck` avant de lancer le jeu. Les textures
extraites des modèles sont en « Lossy » (WebP) pour cette raison : en
« Lossless », le build web dépassait 260 Mo. Garder un œil sur la taille du
`.pck` à chaque nouvel asset (`docs/ART_DIRECTION.md`).

Mesuré en v0.91.6 : environ 80 Mo transférés au premier lancement (Brotli),
dont 47 Mo de textures de murs et sols (`assets/textures/surfaces`, 1024 px,
compressées VRAM, que Brotli réduit peu). Aux visites suivantes, le
navigateur revalide (304) sans retélécharger.

Depuis v0.97.1, `export_builds.sh` exporte d'abord Windows en pleine
résolution, puis lance `.github/scripts/limit_textures.sh 512` (qui met
`process/size_limit=512` dans les `.import` des textures de
`assets/textures/surfaces` et `assets/models`), réimporte et exporte le Web et
Android. Ces deux builds perdent environ 35 Mo de textures (murs un peu moins
nets de près), le PC n'y perd rien. Les fichiers `.import` du dépôt restent à
0 : la limite n'existe que dans le CI.

Depuis v0.92.3, l'écran titre s'affiche avant le chargement de la scène de
jeu (`src/game/boot.tscn`). Sans threads sur le web,
`ResourceLoader.load_threaded_request` n'aboutit jamais (constaté en v0.92.3 :
blocage après « Nouvelle partie »). `boot.gd` utilise donc un `load()` direct
quand `OS.has_feature("threads")` est faux : il bloque l'affichage le temps
qu'il dure, c'est pourquoi il attend 1,4 s que l'écran titre soit apparu
avant de le lancer. Sur PC et Android, le chargement reste en arrière-plan.

## Piège connu : pas de `Array[PackedStringArray]` en constante

Une constante `const X: Array[PackedStringArray] = [["a", "b"], …]` passe
dans l'éditeur et sur PC, mais dans le build web elle corrompt la mémoire :
textes illisibles (« Invalid unicode codepoint »), puis plantage au lancement
(`RuntimeError: index out of bounds` dans `callMain`). L'aide des touches du
HUD utilisait ce motif. Écrire `Array[Array]` à la place.

Pour isoler ce genre de plantage sans relancer la CI : récupérer le build en
ligne, réécrire `project.binary` dans le `.pck` pour lancer une seule scène,
ou remplacer un `.gd.remap` pour charger un script en texte, puis tester dans
Firefox et Chromium (Playwright).
