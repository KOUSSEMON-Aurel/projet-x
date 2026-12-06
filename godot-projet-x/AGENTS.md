# AGENTS.md — Lois Permanentes de Production (Projet X · Godot 4.7.2 · Voie A)

Toute modification du dépôt `godot-projet-x/` doit respecter sans exception les 5 lois permanentes ci-dessous (issues de `docs/DIRECTIVES_ANTIGRAVITY_V1_FEEL_ASSETS_PLAYTEST.md`).

---

## Loi 1 — Zéro Audio Synthétique Sinus
- Il est **strictement interdit** de synthétiser des bruitages de combat, d'impact ou des ambiances via des boucles `sin(TAU * f * t)`, `_synth_*` ou `_pack_pcm16` dans `audio/math_audio_engine.gd`.
- Tous les bruitages (`sfx/*.ogg`) et nappes musicales (`ambience/*.ogg`) doivent être de **vrais fichiers audio CC0 / libres** dans `res://assets/audio/`, post-traités via FFmpeg/Python (silence d'attaque `< 5 ms`, normalisation `-3 dBFS` SFX / `-18 LUFS` ambiances, filtre doux `> 6.5 kHz`, crossfade `0.5 s` sans clic sur les boucles).
- Chaque fichier doit être tracé (source, auteur, licence CC0) dans `res://assets/audio/LICENSES.md`.
- Le mixage passe obligatoirement par un `AudioBusLayout` (`res://default_bus_layout.tres`) avec 3 bus : `Master` (Limiter doux), `SFX` (Reverb cathédrale discrète 10–14 % wet) et `Ambience` (crossfade 1.2s entre domaines, ducking 0.45s sur victoire de boss).

## Loi 2 — Zéro Pantin Raide, Zéro `_draw()` & Héros `2B` en Spritesheets 2D (Piste B) + Particules Godot
- Interdiction absolue de dessiner le héros, les ennemis, les boss, les mécanismes ou les décors via `_draw()`, `draw_line()` ou `draw_rect()`.
- **Direction Héros verrouillée V1.2c (`2B` 100 % Piste B 2D + Touche A Particules Godot vs `2C` « État Résolu »)** :
  - **Abandon définitif du mannequin 3D Python Blender** (et zéro résidu 3D dans `res://assets/sprites/hero_sheet/` ou `hero/`, zéro Mixamo).
  - **INTERDICTION ABSOLUE sur le héros** : ZÉRO cape en tissu, ZÉRO capuche, ZÉRO épée physique, ZÉRO contour blanc artificiel uniforme de 1,5 px dans `slice_2b_piste_b.py` / `postprocess_pipeline.py`, ZÉRO ligne géométrique `2C` gravée dans les frames `2B`.
  - **Forme de base `2B` PUR (100 % Piste B 2D, 12 états / 26 frames)** : spritesheets 2D illustrées d'après `ref_hero_2b_pure.jpg` (noir mat profond, fines arêtes blanches naturelles, tête en losange blanc creux `◇`, arcs d'encre blanche portés nativement par les strips d'attaque sans doublon `SlashSmear`), extraites en `256×256` avec pivot pieds `(128, 224)` au sol, centre torse `(128, 117)` en l'air et validées par `tools/check_2b_overlay_full_kit.png`.
  - **Volutes vivantes temps réel en Godot (Touche A V1.2c)** : priorité aux gouttes/volutes `InkWispsParticles` (`GPUParticles2D`) + 2 rubans courts `Line2D` en S (`InkRibbonUpper`, `InkRibbonLower`, `-45 %` longueur, rétraction `< 0,12 s` à l'arrêt).
  - **Architecture bi-état** : `HeroSprite` (`AnimatedSprite2D`) expose `frames_2b_pure` et le slot `frames_2c_resolved` (`set_hero_form()`) prêt pour la transformation « État Résolu » (`ref_hero_2c_resolved.jpg`).
- Tout asset respecte le pipeline **Avant / Après** :
  - **Avant** : gabarits, pivots et budget de luminance `1C` (`#07090F`, `#F2F5FA`, `#E6C67A`, seuil HDR `1.15`) verrouillés dans `tools/asset_manifest.json`.
  - **Après** : décontamination alpha sans outline artificiel, recalage pivot `(128, 224)` / `(128, 117)`, superpositions de contrôle (`tools/check_2b_overlay_idle_run.png`, `tools/check_2b_overlay_full_kit.png`), planche d'audit (`tools/audit_sheet_v1_2.jpg` & `.png`), import Lossless + Linear Mipmap sur les sprites fins.

## Loi 3 — Invariants Non Négociables de Game Feel & Level Design
- **Input Buffering anti-hitstop** : aucun input (`jump`, `dash`, `attack`, `parry`, `impulse`, `construct`) ne peut être mangé pendant un hitstop (`Engine.time_scale = 0.03`). Capture obligatoire dans `_unhandled_input()` avec timestamp wall-clock (`Time.get_ticks_usec()`, fenêtre `120 ms`).
- **Courbes surfables** : `floor_snap_length >= 18.0` au sol (`0.0` uniquement la frame du saut) ; vitesse en montée `>= 100 %` de `move_speed` (zéro freinage) ; boost fluide en descente (`+185 px/s`) conservé dans les sauts.
- **Mêlée avec du poids** : micro-lunge bref vers l'avant sur `attack_1/2/3`, squash d'atterrissage appliqué sur un sous-nœud `VisualSquash` distinct du nœud de flip `facing`.
- **Séparation des VFX** : `SlashSmear` devant le héros, `ParryGuard3A` annulé immédiatement sur attaque, `Epure2C` en arrière-plan (`z_index = -1`, rayon plus large, opacité `0.55`).
- **Anti-spam** :
  - Maximum **1 seule** `ConstructionEquality` active simultanément dans toute la scène (poser une nouvelle dissout l'ancienne).
  - Impulsion `3C` : la propriété reste persistante dans le noyau, mais en combat actif elle consomme 1 charge sur 2 (`impulse_charges = 2`, rechargées par 2 coups mêlée ou 1 parade ; infini hors combat pour les énigmes 5C).
- **Boss *L'Équation Souveraine*** : `arena_center = Vector2(900.0, 435.0)` (symétrique sur arène `1800 px`, `arena_half_width = 806.0`), `floor_y = 640.0`, `max_hp = 495`, `_impulse_hurt_cd = 0.45`, jamais d'effondrement gratuit sur Impulsion, immunité de `8.0 s` après relevage, Phase 2 garantie (Transposition avec brève invulnérabilité + Fauchage du `=`).
- **Level Design propre** : zéro moignon de mur flottant coupé dans les coins supérieurs (vraies arches 2.5D complètes) ; `Alg01_Seuil` (`5A`) physiquement non-contournable sans activer `EqualityBalance5A`.

## Loi 4 — Interdiction de Conclure sans Playtest Adversarial + Vidéo
- Aucune passe gameplay, audio ou visuelle n'est terminée tant que :
  1. `tests/run_v1_tests.gd` est **100 % PASS**,
  2. `tests/adversarial_playtest.gd` (les 7 scénarios adversariaux) est **100 % PASS**,
  3. 0 erreur console, 0 fuite ObjectDB/RID, ~60 FPS Vulkan Forward+,
  4. Une vidéo live `.mp4` (45–60s avec vrai audio CC0 actif) et ses captures clés ont été inspectées visuellement.

## Loi 5 — Priorité au Plaisir de Jeu
- Ne jamais démarrer le **Jalon 2 (Domaine Géométrie)** sans validation humaine explicite d'Aurel après écoute audio et test manette/clavier.

## Loi 6 — Livraison GitHub Unique (Zéro Drive, Zéro Accumulation Médias)
- **Plus de synchronisation Google Drive** : toute la livraison (code, revue Markdown, captures PNG et vidéo playthrough `.mp4`) se fait directement sur GitHub (`https://github.com/KOUSSEMON-Aurel/projet-x`, branche `godot/projet-x`).
- **Zéro accumulation** : à chaque nouvelle passe, **supprimer impérativement** les anciennes captures et vidéos de la passe précédente (`git rm -rf` de l'ancien dossier `captures-godot-*`) afin de ne conserver dans le dépôt GitHub que les médias de la toute dernière version validée.
