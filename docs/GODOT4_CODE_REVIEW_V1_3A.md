# PROJET X — Code Review Consolidé V1.3a (Sous-Étape V1.3a · Profondeur Tactique 7/10, Nouveaux Ennemis & Boss 3 Phases)

**Branche Git** : `godot/projet-x`  
**Moteur** : Godot `4.7.2-stable` (`Forward+`, `1280×720`, `hdr_2d=true`)  
**Périmètre** : **Uniquement Sous-Étape V1.3a** (le Jalon 2 / V1.3b reste strictement verrouillé en attente du Go humain d'Aurel).

---

## 1. Conformité aux Lois Permanentes (`AGENTS.md`)

- **Zéro `_draw()` / `draw_line()` / `draw_rect()`** sur `entities/`, `world/`, `arenas/`, `ui/` (vérifié par garde automatique : `0 hits`).
- **Zéro synthèse audio sinus** (`_synth_`, `_pack_pcm16`, `sin(TAU`, `AudioStreamGenerator` = `0`) : **29 fichiers audio `.ogg` 100 % CC0** dans `assets/audio/` + `assets/audio/LICENSES.md`.
- **Héros 2B 100 % Piste B 2D + Touche A intouché** : les 12 strips de `assets/sprites/hero_sheet/` et `hero_frames_2b_pure.tres` sont intacts.
- **Glyphes nus** : zéro boîte, cadre ou octogone autour des symboles mathématiques (`2x`, `x`, `+x`, `−b`).
- **Zéro fuite ObjectDB / erreur console** sur `run_v1_tests.gd` et `adversarial_playtest.gd`.

---

## 2. Résumé des Ajouts & Modifications V1.3a

### A. Nettoyage & Persistance (`tools/build_scenes.gd`, `core/save_manager.gd`, `core/property_system.gd`, `project.godot`)
- **`tools/build_scenes.gd`** : suppression des fonctions mortes `Skeleton2D` (`_make_bone`, `_attach_limb_sprite`, `_add_rot_track`, `_add_pos_track`, `_populate_hero_animations`). Ajout des scènes `MobMultiplier2x.tscn`, `Mob1xClone.tscn`, `MinibossBinomial.tscn`, plus `HealHalo` sur `Hero.tscn`, `ArmorPlate` sur `MobPlus.tscn` et `ShieldSprite` sur `BossSovereignEquation.tscn`.
- **`core/save_manager.gd`** (`SCHEMA_VERSION = 2`) : support de `opened_shortcuts`, `defeated_minibosses`, `max_impulse_charges` (défaut `2`) et `hero_hp` (défaut `5`) avec helpers (`mark_shortcut_opened`, `is_shortcut_opened`, `mark_miniboss_defeated`, `has_defeated_miniboss`).
- **`core/property_system.gd`** : plafond dynamique `max_impulse_charges` (`set_max_impulse_charges()`), bonus Parade `+35 %` Résonance + `+1` charge Impulsion, et Soin à risque (`can_heal()`, `spend_heal()` à `100 %` Résonance → `+2 PV`).
- **`project.godot`** : ajout de l'action `heal_focus` (`H`, `G`, bouton manette `8`) ; `toggle_help` conservé sur `F3`.

### B. Contrepoids Réel v2 (`entities/mechanisms/equality_balance_pair.gd`, `tools/build_jalon1_scenes.gd`)
- **`EqualityBalancePair` v2** :
  - Mode normal : monter ou frapper `PlatformA` enfonce `A` (`+lift_height`) et élève `B` (`-lift_height`, `ΔA + ΔB = 0`) avec fenêtre d'amorti `1,15 s` rafraîchie tant que le héros pèse sur `A`.
  - Sauter directement sur `B` au repos (sans peser sur `A`) enfonce `B` (`+lift_height`) — fini l'ascenseur gratuit.
  - `_apply_positions(true)` met à jour les plateaux `AnimatableBody2D` sans interpolation fantôme `sync_to_physics`.
- **`Alg01_Seuil.tscn`** : `MonolithWallAlg01` rehaussé à `288 px` (`y = 352..640`) avec rebord anti-wall-jump et `EqualityBalance5A` à `(730, 524)` (`A` à `+142`, `B` à `-142`, `lift_height = 56 px`). Impossible de passer depuis le sol ou `B` au repos ; le transfert `A -> B` hisse `B` à `y = 455` pour franchir le monolithe vers `Alg02_Couloir`.

### C. Curseur Combat 7/10 (`entities/hero/hero_controller.gd`, `entities/mobs/mob_glyph.gd`, `entities/vfx/minus_orb_projectile.gd`, `entities/vfx/annihilation_zero.gd`, `world/world_manager.gd`)
- **`HeroController`** : `max_hp = 5` persistants entre salles (`world_manager.gd`) ; Soin à risque (`_process_risky_heal_channel`, `0,75 s` au sol à `100 %` Résonance → `+2 PV`, annulé si coup/saut/dash/attaque, halo + `heal_resonance.ogg`).
- **`MobPlus` (`+`)** : `has_frontal_armor = true` (`ArmorPlate` visible) — mêlée frontale réduite à `40 %` des dégâts sans recul + `armor_ricochet.ogg` ; mêlée dans le dos = `100 %` ; Impulsion `−` ou orbe `−` renvoyé déclenche Annulation `= 0` (armure brisée, `>= 65 %` PV retirés, étourdi `1,1 s`).
- **`MobMinus` (`−`)** : Impulsion `−` déclenche **Inversion de polarité `−(−x) = +x`** (`is_polarity_flipped = true`, bascule blanche `+`, chute étourdi `1,6 s`, `polarity_flip.ogg`).

### D. Nouveaux Ennemis & Boss 3 Phases (`mob_multiplier.gd`, `binomial_duelist.gd`, `miniboss_binomial.gd`, `boss_sovereign_equation.gd`, `construction_equality.gd`)
- **Le Multiplicateur (`2x` — `entities/mobs/mob_multiplier.gd`)** : monolithe `135 PV` qui se divise à `<= 60 %` PV en 2 clones `x` (`Mob1xClone.tscn`, `split_2x.ogg`). Une `ConstructionEquality` (`=`) posée à `<= 360 px` relie les clones et propage **`×1,5`** les dégâts partagés.
- **Mini-Boss *Le Binôme* (`+x` lié à `−b` — `entities/boss/miniboss_binomial.gd`, `binomial_duelist.gd`)** : si `|hp_x − hp_b| > 25 %`, transfert de `12 PV` du plus sain au plus faible + enrage `4,0 s`. Collision `= 0` par Impulsion `−` étourdit et blesse les deux duellistes simultanément.
- **Boss *L'Équation Souveraine* en 3 Phases (`entities/boss/boss_sovereign_equation.gd`)** :
  - **Phase 1 (`100 % → 60 %` PV, `380 → 229`)** : `3` coups mêlée consécutifs sur le même bras blindent ce bras (`−60 %` dégâts, `ShieldSprite` visible `4,5 s`, `armor_ricochet.ogg`) et déclenchent une contre-charge du bras opposé.
  - **Phase 2 (`60 % → 20 %` PV, `228 → 77`)** : Transposition dynamique `+x = −a ↔ −x = +a` + règle de signe : Impulsion `−` sur bras `+` → Annulation `= 0` (`24` dégâts + `0,36` tilt + bris bouclier) ; Impulsion `−` sur bras `−` → Surcharge `−(−) = +` (`boss_overload_neg.ogg`, `4` dégâts + `2` ondes de choc parables `±720 px/s`).
  - **Phase 3 (`20 % → 0 %` PV, `<= 76`) — Isolation Finale** : les deux bras gravitent étroitement autour de `=` exposé (rayon `136 px`), tempo accéléré, couche musicale CC0 `boss_phase3_layer.ogg` (`set_intensity_layer(true)`).

### E. Assets Blender Cycles & Audio CC0 V1.3a
- **6 nouveaux sprites Cycles nus** (`tools/generate_v1_3a_assets_blender.py`) :
  - `assets/sprites/mobs/mob_plus_armor_plate.png` (`256×256`)
  - `assets/sprites/mobs/mob_2x_body.png` (`384×384`)
  - `assets/sprites/mobs/mob_1x_clone.png` (`320×320`)
  - `assets/sprites/boss/miniboss_binomial_x.png` (`384×384`)
  - `assets/sprites/boss/miniboss_binomial_b.png` (`384×384`)
  - `assets/sprites/boss/boss_armor_shield.png` (`256×256`)
- **6 nouveaux sons `.ogg` CC0** (`tools/postprocess_audio.py` + `audio/math_audio_engine.gd`) :
  - `sfx/armor_ricochet.ogg`, `sfx/polarity_flip.ogg`, `sfx/split_2x.ogg`, `sfx/heal_resonance.ogg`, `sfx/boss_overload_neg.ogg`, `ambience/boss_phase3_layer.ogg`.

---

## 3. Résultats de Tests & Vérifications (Après Éditions Finales)

1. **`tests/run_v1_tests.gd`** : **`75 PASSED, 0 FAILED`** (`0` erreur console, `0` fuite ObjectDB).
2. **`tests/adversarial_playtest.gd` (13 scénarios complets)** : **`55 PASSED, 0 FAILED`** (`0` erreur console, `0` fuite ObjectDB), dont :
   - Contrepoids `Alg01_Seuil` (`A↓` `y=56.0`, `B↑` `y=-56.0`, pas direct sur `B` enfonce `B` `y=56.0`) + traversée complète `A -> B -> MonolithWallAlg01 -> Alg02_Couloir`.
   - `MobPlus` armure frontale `40 %` (`8/20`), dos `100 %` (`10/10`), Impulsion `−` casse l'armure (`66 %` PV retirés + `STUNNED`).
   - `MobMinus` inversion polarité `−(−x) = +x` + `STUNNED`.
   - `MobMultiplier 2x` split à `<= 60 %` PV en `2` clones `x` + lien Construction `=` propageant `×1,5` dégâts (`12 → 18`).
   - Mini-Boss *Le Binôme* : transfert d'énergie sur déséquilibre `> 25 %` (`transfers=1`, `b_hp=108`, `x_hp=90`, `enrage=3.9s`) + défaite propre (`miniboss_defeated`).
   - Boss 3 Phases :
     - Bot spammer Test 6 : `20.78 s` (`>= 18.0 s`, Phase 3 atteinte, `SWEEP_ACTIVE` + `TRANSPOSE`, `0` cheese).
     - Test 13 : Bot Mêlée pure (`62.43 s`, sanction blindage P1 déclenchée, Phase 3) vs Bot Tactique 7/10 (`10.22 s`, Surcharge `−(−)=+` et Cancel `= 0` P2 + Phase 3) → avantage **`6.11×`** (`>= 1.8×`).
3. **Captures locales Vulkan (`captures-godot-v1-3a/`, non trackées Git, zéro upload Drive)** :
   - 5 captures `1280×720` (`01_alg01_counterweight.png` à `05_boss_phase3_isolation.png`) validées visuellement.
   - Vidéo live Vulkan + audio CC0 `projet_x_v1_3a_combat_boss_check.mp4` (`1280×720`, H.264 + AAC stéréo, `52.40 s`, `mean_volume = -22.1 dB`, `max_volume = -0.6 dB`) + grille `clip_v1_3a_grid.png` validée visuellement (`0` erreur script).
