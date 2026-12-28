---
name: avm-director
description: Use when directing, writing, linting, rendering, or visually reviewing Text-to-Animation films and episodes in the AvM Text-to-Animation Studio (`godot-projet-x/studio_avm/`).
---

# AvM Director — Guide de Réalisation (Texte → Plans JSON → Vidéo 24 FPS)

Ce studio produit des scènes courtes (`20 s – 2 min`) et des épisodes longs (`5 – 10 min`) façon *Animation vs. Math* directement depuis un script texte, en 100 % local (`Godot 4.7.2` + `Typst` + `SymPy` + `FFmpeg n9.1`).

## Workflow obligatoire (boucle plan par plan)
1. **Découper le script en plans autonomes** dans `godot-projet-x/studio_avm/projects/<ep_id>/shots/s01.json .. sNN.json` (`3–12 s`, ~`80–150` lignes chacun) + `episode.json`.
2. **Valider géométriquement chaque plan** :
   `python3 godot-projet-x/studio_avm/tools/lint_shot.py <sXX.json>`
   Corriger toute erreur (`upside_down_count`, `max_foot_slide_px > 2.0`, `max_ik_err_px > 3.0`, cible non résolue).
3. **Rendre incrémentalement** :
   `python3 godot-projet-x/studio_avm/tools/render_episode.py <episode_dir>`
   (pour retoucher un seul plan : `--shot s02`).
4. **Inspecter visuellement toutes les planches `captures-studio-avm/<ep_id>/qa_sXX.png`** :
   - Compréhension aveugle (l'histoire doit se lire sans connaître le script),
   - Silhouettes propres, zéro membre « nouille », smears devant l'impact (jamais sur le visage),
   - Pieds ancrés sur le sol / rail `y = f(x)`, zéro chevauchement de formules, cadrage net aux zooms.
5. **Re-rendre uniquement les plans modifiés** puis vérifier le MP4 assemblé (`1280×720`, `24 FPS`, H.264 BT.709, AAC 48 kHz, `-16 ± 1 LUFS`).

## Vocabulaire des 12 primitives (`kind: "primitive"`)
`idle_breathe`, `walk`, `run_lean`, `jump_arc`, `land_recover`, `turn_pivot`, `dash_dart`, `guard_brace`, `windup_strike`, `throw_followthrough`, `recoil_knockback`, `push_strain`.

## Poses clés (`kind: "pose"` / `"pose_blend"`)
Voir `godot-projet-x/studio_avm/poses/base_poses.json` (29 poses canoniques : `idle_ready`, `idle_curious`, `idle_confident`, `crouch_anticipation`, `run_*`, `skid_brake`, `turn_pivot_mid`, `jump_launch`, `jump_apex`, `fall_dive`, `land_absorb`, `dash_streak`, `guard_high`, `guard_low`, `windup_punch`, `strike_lunge`, `uppercut_slash`, `kick_high`, `throw_windup`, `throw_release`, `recoil_hit`, `push_heavy`, `reach_forward`, `celebrate_eureka`).

## Contraintes exactes (`actors[].constraints`)
- `pin_foot_L` / `pin_foot_R` : `target: [x, y]` ou `"ground:X"` (zéro glissement).
- `ik_hand_L` / `ik_hand_R` : `target: [x, y]` ou `"entity_id.center|grip_L|grip_R|radius_tip"`, `allow_step: true|false`.
- `two_hand_grip` : `target_L`, `target_R`.
- `look_at` : orientation regard tête Astrolabe.

## Courbes Becker (`curve`)
`LINEAR`, `LINEAR_BALLISTIC`, `SMOOTH`, `SNAP_OUT`, `SNAP_IN`, `ANTICIPATE_OVERSHOOT`, `HOLD_ON_2S`.

## Entités `MathWorld2D` (`entities[]`)
- `equation` / `symbol` : `typst` (recommandé pour netteté publication) + `text` (pour `break_equation`), `pos` / `pos_keys`, `alpha_keys`, `gold`.
- `unit_circle` : `radius`, `grid_cell_px`, `grid_alpha`, `radius_angle_keys`, `show_trig`, `radians_count`, `show_axes_labels`.
- `curve_rail` : `fn: "sin"|"cos"|"parabola"`, `x0`, `x1`, `base_y`, `amp`, `freq`.
- `living_rival` : `glyph_body` (`"e"`), `glyph_crown` (`"iπ"`), `mood` (`IDLE`, `STARTLED`, `HOP_FLEE`, `FIGHT_BOUNCE`, `EXHAUSTED_LIE`, `TRUCE_NOD`, `HAPPY_CHIRP`, `SHIVER_SCARED`).

## Événements & Audio (`events[]`, `audio_cues[]`)
- Événements : `hitstop` (`duration_s`, strictement local — **zéro `Engine.time_scale`**), `impact_flash`, `camera_punch`, `ground_wave`, `math_op` (`break_equation`, `annihilate`, `multiply_i`), `rival_mood`.
- Audio (`audio_cues[].sfx`) : `foot`, `foot_curve`, `jump`, `land`, `dash`, `strike_1..3`, `parry`, `impact_frame`, `formula_snap`, `annihilation_zero`, `complex_rot`, `rival_appear`, `chapter_chime`, `portal_whoosh`, `chirp`, `chirp_hi`, `chirp_lo`.

## Garde-fous stricts
- Ne jamais modifier `res://game/`, `res://labo/Labo_Slice02.tscn`, `res://cinema_avm/AvMCinemaMain.tscn` ni `project.godot`.
- Toujours placer le `hitstop` et l'`impact_flash` à l'extension maximale (`u >= 0.85`), jamais au milieu du windup.
- Tous les rendus restent dans `captures-studio-avm/` (git-ignoré).
