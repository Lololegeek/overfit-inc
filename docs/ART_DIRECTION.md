# Direction artistique et pipeline 3D

## Style

**Semi-réaliste propre**, dans l'esprit de Big Ambitions et des jeux « server simulator » : des objets crédibles aux proportions réelles et aux matériaux PBR, mais une scène lisible et chaleureuse, pas du photoréalisme froid.

- **Matériaux** : PBR (albedo, rugosité, normales). Peu de saleté, surfaces nettes. Métal brossé et plastique mat pour le matériel informatique, bois et tissu pour le mobilier.
- **Couleurs** : base neutre (gris chauds, bois clair, noir mat du matériel) avec des accents lumineux qui portent l'information de jeu : LED de serveurs (vert = OK, orange = chargé, rouge = panne), écrans allumés.
- **Lumière** : éclairage chaud intérieur (lampes 3000 K) contre la lumière froide des écrans et des LED. Un environnement HDRI doux pour les reflets.
- **Cohérence** : toutes les sources partagent la même échelle (1 unité = 1 mètre), la même densité de texture et le même niveau de détail. On évite de mélanger low-poly cartoon et PBR réaliste dans une même pièce.
- **À éviter** : objets générés déformés, proportions fausses, textures étirées, mélange de styles.

## Sources d'assets

| Source | Usage | Licence | Crédit |
|---|---|---|---|
| Poly Haven | Mobilier, déco, textures, HDRI | CC0 | Facultatif, mais listé dans `CREDITS.md` |
| Sketchfab | Objets spécifiques introuvables ailleurs | Variable (CC-BY souvent) | Obligatoire si CC-BY |
| Poly Pizza | Petits objets d'appoint si le style colle | CC0 ou CC-BY | Obligatoire si CC-BY |
| Modélisé dans Blender | Matériel signature du jeu : racks, serveurs, GPU, PC | Projet | — |

Chaque asset importé est listé dans `docs/CREDITS.md` (source, auteur, licence, lien) dans le même commit que l'asset.

## Pipeline Blender → Godot

- **Format** : `.glb` (glTF binaire), textures embarquées, un fichier par objet ou ensemble cohérent.
- **Échelle** : 1 unité = 1 m, origine au sol et au centre de l'emprise, face avant vers -Y dans Blender (+Z dans Godot après conversion).
- **Textures** : 1k par défaut, 2k seulement pour les objets vus de près (bureau, PC). Le build web doit rester léger.
- **Import des textures** : les images extraites des `.glb` sont importées en « Lossy » (WebP, qualité 0.8) avec la détection 3D coupée. En « Lossless », elles pesaient 170 Mo dans le build web. Les textures de surface de `assets/textures/` restent en compression VRAM.
- **Budget** : moins de 20 000 triangles par meuble, moins de 50 000 par objet « héros » (rack détaillé), pour tenir 60 FPS sur RX 6600 en rendu Compatibility.
- **Arborescence** : `assets/models/<catégorie>/<nom>.glb`, par exemple `assets/models/hardware/server_rack_42u.glb`.
- **Nommage** : `snake_case` anglais pour les fichiers, noms d'objets explicites dans Blender.
- **Scènes Godot** : chaque modèle est enveloppé dans une scène `.tscn` réutilisable dans `src/world3d/props/` (collisions et matériaux d'émission ajustés là), puis placé dans les pièces.

## Atelier Blender (`art/blender/studio/`)

- **Un script par famille** (`make_office.py`, `make_street.py`, `make_hardware.py`...) ; chaque modèle est une fonction décorée `@model("dossier")`. `python art/blender/studio/build.py [noms]` les construit en parallèle avec le module `bpy`.
- **Réalisme d'abord** : un scan CC0 quand il existe (`m.scan(...)`), sinon une forme aux dimensions réelles, arêtes biseautées, petites vis et joints.
- **Matières partagées** : un `.glb` ne porte que des noms (`OF_oak`, `OF_metal`, `Paint_fabric`...). `PropMaterials` pose en jeu les vraies matières PBR (`assets/textures/props/`), chargées une seule fois. `Paint_*` prend la teinte du placement.
- **Couleurs aux sommets** : couleur de la pièce × ombre de contact (occlusion calculée par lancer de rayons). UV en mètres : le grain garde la même taille partout.
- Les modèles instanciés tels quels (garage, baie) sont habillés par `PropMaterials.dress()`.
