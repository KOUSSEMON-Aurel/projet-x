# Roadmap V1 — Projet X

Feuille de route structurée en **4 jalons stricts**. On ne passe au jalon suivant qu'une fois le jalon courant jouable, lisible et validé par les tests unitaires.

---

## Jalon A — Fondations Gameplay, Contrôles, Combat & Progression Metroidvania
- [x] **Touche de pouvoir contextuelle unique** (`E` / `F` / manette `Y`/`L1` / bouton tactile `✦`) avec détection de la cible la plus proche et indicateur diégétique (ou cadenas si verrouillé)
- [x] **Déplacements avancés** : Dash (`Shift` / `L` / `B`/`R1` / `⚡`) avec *i-frames* + *wall-slide* + *wall-jump*
- [x] **Système de combat** : 5 PV pour X, invulnérabilité + *knockback*, attaque mêlée 4 directions, *pogo bounce* vers le bas, *hitstop*, télégraphie des charges de boss
- [x] **Boucle Metroidvania** : X démarre sans pouvoir (`unlockedAbilities: []`), déblocage via **Stèles de Règle**, **Autels de sauvegarde**, **portes bidirectionnelles**, **mini-carte (`M`)** et **écran titre** (*Continuer / Nouvelle partie*)
- [x] **Correction HUD** : barre de vie de X et barre de vie du boss fixées à l'écran (`scrollFactor(0)`), suppression du bandeau de touches permanent

## Jalon B — Direction Artistique *Hollow Knight × Dead Cells × Animation vs. Math* (`Phaser 4 WebGL 960×540`)
- [x] **Vrais assets illustrés peints** (`public/assets/game/`) : cathédrale souterraine, pierre sculptée sans couture, héros `X` (silhouette d'encre & cristal), `Miroir`, `Sentinelle` et `Boss Le Miroir`
- [x] **Normal Maps Sobel & Éclairage dynamique 2D Phaser 4** (`tools/assets/process_art.py`, `this.lights.enable()`, `setLighting(true)`, `setSelfShadow(true)`, torches chaudes vacillantes, lumière portée par X et lumière de boss)
- [x] **Atmosphère & profondeur** : résolution `960×540` double caméra, voûtes/plafonds sculptés, *god rays* volumétriques, brume basse, premier plan sombre (*Hollow Knight*), Bloom & Vignette WebGL
- [x] **Vie *Animation vs. Math*** : écharpe physique Verlet à 10 nœuds, croissants d'épée calligraphiques 4 directions, *squash & stretch*, fantômes de Dash/Symétrie et lignes de construction géométriques du Miroir

## Jalon C — Vitrine Zone 1 « Ruines géométriques » à niveau de qualité final
- [x] Périmètre focalisé sur **L'Origine + 6 salles Ruines géométriques + Boss Le Miroir + Fin de Vitrine** (zones 2–4 conservées pour le Jalon D)
- [ ] Équilibrage fin & validation manuelle clavier / manette / mobile avant d'étendre aux zones 2–4

## Jalon D — Zones 2, 3, 4 & Fin V1
- [ ] **Forêt des suites** : plateformes en suite logique + Stèle Translation + Gardien de la Suite télégraphié
- [ ] **Cavernes des probabilités** : Stèle Lecture des chances + vrais dés à faces affichées (`1..6`) + Croupier lisible
- [ ] **Cité des fonctions** : Stèle Échelle + surf fluide sur courbes + Grand Graphe qui transforme dynamiquement le sol
- [ ] **L'Origine** (Hub en quadrants) & **Fin V1** complète
