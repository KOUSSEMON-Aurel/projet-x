# AGENTS.md — Mode Labo de Validation (Projet X)

## Objectif
On ne code **pas** encore le jeu final. On construit une série de **mini-labos jetables et isolés** sur la branche `labo-validation` pour valider chaque sensation manette/clavier en main avant de bâtir la vraie architecture.

## 5 Règles Strictes (non négociables)
1. **Zéro héritage V1 :** interdiction d'importer ou réutiliser les anciens scripts de salles, de boss, de Carnet, de `SaveManager`, de décors gothiques ou d'anciens bots. Tout le travail vit dans un dossier propre `res://labo/`.
2. **1 Labo = 1 scène + 3 scripts max :** interdiction totale d'ajouter des menus, un inventaire, une carte, des dialogues, plusieurs salles ou des systèmes non demandés.
3. **0 Lag / 0 Stutter obligatoire :**
   - Renderer léger `gl_compatibility` (aucun `WorldEnvironment` HDR Glow coûteux plein écran).
   - `CPUParticles2D` uniquement (zéro `GPUParticles2D` en jeu = zéro micro-freeze de shader).
   - `physics/common/physics_interpolation = true` (toute la physique dans `_physics_process`).
   - Interdiction stricte de modifier `Engine.time_scale` globalement pour un hitstop.
4. **Tests techniques uniquement (zéro bot de fun) :** les vérifications automatiques ne testent QUE la stabilité et les performances réelles (non-headless) : `P99 <= 16,6 ms`, aucun spike post-warmup `> 33 ms`, `0` erreur console, `0` fuite `ObjectDB`. Jamais de bots pour « juger » ou équilibrer le gameplay.
5. **Pause humaine obligatoire :** dès que le Labo tourne proprement, donne la commande pour lancer la scène, pousse sur GitHub (branche `labo-validation`, aucune synchro Drive) et **arrête-toi complètement** en attendant le verdict humain.

## Stack active (Branche `labo-validation`)
- **Moteur** : **Godot 4.7.2-stable** (`gl_compatibility`, `viewport/hdr_2d = false`, `physics_interpolation = true`, `1280×720`).
- **Binaire local** : `/home/aurel/.local/bin/godot`.
