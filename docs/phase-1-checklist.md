# Checklist — Phase 1 (Prototype technique & boîtes grises)

Objectif : valider le *game feel*, les collisions sur courbes, la capacité **Symétrie**, et les performances (60 FPS PC & téléphone) avant d'ajouter du contenu.

## Étapes
- [x] Initialisation `Phaser 4 + TypeScript + Vite + Vitest` + Git
- [x] Couche d'entrées unifiée (clavier + manette + boutons tactiles)
- [x] Contrôleur de joueur 2D dans `src/core/` (marche, saut variable, *coyote time*, *jump buffering*)
- [x] Support des segments/courbes de test dans le contrôleur (validation du point sensible Phaser)
- [x] Capacité **Symétrie** (téléportation par rapport à un axe visible + règles pures testées sous Vitest)
- [x] 3 à 5 salles de test en JSON + validateur automatique d'accessibilité
- [x] Mode debug (affichage hitbox, vecteurs, FPS)
- [ ] Test manuel sur PC et vrai téléphone (60 FPS, lisibilité de la règle sans texte)
