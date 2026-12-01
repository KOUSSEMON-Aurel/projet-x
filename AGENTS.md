# AGENTS.md — Projet X

Instructions canoniques pour tout agent IA travaillant sur ce dépôt.

## 1. Vision et référence produit
- Lire d'abord `Projet X — Document de conception (v0.1).md` (qui contient la v0.2 à jour).
- **Genre** : Metroidvania mathématique (exploration à la *Hollow Knight*, pièges logiques à la *Level Devil*, 100 % intuitif sur le chemin principal, zéro calcul mental imposé).
- **Héros** : `X` (l'Inconnue), silhouette géométrique évolutive.
- **Visuel de départ** : géométrique / procédural généré par code (pas d'assets lourds en Phase 1).

## 2. Stack technique verrouillée
- **Moteur** : Phaser 4 (`phaser@^4.2.1`) — **attention** : ne jamais supposer qu'une API Phaser 3 est identique en Phaser 4. Toujours vérifier les types TypeScript dans `node_modules/phaser/types` ou les skills officiels dans `node_modules/phaser/skills/` avant d'écrire du code de rendu.
- **Langage & build** : TypeScript (strict) + Vite.
- **Tests** : Vitest (`npm test`).
- **Base de données** : aucune en Phase 1–2. Sauvegarde 100 % locale (`localStorage` / `IndexedDB`). Neon (PostgreSQL) viendra plus tard derrière une API serverless dédiée, jamais en accès direct depuis le client.

## 3. Architecture stricte (à respecter absolument)
```
src/
  core/        # Logique pure TypeScript (maths, contrôleur sur segments/courbes, capacités, schéma & validateur de salles)
               # INTERDIT d'importer `phaser` ou le DOM ici. Tout doit être testable sous Vitest.
  game/        # Scènes Phaser 4, rendu géométrique/procédural, caméra, audio, couche d'entrées unifiée
  data/        # Salles et contenus en JSON (validés automatiquement)
tests/         # Tests Vitest (unitaires pour core/ + validation automatique des salles JSON)
```

### Règles d'ingénierie
1. **Zéro logique métier dans Phaser** : les scènes Phaser lisent l'état calculé par `src/core/` et l'affichent.
2. **Contrôleur sur segments/courbes** : ne pas utiliser Arcade Physics pour les collisions de terrain du joueur ; utiliser notre contrôleur 2D custom dans `src/core/physics/` pour gérer à la fois les rectangles, pentes et courbes (paraboles, sinus).
3. **Entrées unifiées** : toute action joueur passe par une abstraction d'entrée (`left`, `right`, `jump`, `ability`, `dash`) alimentée par clavier, manette et boutons tactiles. Toujours inclure *coyote time* et *jump buffering*.
4. **Salles en JSON + validateur** : toute salle ajoutée dans `src/data/rooms/` doit passer le validateur automatique (accessibilité avec les capacités requises, sorties reliées, aucun softlock).
5. **Petites étapes vérifiables** : après chaque modification, exécuter `npm test` et `npm run build` (ou `npx tsc --noEmit`). Ne pas laisser d'erreurs TypeScript.
6. **Ne rien casser** : ne pas modifier les fichiers de configuration ou la structure de `src/core/` sans raison explicite ; privilégier des fonctions pures et petites.
