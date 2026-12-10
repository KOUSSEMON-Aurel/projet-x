# AGENTS.md — Mode Labo Slice 01 (Projet X)

## Objectif
On construit une **tranche jouable isolée de qualité visuelle commerciale** sur la branche `labo-validation` (`res://labo/Labo_Slice01.tscn`) pour valider en conditions réelles manette/clavier le rendu blueprint HD, le game feel 4 actions, l'audio réactif et le duel Pièce calme vs Mob actif.

## Règles Strictes (non négociables)
1. **Zéro héritage systèmes V1 :** interdiction d'importer les anciens scripts de salles, boss, Carnet, `SaveManager`, décors gothiques ou bots V1. Le travail vit dans `res://labo/` (architecture modulaire propre autorisée, sans limite artificielle à 3 scripts). Réutilisation autorisée uniquement pour les samples CC0 propres (`res://assets/audio/`) et les strips 2D Piste B comme matière source du héros blueprint.
2. **Qualité visuelle 2D commerciale obligatoire :** vraies spritesheets 2D HD (fidèles à `ref_hero_blueprint.jpg`), brume atmosphérique douce, vignettage, halos pré-rendus, dalles d'obsidienne texturées. Zéro marionnette en polygones/capsules codés, zéro barre plate de 2 px.
3. **0 Lag / 0 Stutter obligatoire :**
   - Renderer léger `gl_compatibility`, `viewport/hdr_2d = false` (aucun `WorldEnvironment` HDR Glow coûteux plein écran).
   - `CPUParticles2D` uniquement (zéro `GPUParticles2D`).
   - `physics/common/physics_interpolation = true`.
   - Hitstop et ralenti tactique **strictement locaux** sur les entités concernées (interdiction absolue de modifier `Engine.time_scale` globalement).
4. **Tests techniques uniquement (zéro bot de fun) :** vérifications non-headless réelles (`DISPLAY=:0`) mesurant uniquement `P99 <= 16,6 ms` (brut), aucun spike post-warmup `> 33 ms`, `0` erreur console, `0` fuite `ObjectDB`.
5. **Pause humaine obligatoire :** dès que la tranche tourne proprement, donne la commande de lancement, pousse sur GitHub (branche `labo-validation`, zéro synchro Drive, zéro accumulation média) et **arrête-toi complètement** en attendant le verdict humain.

## Stack active (Branche `labo-validation`)
- **Moteur** : **Godot 4.7.2-stable** (`gl_compatibility`, `viewport/hdr_2d = false`, `physics_interpolation = true`, `1280×720`).
- **Binaire local** : `/home/aurel/.local/bin/godot`.
