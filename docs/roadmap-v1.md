# Roadmap V1 — Projet X

Feuille de route structurée en **4 jalons stricts**. On ne passe au jalon suivant qu'une fois le jalon courant jouable, lisible et validé par les tests unitaires.

---

## Jalon A — Fondations Gameplay, Contrôles, Combat & Progression Metroidvania
- [x] **Touche de pouvoir contextuelle unique** (`E` / `F` / manette `Y`/`L1` / bouton tactile `✦`) avec détection de la cible la plus proche et indicateur diégétique (ou cadenas si verrouillé)
- [x] **Déplacements avancés** : Dash (`Shift` / `L` / `B`/`R1` / `⚡`) avec *i-frames* + *wall-slide* + *wall-jump*
- [x] **Système de combat** : 5 PV pour X, invulnérabilité + *knockback*, attaque mêlée 4 directions, *pogo bounce* vers le bas, *hitstop*, télégraphie des charges de boss
- [x] **Boucle Metroidvania** : X démarre sans pouvoir (`unlockedAbilities: []`), déblocage via **Stèles de Règle**, **Autels de sauvegarde**, **portes bidirectionnelles**, **mini-carte (`M`)** et **écran titre** (*Continuer / Nouvelle partie*)
- [x] **Correction HUD** : barre de vie de X et barre de vie du boss fixées à l'écran (`scrollFactor(0)`), suppression du bandeau de touches permanent

## Jalon B — Direction Artistique Hybride (`Blender 3D→Pixel` + `Phaser 4 WebGL 960×540`)
- [x] Pipeline **Blender 5.3.0** (`tools/blender/render_sprites.py`) : spritesheets 3D pré-rendues façon *Dead Cells* pour `X`, `Miroir`, `Sentinelle` et `Boss Le Miroir`
- [x] Passage à une résolution nette (`960×540`) avec double caméra (`mainCam` zoom 2 + `hudCam` HD)
- [x] Rendu riche Phaser 4 (Bloom & Vignette WebGL, textures de ruines ciselées, parallaxe 3 couches, particules d'action et d'ambiance)
- [x] Héros `X` animé et évolutif visuellement à chaque capacité acquise (anneau Symétrie, cadre orbital Rotation)

## Jalon C — Vitrine Zone 1 « Ruines géométriques » à niveau de qualité final
- [x] Périmètre focalisé sur **L'Origine + 6 salles Ruines géométriques + Boss Le Miroir + Fin de Vitrine** (zones 2–4 conservées pour le Jalon D)
- [ ] Équilibrage fin & validation manuelle clavier / manette / mobile avant d'étendre aux zones 2–4

## Jalon D — Zones 2, 3, 4 & Fin V1
- [ ] **Forêt des suites** : plateformes en suite logique + Stèle Translation + Gardien de la Suite télégraphié
- [ ] **Cavernes des probabilités** : Stèle Lecture des chances + vrais dés à faces affichées (`1..6`) + Croupier lisible
- [ ] **Cité des fonctions** : Stèle Échelle + surf fluide sur courbes + Grand Graphe qui transforme dynamiquement le sol
- [ ] **L'Origine** (Hub en quadrants) & **Fin V1** complète
