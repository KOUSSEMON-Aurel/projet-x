# Architecture technique — Projet X

## Principes directeurs
1. **Séparation `core/` vs `game/`** :
   - `src/core/` ne dépend ni de Phaser, ni du navigateur. Il contient les modèles mathématiques, le contrôleur de déplacement sur segments/courbes, les capacités (ex. Symétrie) et le validateur de salles.
   - `src/game/` adapte cet état à Phaser 4 (rendu géométrique/procédural, caméra, particules, son, contrôles clavier/manette/tactile).
2. **Contrôleur de personnage sur segments et courbes** :
   - Les plateformes et sols sont représentés par des segments linéaires ou échantillonnés depuis des fonctions mathématiques (droites, paraboles, sinusoïdes).
   - Le contrôleur gère gravité, déplacement horizontal, suivi de pente, *coyote time* et *jump buffering* de façon déterministe.
3. **Salles en JSON + validateur anti-softlock** :
   - Chaque salle déclare ses plateformes, axes/objets mathématiques, points d'apparition, sorties et capacités requises.
   - Un test Vitest vérifie automatiquement que chaque salle est joignable et traversable sans blocage.
4. **Hors-ligne d'abord (Neon différé)** :
   - Toutes les sauvegardes passent par une interface `SaveStore` locale (`localStorage` / `IndexedDB`).
   - En Phase 3+, une API serverless pourra synchroniser ce `SaveStore` vers Neon PostgreSQL sans jamais exposer de connexion DB dans le client.
