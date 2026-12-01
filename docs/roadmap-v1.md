# Roadmap V1 — Projet X

Feuille de route structurée en **4 jalons stricts** — **V1 complète et validée**.

---

## Jalon A — Fondations Gameplay, Contrôles, Combat & Progression Metroidvania
- [x] **Touche de pouvoir contextuelle unique** (`E` / `F` / manette `Y`/`L1` / bouton tactile `✦`) avec détection de la cible la plus proche et glyphe losange flottant purement diégétique (sans boîte de texte)
- [x] **Déplacements avancés & Game Feel** : *apex hang-time* (gravité réduite et contrôle aérien accru au sommet du saut), *ceiling corner correction* (`4px`), Dash (`Shift` / `L` / `B`/`R1` / `⚡`) avec *i-frames*, *wall-slide*, *wall-jump*, *coyote time* & *jump buffering*
- [x] **Système de combat agressif** : 5 PV pour X, cadence mêlée nerveuse (`0.2s`), attaque 4 directions, *pogo bounce* vers le bas, *hitstop*, **Médaillon d'Axiome** (tous les 4 coups portés restaurent 1 PV si blessé), ondes de choc des boss
- [x] **Boucle Metroidvania** : X démarre sans pouvoir (`unlockedAbilities: []`), déblocage via **Stèles sculptées**, **Autels de sauvegarde**, **portes gothiques bidirectionnelles**, **carte du monde colorée par zone (`M`)** et **écran titre lumineux** (*Continuer / Nouvelle Équation / Commandes & Règles*)

## Jalon B — Direction Artistique *Hollow Knight × Dead Cells × Animation vs. Math* (`Phaser 4 WebGL 960×540`)
- [x] **12 Assets illustrés peints + Normal Maps Sobel (`*_n.png`)** (`public/assets/game/`) : cathédrale souterraine lumineuse, pierre sculptée sans couture, arches gothiques (`portal-arch`), stèles runiques (`stele-obelisk`), sanctuaires (`altar-shrine`), héros `X`, `Miroir`, `Sentinelle` et les **4 Gardiens de Zone** (`boss-mirror`, `boss-sequence`, `boss-croupier`, `boss-graph`)
- [x] **Éclairage dynamique 2D Phaser 4 propre (zéro artefact ovale)** : fond cathédrale non assombri par la lumière locale, brume linéaire continue sans cercles radiaux, suppression du vignettage en tunnel ovale, Bloom WebGL équilibré
- [x] **Interface & Guidage 100 % diégétiques** : médaillon d'Axiome + éclats de vie en cristal + gemmes de lois débloquées, cartes de titre de zone à la *Hollow Knight*, bannières calligraphiques d'éveil, 4 sceaux de Gardiens au Zénith de l'Origine

## Jalon C — Zone 1 « Ruines géométriques »
- [x] **6 salles interconnectées** (`room-01` à `room-06`) : seuils étagés, symétrie verticale et horizontale, ponts paraboliques/sinusoïdaux, monolithes de rotation et **Boss Le Miroir**

## Jalon D — Sanctuaire de l'Origine, Zones 2–4 & Révélation V1
- [x] **Sanctuaire de l'Origine (`hub-origin`, `880×380`)** : hub multi-niveaux à 4 ailes verrouillées physiquement par les lois mathématiques (Symétrie à l'Est, Rotation au Nord-Ouest, Translation au Nord-Est, 4 Sceaux de Gardiens au Zénith)
- [x] **Forêt des suites (`seq-01`, `seq-02`)** : monolithes de Translation + **Gardien de la Suite** aux glissades de Fibonacci fluides (`1, 1, 2, 3`)
- [x] **Cavernes des probabilités (`prob-01`, `prob-02`)** : Stèle Lecture des Chances + dés affichant leurs vraies faces (`1..6`) + **Le Croupier des Lois**
- [x] **Cité des fonctions (`func-01`, `func-02`)** : Stèle Homothétie + surf sur courbes + **Le Grand Graphe** qui déforme dynamiquement le sol sinusoïdal/parabolique de l'arène selon sa phase
- [x] **La Révélation (`end-revelation`)** : salle finale V1 déverrouillée une fois les 4 Sceaux réunis
