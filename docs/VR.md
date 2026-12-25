# Overfit Inc. VR

Tout se fait avec les mains (suivi des mains) ou avec les manettes. Deux façons de jouer :

- **sur le casque seul** : l'APK pour Meta Quest 3S (aussi Quest 2, 3 et Pro), sans ordinateur ;
- **sur PC** : le jeu Windows normal, affiché dans un casque relié à l'ordinateur, avec de plus beaux graphismes que le Quest seul.

## Jouer sur PC (PCVR)

1. Télécharger `OverfitInc-vX.Y.Z-windows.zip` dans la [dernière release](https://github.com/lololegeek/overfit-inc/releases/latest) et tout extraire.
2. Relier le casque : Meta Quest Link ou Air Link, Steam Link ou SteamVR (Index, Vive, Windows Mixed Reality…), et attendre d'être dans leur accueil. Ce logiciel doit être le « runtime OpenXR actif » (réglage dans SteamVR → Paramètres → OpenXR, ou Meta Quest Link → Paramètres → Général).
3. Lancer **`Overfit Inc VR.bat`**, ou `OverfitInc.exe` puis « Jouer en VR » sur l'écran titre (le jeu redémarre dans le casque).

Les sauvegardes sont les mêmes sur écran et au casque ; les réglages graphiques sont séparés. Par défaut : MSAA 4x, ombres du soleil et lueur des écrans. Menu → Graphismes pour monter (toutes les ombres) ou alléger. « Retirer le casque » sur l'écran titre revient au jeu sur écran. Sans casque détecté, le jeu dit quoi vérifier et propose de réessayer.

Avec Quest Link, les mains nues ne marchent que si le suivi des mains est autorisé pour OpenXR (Meta Quest Link → Paramètres → Bêta). Sinon, les manettes font tout.

## Installer l'APK sur le Quest

Chaque [release GitHub](https://github.com/lololegeek/overfit-inc/releases/latest) contient `OverfitInc-vX.Y.Z-quest.apk` (il arrive quelques minutes après les autres fichiers).

1. Activer le mode développeur : application **Meta Horizon** sur le téléphone → l'appareil → Paramètres du casque → Mode développeur (il faut un compte développeur Meta, gratuit).
2. Brancher le casque en USB-C à l'ordinateur et accepter « Autoriser le débogage USB » dans le casque.
3. Installer avec [SideQuest](https://sidequestvr.com) (bouton « Install APK file from folder »), ou avec `adb install -r OverfitInc-vX.Y.Z-quest.apk`.
4. Dans le casque : Bibliothèque → filtre **Sources inconnues** → **Overfit Inc. VR**.
5. Au premier lancement, accepter le suivi des mains. S'il ne répond pas : Paramètres du casque → Mouvements → Suivi des mains.

Pour mettre à jour, installer le nouvel APK par-dessus : les sauvegardes restent.

## Gestes

| Action | Mains nues | Manettes |
|---|---|---|
| Marcher | Marcher dans la pièce, ou pincer dans le vide avec la main de la montre et la pousser : c'est un joystick, plus loin on court | Stick gauche |
| Se téléporter | Pincer avec l'autre main en visant le sol, tenir, puis relâcher | Stick droit vers l'avant, puis relâcher |
| Tourner | Tourner la tête, ou pincer dans le vide avec l'autre main et la tirer de côté (insister pour enchaîner) | Stick droit à gauche ou à droite |
| Embêter les gens | Doigt d'honneur, pouce levé, V, cornes ou coucou en les regardant ; les toucher, leur tapoter la tête, le nez, un check, une gifle | Coucou main ouverte, toucher, check (poignée serrée), gifle |
| Prendre, lancer | Pincer ou serrer un objet, ouvrir la main en lançant | Gâchette ou poignée |
| Écrans, boutons | Appuyer du doigt, ou viser et pincer | Doigt, ou viser et gâchette |
| Heure, argent, objectif, menu | Regarder le dos de son poignet gauche (droit pour un gaucher) | Pareil, ou bouton menu |

La montre contient aussi « Jouer assis » (remonte les yeux à hauteur d'homme) et « Recentrer ».

### Confort

Menu → « Confort du casque » : tourner par crans de 30°, de 45° ou en continu, et la force de l'anti-nausée (aucune à forte). Elle assombrit les bords de la vue tant qu'on avance ou qu'on tourne au joystick ; en voiture, seule la rue s'assombrit, l'habitacle reste net. « Gaucher » échange les deux mains : la gauche vise et tourne, la droite marche et porte la montre (en voiture, les gâchettes ne changent pas : droite pour accélérer, gauche pour freiner). « Marcher sans manettes » permet de n'avoir que la téléportation, avec les deux mains. Les choix sont gardés d'une partie à l'autre.

À mains nues, la main qui marche n'agit que sur ce qu'elle touche ; l'autre vise aussi de loin.

### L'établi

S'approcher suffit. On pince une pièce, on l'approche de son emplacement (elle s'aimante), on ouvre la main. Pour visser ou étaler la pâte, on pince près du point : l'outil arrive dans la main. Un connecteur se pousse du doigt. Pincer le boîtier et bouger la main fait tourner la machine ; tirer sur une pièce posée la retire. Les gros boutons ALLUMER et LIVRER s'enfoncent.

### La voiture

On conduit de la place du conducteur, dans un habitacle complet. Mains sur le volant pour tourner (elles se referment sur la jante), levier pour choisir l'allure : vers l'avant on avance, au milieu on s'arrête, vers l'arrière on recule. Il reste où on le laisse, on peut donc rouler les deux mains sur le volant ; freiner (gâchette gauche), un choc ou lâcher toutes les commandes quatre secondes le ramène au point mort. Appuyer au centre du volant pour klaxonner, bouton SORTIR pour descendre.

## Fabriquer l'APK

La CI le fait à chaque push sur `main` : job « Build Meta Quest » de `release.yml`, avec `.github/scripts/export_quest.sh`, qui contrôle ensuite l'APK (`tools/quest/check_apk.sh`). Si ce job échoue, les autres versions sortent quand même. À la main :

```bash
ANDROID_HOME=/chemin/vers/le/sdk tools/quest/build_quest.sh 0.9.0 overfit-inc-vr.apk
```

Il faut Godot 4.8 et ses modèles d'export, le SDK Android et Java 17. Le script travaille sur une copie du projet : il y ajoute le plugin [Godot OpenXR Vendors](https://github.com/GodotVR/godot_openxr_vendors) (empreinte vérifiée), règle OpenXR (`tools/quest/configure.py`) et exporte. Le dépôt ne contient donc pas le plugin, et les versions ordinateur, web et téléphone ne changent pas. L'APK est signé avec la clé de débogage du dépôt (`tools/quest/debug.keystore`), ce qui suffit pour une installation directe mais pas pour le Meta Store.

## Comment ça marche

- Sur PC, `VrLaunch` relance le jeu avec `--xr-mode on --rendering-method mobile -- --vr` : OpenXR ne s'allume qu'au démarrage du moteur, et un lancement ordinaire ne le charge donc jamais. `boot.gd` ouvre alors `VrGame`, ou `VrNoHeadset` si aucun casque ne répond. `VrMode.tethered` coupe les économies faites pour la puce du Quest. Le rendu est Vulkan « mobile » et non Forward+ : sur un vrai casque, la passe de profondeur de Forward+ ne coïncide pas avec le dessin en stéréo et troue les objets éclairés (le rendu logiciel de la CI ne le montre pas).
- `openxr_action_map.tres` relie les manettes (Quest, Pico, Index, Vive, WMR, HP Reverb) aux actions du jeu ; il se refait avec `tools/make_action_map.gd`.
- `src/vr/vr_game.tscn` est la scène principale de l'APK (et celle qu'ouvre `boot` sur PC). Elle lance le jeu normal dans un écran virtuel (`VrDisplay`) qui partage le même monde 3D ; l'interface s'affiche sur des écrans flottants (`VrScreen`).
- Lisibilité, le point faible d'un Quest seul : l'image du jeu y a moins de points que ses dalles, et ses bords sont floutés pour soulager la puce. Le PC, les menus et la montre n'y passent donc pas : `VrGlass` les confie au casque (couche OpenXR), qui les affiche au pixel près derrière l'image, et `VrScreen` y découpe une fenêtre pour que les mains restent devant. Sans casque capable, ou relié à un ordinateur, l'écran se dessine dans la scène comme avant. En plus : écran virtuel de 1120 × 630 (une petite ligne fait au moins 1,1° de haut ; `tests/vr/test_vr_reading.gd` le vérifie, et que chaque appli tient en largeur), image du jeu 1,2 fois plus fine, netteté ajoutée par le casque, et plus aucun flou des bords tant qu'on lit.
- `VrRig` porte le casque et les mains, et fait suivre le corps du joueur. `VrHandPose` lit les 26 articulations des doigts, ou les déduit de la manette.
- `src/vr/bench/` branche les mains sur l'établi, `src/vr/move/` le déplacement (`VrLocomotion`, et `VrHandTravel` pour le joystick invisible des mains nues) et la voiture, `src/vr/ui/` les écrans, la montre et le clavier.
- `VrSocial` lit ce que les mains font aux gens (`VrHandSign`, `VrWave`, contacts) et le dit au `Reactive` de la personne ou du robot, qui répond selon `data/reactions.json` : plusieurs étapes par geste, répliques, animation, cascade, et geste rendu du bras gauche (`PersonGesture`).
- `VrMode.active` signale la VR au reste du jeu, et `VrMode.comfort` donne ses réglages au menu pause ; c'est tout ce qu'il en sait.
- `VrComfort` contient les réglages du casque (`VrComfortStore` les enregistre, `VrComfortPanel` les affiche dans le menu pause), `VrVignette` dessine l'anti-nausée.
- `VrDetail` masque plus tôt les petits objets, et encore plus tôt quand on conduit. Pas d'ombres en temps réel ni de halo dans le casque : `VrShadows` pose une tache douce sous chaque chose qui touche le sol, en deux appels de dessin.
- Tests : `tests/vr/`, avec un faux casque (`FakeHeadset`) qui joue de vraies séquences, dont le montage complet d'un PC à deux mains.
