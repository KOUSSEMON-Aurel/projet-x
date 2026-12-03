# AGENTS.md — Projet X (Godot 4.7 · Voie A · V3)

Instructions canoniques pour tout agent IA travaillant sur ce dépôt.

## 1. Vision et référence produit
- Lire d'abord `docs/DIRECTIVES_ANTIGRAVITY_GODOT4_V3.md` et `docs/projet_x_document_de_conception_v2_bible_compl_te.md`.
- **Projet Godot actif** : `godot-projet-x/` (ancien prototype Phaser archivé sur `proto/v2-eveil-algebre` et `archive/v1-cathedral` — ne plus y toucher).
- **Direction artistique (Voie A + 1C)** : Zéro dessin de héros/mobs/boss/plateformes via `_draw()`. Assets HD générés via Blender 5.3.0 headless + STIX Two Math + post-traitement Python strict (`#07090F`, `#F2F5FA`, `#E6C67A`).
- **Glyphes nus** : Aucune boîte, cadre ou octogone autour des symboles mathématiques.

## 2. Stack technique verrouillée
- **Moteur** : **Godot 4.7.2-stable** (`Forward Plus` + `viewport/hdr_2d=true`, `1280x720`).
- **Assets** : **Blender 5.3.0 headless Python** (`godot-projet-x/tools/generate_assets_blender.py`) + **Python Pillow/NumPy** (`postprocess_assets.py`).
- **Pilotage éditeur** : **Godot MCP Toolkit (`v1.1.2`)** dans `godot-projet-x/addons/godot_mcp_toolkit/`.
- **Binaire local** : `/home/aurel/.local/bin/godot`.
