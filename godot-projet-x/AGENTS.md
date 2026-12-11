# AGENTS.md — Mode Labo Slice 02 (Projet X — Entité Astrolabe)

## Objectif
On construit la **tranche jouable isolée de qualité commerciale** sur la branche `labo-validation` (`res://labo/Labo_Slice02.tscn`) autour du design définitif du héros : **L'Entité Astrolabe** (`Skeleton2D` + `Bone2D` vectoriel/procédural fidèle à `res://labo/assets/ref_hero_astrolabe.png`), des monolithes d'obsidienne ultra-épurés, une anomalie *Cercle-Faucheur* cohérente et une bande-son mathématique sèche pré-rendue en `.ogg`.

## Règles Strictes (non négociables)
1. **Zéro héritage systèmes V1 & zéro héritage visuel humain :** interdiction d'importer les anciens scripts de salles, boss, Carnet, `SaveManager`, décors gothiques, bots V1, ancien piano V1 ou anciens sprites/strips humains du héros. Tout vit proprement dans `res://labo/`.
2. **Qualité visuelle vectorielle/optique commerciale obligatoire :**
   - Héros **L'Entité Astrolabe** sur un vrai rig `Skeleton2D` + `Bone2D` (`res://labo/hero/AstrolabeHeroRig.tscn`), rendu vectoriel/procédural net à tous les zooms (tirets blancs variés sur courbes fluides + échos bleu-ardoise `#5C7394` + 4 points dorés `#F2D29B` aux extrémités + micro-arcs de graduation dynamiques aux articulations + tête Astrolabe optique à anneaux brisés). Zéro torse plein, zéro main, zéro pied, zéro contour humain.
   - Monolithes d'obsidienne ultra-épurés `#06080E` (zéro règle d'écolier répétitive), brume douce, halos additifs pré-rendus (`Sprite2D`), anomalie *Cercle-Faucheur* à intégrité diégétique intégrée dans ses anneaux brisés (zéro barre de vie UI flottante).
3. **0 Lag / 0 Stutter obligatoire :**
   - Renderer léger `gl_compatibility`, `viewport/hdr_2d = false` (aucun `WorldEnvironment` HDR Glow coûteux plein écran).
   - `CPUParticles2D` uniquement (zéro `GPUParticles2D`).
   - `physics/common/physics_interpolation = true`.
   - Audio pré-rendu une fois en `.ogg` 48 kHz (`0 %` de coût synthèse CPU en jeu).
   - Hitstop (`0.055 s`) et ralenti tactique (`0.18×`, max `1.50 s`) **strictement locaux** sur les entités concernées (interdiction absolue de modifier `Engine.time_scale` globalement).
4. **Tests techniques uniquement (zéro bot de fun) :** vérifications non-headless réelles (`DISPLAY=:0`, 15 s) mesurant uniquement `P99 <= 16.6 ms` (sans VSync), aucun spike post-warmup `> 33 ms`, `0` erreur console, `0` fuite `ObjectDB`.
5. **Pause humaine obligatoire :** dès que la tranche tourne proprement, donne la commande de lancement, pousse sur GitHub (branche `labo-validation`, zéro synchro Drive, zéro accumulation média) et **arrête-toi complètement** en attendant le verdict humain.

## Stack active (Branche `labo-validation`)
- **Moteur** : **Godot 4.7.2-stable** (`gl_compatibility`, `viewport/hdr_2d = false`, `antialiased` vectoriel, `physics_interpolation = true`, `1280×720`).
- **Binaire local** : `/home/aurel/.local/bin/godot`.
