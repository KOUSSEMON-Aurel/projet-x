# Roadmap V1 — Projet X

Feuille de route structurée en **4 jalons stricts**. On ne passe au jalon suivant qu'une fois le jalon courant jouable, lisible et validé par les tests unitaires.

---

## Jalon A — Fondations Gameplay, Contrôles, Combat & Progression Metroidvania
- [x] **Touche de pouvoir contextuelle unique** (`E` / `F` / manette `Y`/`L1` / bouton tactile `✦`) avec détection de la cible la plus proche et indicateur diégétique (ou cadenas si verrouillé)
- [x] **Déplacements avancés** : Dash (`Shift` / `L` / `B`/`R1` / `⚡`) avec *i-frames* + *wall-slide* + *wall-jump*
- [x] **Système de combat** : 5 PV pour X, invulnérabilité + *knockback*, attaque mêlée 4 directions, *pogo bounce* vers le bas, *hitstop*, télégraphie des charges de boss
- [x] **Boucle Metroidvania** : X démarre sans pouvoir (`unlockedAbilities: []`), déblocage via **Stèles de Règle**, **Autels de sauvegarde**, **portes bidirectionnelles**, **mini-carte (`M`)** et **écran titre** (*Continuer / Nouvelle partie*)
- [x] **Correction HUD** : barre de vie de X et barre de vie du boss fixées à l'écran (`scrollFactor(0)`), suppression du bandeau de touches permanent

## Jalon B — Direction Artistique Procédurale & *Game Feel*
- [ ] Passage à une résolution nette (`960×540`)
- [ ] Rendu riche Phaser 4 (effets *Glow/Bloom* WebGL, particules de saut/dash/impact/portails, parallaxe géométrique)
- [ ] Palette et ambiance visuelle propres à chaque zone
- [ ] Héros `X` évolutif visuellement à chaque capacité acquise

## Jalon C — Zone 1 « Ruines géométriques » à niveau de qualité final
- [ ] 6 à 8 salles interconnectées avec retours en arrière et tutoriel invisible sans danger avant chaque piège
- [ ] Ennemis télégraphiés et boss **Le Miroir** complet et équilibré
- [ ] Validation manuelle clavier / manette / mobile avant d'étendre aux zones 2–4

## Jalon D — Zones 2, 3, 4 & Fin V1
- [ ] **Forêt des suites** : plateformes en suite logique + Stèle Translation + Gardien de la Suite télégraphié
- [ ] **Cavernes des probabilités** : Stèle Lecture des chances + vrais dés à faces affichées (`1..6`) + Croupier lisible
- [ ] **Cité des fonctions** : Stèle Échelle + surf fluide sur courbes + Grand Graphe qui transforme dynamiquement le sol
- [ ] **L'Origine** (Hub en quadrants) & **Fin V1** complète
