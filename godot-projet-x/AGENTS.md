# AGENTS.md — Mode Labo Slice 02 (Projet X — Entité Astrolabe & Vide Mathématique)

## Objectif
On construit la **tranche jouable isolée de qualité commerciale** sur la branche `labo-validation` (`res://labo/Labo_Slice02.tscn`) dans un **vrai Vide Mathématique pur `#030408` esprit *Animation vs. Math*** autour de **L'Entité Astrolabe** (`Skeleton2D` + `Bone2D` à animation procédurale élastique IK 2-os fidèle à `res://labo/assets/ref_hero_astrolabe.png`), d'un axe numérique vivant simulé comme une corde tendue, de purs segments mathématiques flottants, d'une anomalie *Cercle-Faucheur* diégétique et d'un design sonore ultra-sec et tactile en `.ogg` 48 kHz.

## Règles Strictes (non négociables)
1. **Zéro héritage systèmes V1, zéro sprite humain & zéro décor « temple / boîtes / colonnes » :** interdiction d'importer les anciens scripts V1, mais aussi interdiction de poser des piliers, murs, corniches/boîtes noires, câbles ou PNG de colonnes/brume. Tout vit dans `res://labo/`.
2. **Qualité visuelle vectorielle & animation procédurale élastique (*Animation vs. Math*) :**
   - Héros **L'Entité Astrolabe** (`~88 px`, `res://labo/hero/AstrolabeHeroRig.tscn`) animé procéduralement par la physique réelle : IK 2-os sur les jambes calé sur la distance parcourue (zéro *moonwalk*), dérapage/demi-tour nerveux (`skid`), colonne Bézier souple, ressorts amortis (*spring-damper*) + *follow-through* sur les bras et la tête Astrolabe épurée (2 anneaux brisés + 4 traits cardinaux + point doré central), et *smear arcs* rapides (`0.08 s`).
   - Vide noir pur `#030408` : sol en droite numérique blanche simulée comme une corde élastique vibrante avec graduations locales fondues autour du héros, plateformes en purs segments mathématiques flottants (`[a, b]` sans boîte ni câble, `>= 205 px` libres), double-saut vectoriel (`^`), et espace de coordonnées infini subtil au grand dézoom `0.44×`.
3. **0 Lag / >= 350 FPS sans VSync obligatoire :**
   - Renderer `gl_compatibility`, `viewport/hdr_2d = false`, `CPUParticles2D` uniquement, `physics_interpolation = true`, batching `draw_multiline_colors` zéro-allocation.
   - Audio sec et tactile pré-rendu en `.ogg` 48 kHz (`0 %` de coût synthèse CPU en jeu).
   - Hitstop (`0.055 s`) et ralenti tactique (`0.18×`, max `1.50 s`) **strictement locaux** (zéro `Engine.time_scale` global).
4. **Tests techniques uniquement (zéro bot de fun) :** vérifications non-headless réelles (`DISPLAY=:0`, 15 s) mesurant `>= 350 FPS` sans VSync, `P99 <= 8.0 ms`, aucun spike post-warmup `> 16.6 ms`, `0` erreur/warning console, `0` fuite `ObjectDB`.
5. **Pause humaine obligatoire :** dès que la tranche tourne proprement, donne la commande de lancement, pousse sur GitHub (`labo-validation`, zéro synchro Drive, zéro accumulation média) et **arrête-toi complètement** en attendant le verdict humain.

## Stack active (Branche `labo-validation`)
- **Moteur** : **Godot 4.7.2-stable** (`gl_compatibility`, `viewport/hdr_2d = false`, `antialiased` vectoriel batché, `physics_interpolation = true`, `1280×720`).
- **Binaire local** : `/home/aurel/.local/bin/godot`.
