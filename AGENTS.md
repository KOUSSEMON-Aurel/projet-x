# AGENTS.md — Projet X (Godot 4.7)

Instructions canoniques pour tout agent IA travaillant sur ce dépôt.

## 1. Vision et référence produit
- Lire d'abord `docs/GDD_V2_PROJET_X.md` et `Projet X — Document de conception (v0.1).md`.
- **Genre** : Metroidvania mathématique (*Hollow Knight* × *Animation vs. Math* × *Level Devil*).
- **Héros** : `X` (l'Inconnue), silhouette d'encre souple à noyau losange vide.
- **Direction artistique** : Fond `#07090F`, premier plan vectoriel/procédural blanc craie net, parallaxe géométrique discrète, maximum 2 couleurs actives.

## 2. Stack technique verrouillée
- **Moteur** : **Godot 4.7.2-stable** (GDScript typé, `GL Compatibility` ou `Forward+`).
- **Pilotage éditeur** : **Godot MCP Toolkit (`v1.1.2`)** activé dans `addons/godot_mcp_toolkit/` et connecté via `@npgamedev/godot-mcp-server`.
- **Binaire local** : `/home/aurel/.local/bin/godot`.

## 3. Architecture recommandée
```
scenes/      # Scènes .tscn (Main, Joueur, Salles, Ennemis, Boss, UI)
scripts/
  core/      # Logique métier pure GDScript (sans dépendance UI, testable en headless)
  entities/  # Contrôleurs CharacterBody2D, mobs équations, boss
  render/    # Rendu procédural (_draw, Line2D, shaders, particules)
  ui/        # HUD minimaliste, Carnet de Terrain
data/        # Ressources .tres / JSON de salles et propriétés
tests/       # Tests automatisés (headless / MCP playtest)
addons/      # Plugins éditeur (godot_mcp_toolkit)
```

### Règles d'ingénierie
1. Privilégier le pilotage via les outils MCP `godot-mcp-toolkit` dès que l'éditeur Godot est ouvert sur le projet.
2. Toujours garder le GDScript strictement typé (`-> void`, types explicites) et vérifier les erreurs avec `godot --headless --quit` ou les diagnostics MCP.
3. Sauvegarder et commiter régulièrement sur Git avant de grosses refontes de scènes.
