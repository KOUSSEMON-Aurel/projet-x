---
name: avm-director
description: Use when directing, writing, linting, rendering, or visually reviewing Text-to-Animation films and episodes in the AvM Text-to-Animation Studio (`godot-projet-x/studio_avm/`).
---

# AvM Director — Guide de Réalisation v3 (Texte → Plans JSON → Vidéo 24 FPS *Animation vs. Math*)

Ce studio produit des scènes courtes (`20 s – 2 min`) et des épisodes longs (`5 – 10 min`) fidèles à l'esthétique et à la fluidité d'*Animation vs. Math* (proportions 3,4 têtes Alan Becker `head_r = 32 px`, `stroke_w = 13.2 px`, rubans Bézier quadratiques pleins `FixedCurvedRig`, sol neutre dégradé `#000000 → RGB(32,32,32)` identique aux frames `test1/ref_frames/`, typographie blanche monumentale sans-serif) directement depuis du texte, en 100 % local (`Godot 4.7.2` + `Typst` + `SymPy` + `FFmpeg`).

## Workflow obligatoire (boucle plan par plan)
1. **Découper le script en plans autonomes** dans `godot-projet-x/studio_avm/projects/<ep_id>/shots/s01.json .. sNN.json` (`3–10 s`) + `episode.json`.
   - Sol recommandé : `"ground_y": 565.0`, `"show_floor": true`, `"floor_peak_gray": 0.125` (zéro ligne blanche, zéro boîte bleue, zéro reflet artificiel).
   - Échelle acteur : `"scale": 1.0` (`~218 px` de haut), cadrage moyen-proche (`zoom: 0.94..1.22`), espacement de duel à l'épée **`295–320 px`** pour que les lames se croisent pointe à pointe sans chevauchement de corps.
2. **Valider géométriquement chaque plan** :
   `python3 godot-projet-x/studio_avm/tools/lint_shot.py <sXX.json>`
   Corriger toute erreur (`upside_down_count` — mettre `"allow_inversion": true` uniquement pour `knockdown_prone_rise`, `max_foot_slide_px > 2.0`, cible non résolue).
3. **Rendre incrémentalement** :
   `python3 godot-projet-x/studio_avm/tools/render_episode.py <episode_dir>`
   (retouche d'un seul plan : `--shot s02` ; reconstruction complète : `--force`).
4. **Inspecter visuellement toutes les planches `captures-studio-avm/<ep_id>/qa_sXX.png`** :
   - Compréhension aveugle (l'histoire se lit sans lire le script),
   - Parité de proportions, de sol et de contrastes avec `captures-cinema-avm/test1/ref_frames/`,
   - Éventails de lame blancs 1–2 frames (`SNAP_IN` vers l'impact exact) + bouffées de choc localisées + étincelles radiales fines sur `#000000` (jamais de flash gris plein écran ni de smear figé en hitstop),
   - Zéro texte coupé par les zooms, zéro chevauchement acteur/formule.
5. **Re-rendre uniquement les plans modifiés** puis vérifier le MP4 assemblé (`1280×720`, `24 FPS`, H.264 BT.709, AAC 48 kHz, `-16 ± 1 LUFS`).

## Vocabulaire des 17 clips Alan Becker (`kind: "primitive"`, `poses/becker_clips.json`)
- **Acting & calme :** `idle_breathe`, `think_chin`, `hands_hips`, `reach_tap`, `snap_lunge`
- **Locomotion :** `walk` (`cycle_dist=190`), `run_lean` (`cycle_dist=310`), `jump_arc`, `land_recover`, `turn_pivot`
- **Duel à l'épée & impacts :** `sword_ready`, `sword_slash_overhead`, `sword_spin_slash`, `sword_parry_slide`, `sword_counter_thrust`, `rapid_combo`, `knockdown_prone_rise` (nécessite `"allow_inversion": true` sur l'acteur)
- *(Alias hérités toujours résolus : `dash_dart`, `guard_brace`, `windup_strike`, `throw_followthrough`, `recoil_knockback`, `push_strain`.)*

## Poses clés (`kind: "pose"` / `"pose_blend"`)
Voir `godot-projet-x/studio_avm/poses/base_poses.json` (34 poses canoniques 3,4 têtes) + éditeur interactif `res://studio_avm/editor/StudioPoseEditor.tscn`.

## Contraintes exactes (`actors[].constraints`)
- `pin_foot_L` / `pin_foot_R` : `target: [x, y]` ou `"ground:X"` (zéro glissement).
- `ik_hand_L` / `ik_hand_R` : `target: [x, y]` ou `"entity_id.center|grip_L|grip_R|tip|radius_tip"`.
  - Prise à 2 mains sur épée `+1` : attacher `math_weapon` à `hand_R` (`attach_to`) + ajouter `ik_hand_L` → `"plus_one_sword.grip_L"` (`weight: 0.85..0.88`).
- `two_hand_grip` : `target_L`, `target_R`.
- `look_at` : orientation regard tête Astrolabe.

## Courbes Becker (`curve`)
- `SNAP_IN` : **obligatoire pour les balayages d'arme vers un impact** (accélération maximale juste avant la collision → éventail blanc 1–2 frames pile sur la frame du choc).
- `SNAP_OUT`, `SMOOTH`, `LINEAR`, `LINEAR_BALLISTIC` (avec `arc_height`), `ANTICIPATE_OVERSHOOT`, `HOLD_ON_2S`.

## Entités `MathWorld2D` (`entities[]`)
- `equation` / `symbol` : `"render_mode": "avm_sans"` (défaut monumental `#FFFFFF` NotoSans, `font_size: 92..136`) ou `"typst"` (opt-in SVG haute précision, ex. Test 2) ; `text`, `pos`/`pos_keys`, `rot_deg_keys`, `scale_keys`, `alpha_keys`.
- `math_weapon` : `"weapon_type": "plus_one_sword"` (garde `+` + lame `1` à bec) ou `"bar_staff"`, `length: 146`, `stroke_w: 11.5`, `guard_hw: 30`, `attach_to`, `angle_deg_keys` (éventail blanc auto si `|Δangle| > 0.15 rad/f` hors hitstop).
- `living_rival` : `glyph_body` (`"e"`), `glyph_crown` (`"iπ"`), `font_size: 134..136`, lame articulée (`arm_active` / `arm_active_keys`, `arm_angle_deg_keys`, `arm_len: 118`), `mood` (`IDLE`, `STARTLED`, `HOP_FLEE`, `FIGHT_BOUNCE`, `EXHAUSTED_LIE`, `TRUCE_NOD`, `HAPPY_CHIRP`, `SHIVER_SCARED`).
- `unit_circle` : `radius`, `grid_cell_px`, `grid_alpha`, `radius_angle_keys`, `show_trig`, `radians_count`, `show_axes_labels`.

## Événements & Audio (`events[]`, `audio_cues[]`)
- Événements : `hitstop` (`duration_s`, horloge locale `StudioLocalClock` — **zéro `Engine.time_scale`**), `clash_sparks` (bouffée blanche localisée + halo radial doux + étincelles fines sur `#000000`), `shock_ring`, `camera_punch`, `math_op` (`break_equation`, `annihilate`), `rival_mood`.
- Audio (`audio_cues[].sfx`) : `foot`, `foot_curve`, `jump`, `land`, `dash`, `strike_1..3`, `parry`, `impact_frame`, `formula_snap`, `annihilation_zero`, `complex_rot`, `rival_appear`, `chapter_chime`, `portal_whoosh`, `chirp`, `chirp_hi`, `chirp_lo`.

## Garde-fous stricts
- Ne jamais modifier `res://game/`, `res://labo/Labo_Slice02.tscn`, `res://cinema_avm/AvMCinemaMain.tscn` ni `project.godot`.
- Toujours lancer `--write-movie` avec `DISPLAY=:0` (jamais `--headless`).
- Tous les rendus restent dans `captures-studio-avm/` (git-ignoré).
