# Projet X

Metroidvania mathématique Web/PWA construit avec **Phaser 4**, **TypeScript**, **Vite** et **Vitest**.

## Documents clés
- [Document de conception (v0.2)](./Projet%20X%20—%20Document%20de%20conception%20(v0.1).md)
- [Consignes agents IA](./AGENTS.md)
- [Architecture technique](./docs/architecture.md)
- [Roadmap V1 (Jalons A → D)](./docs/roadmap-v1.md)
- [Checklist Phase 1](./docs/phase-1-checklist.md)

## Contrôles unifiés (Clavier / Manette / Tactile)
- **Déplacement** : `← →` / `Q D` / `A D` (Stick gauche / D-Pad)
- **Visée haut / bas** : `↑ ↓` / `Z S` / `W S`
- **Saut** : `Espace` / `K` / `↑` (`A` manette)
- **Dash** : `Shift` / `L` (`B` ou `R1` manette)
- **Pouvoir contextuel unique** : `E` / `F` (`Y` ou `L1` manette) — agit sur l'objet mathématique ciblé à proximité
- **Attaque mêlée (4 directions)** : `X` / `J` / `Entrée` (`X` manette)
- **Carnet / Mini-carte / Menu / Debug** : `C` / `I` / `Tab` (Carnet), `M` (Mini-carte), `Échap` (Menu), `F3` (Debug)

## Commandes
- `npm install` : installer les dépendances
- `npm run dev` : lancer le serveur de développement local (PC & test mobile sur le réseau local avec `--host`)
- `npm test` : exécuter les tests Vitest (logique `core/` + validation des salles)
- `npm run build` : vérifier TypeScript et construire le bundle de production (`dist/`)
