# GODOT4_CODE_REVIEW_V1_3C — Passe Chirurgicale V1.3c (10 Points · Grand Domaine Algèbre)

Revue consolidée des 10 correctifs chirurgicaux **V1.3c** appliqués sur `godot-projet-x/` (Godot 4.7.2-stable Vulkan Forward+, Voie A + 1C). Le héros `2B` (100 % Piste B 2D + Touche A) reste intouché et le Jalon 2 (Géométrie / `2C`) demeure gelé.

---

## A. Les 4 bugs code critiques résolus

1. **Spawn `from_south` d'`Alg07_ViaducDesTermes` (`tools/algebra_rooms_builder.gd`)**
   - Déplacé de `Vector2(256.0, 758.0)` (au-dessus du vide d'`ExitSouth`) vers `Vector2(512.0, 758.0)`, solidement posé sur le plancher `col 7..37, row 12` (`y = 768`), avec `136 px` de marge par rapport au bord d'`ExitSouth`.
   - Ajout d'un contrôle systématique sur les **36 `SpawnPoints` des 11 salles** par raycast physique (`adversarial_playtest.gd` `[16]`) : 100 % disposent d'un sol solide sous eux, sans chevauchement de zone de sortie.

2. **Contournement bas d'`Alg04_GalerieDesSignes` & marche `Alg03` (`tools/algebra_rooms_builder.gd`, `entities/mechanisms/flux_inverter.gd`)**
   - Ajout d'un pilier-mur plein maçonné en `col 19..20, row 9..10` (`x = 1216..1344, y = 576..704`) fermant hermétiquement le passage sous `FluxInverter5C` depuis l'Est, tout en conservant `col 17..18` ouvert par-dessous pour un retour par saut simple depuis la fosse Ouest (zéro softlock).
   - Ancrage de `FluxFieldArea` par le bas du pylône (`center_y = 56.0 - field_height * 0.5`) avec `field_height = 540.0` jusqu'au plafond (`y ≈ 36`), bloquant tout saut au-dessus de l'Inverseur tant qu'il est actif.
   - Élargissement de la marche `row 14` d'`Alg03_PuitsDesBalances` (`col 5..8` → `col 5..11`) pour fluidifier l'escalade verticale sans dash obligatoire.

3. **Bornes symétriques sur l'arène `1800 px` du Boss (`entities/boss/boss_sovereign_equation.gd`, `world/continuum_room.gd`)**
   - Ajout de `@export var arena_half_width: float = 720.0`, configuré dynamiquement par `ContinuumRoom._start_boss_encounter()` à `maxf(680.0, room_size.x * 0.5 - 94.0)` (`806.0` dans `Alg10_AreneSouveraine` de `1800 px`, `arena_center.x = 900.0`).
   - Remplacement de toutes les bornes horizontales codées en dur (`110`, `1490`, `210`, `1390`, `95`, `1505`, `100`, `1500`, `220`, `1380`, `1420`, `180`, `140`, `1460`, `±710`, `±580`) dans `_begin_entry_choreography`, `_start_arm_slam`, `_process_slam_rise`, `_update_ground_shockwaves`, `_start_equals_sweep`, `_process_sweep_prep`, `_process_sweep_active`, `_process_comp_prep` et `_process_comp_charge` (avec durée `SWEEP_ACTIVE` portée à `1.25 s` pour balayer jusqu'à la barrière Est `1706 px`).

4. **Impulsions 3C jamais avalées en silence & calibrage `22–28 s` (`entities/boss/boss_sovereign_equation.gd`, `AGENTS.md`)**
   - Réduction de `_impulse_hurt_cd` de `2.05 s` à `0.45 s` décrémenté en temps réel non-scalé (`delta / maxf(0.02, Engine.time_scale)`) afin que la hitstop de `0.115 s` déclenchée par `AnnihilationZero` ne fasse jamais manquer la 2e ou la 3e Impulsion consécutive.
   - Recalibrage à `max_hp = 495` (Annulation `= 0` = `9` pts, frappe normale `×1.10`, au sol `×1.12`, sanction blindage Phase 1 `×0.72`), plaçant le combat tactique 7/10 à **`23.17 s`** contre **`64.58 s`** en mêlée pure (ratio **`2.79×`**).

---

## B. Les 6 améliorations visuelles, HUD et audio CC0

5. **Plafond sobre d'`Alg04_GalerieDesSignes`** : suppression du bloc rectangulaire noir suspendu (`row 0..5`) ; remplacement par un fin plafond continu en `row 0`, deux fins piliers `2.5D` encadrant `FluxInverter5C` (`GalerieArchPillarWest/East`), un linteau haut (`y = 144`) et le rideau doré jusqu'au plafond.
6. **Spawn sûr & grâce `0.80 s` sur *Le Binôme* (`entities/boss/binomial_duelist.gd`, `miniboss_binomial.gd`)** : ajout de `engage_grace_time = 0.80 s` (`_engage_timer`), empêchant toute poursuite ou dégât de contact instantané à l'entrée dans `Alg08_TribunalDuPivot`.
7. **Orbite Phase 3 Isolation (`entities/boss/boss_sovereign_equation.gd`)** : rayon porté à `(235.0, 130.0)` autour de `eq_center` relevé de `−20 px` (`y ≈ 415`), avec `_phase3_orbit_angle = PI` à l'initialisation pour que `−a` et `+x` orbitent proprement autour du cœur `=` sans jamais le traverser ni toucher la parabole (`dx = 197.5 px`, `dy = 122.6 px`).
8. **Arc `TRANSPOSE` sous le HUD Boss** : amplitude verticale réduite de `235.0 px` à `112.0 px`, maintenant `−x` nettement sous le titre `L'ÉQUATION SOUVERAINE` et sa barre de vie (`min_y = 323.0 >= 310.0`).
9. **Lisibilité HUD & Écran Contrôles (`tools/build_jalon1_scenes.gd`, `tools/algebra_rooms_builder.gd`)** : opacité de `TopLeftBackdrop` portée à `0.88` (bordure or `0.28`), marches Nord-Ouest d'`Alg08` déplacées en `col 1..5` hors du coin haut-gauche HUD, et ligne **`Soin / Focus (+2 PV) : H / G / Maint. Clic D / C / L3`** ajoutée aux 3 colonnes de `_make_controls_card()`.
10. **Audio Boss CC0 nettoyé (`tools/postprocess_audio.py`)** : suppression de `magic1.wav` (grognement guttural identifié à `00:54`–`00:57` sur `boss_transpose.ogg` en V1.3b) et de `spell.wav` ; remplacement dans `boss_transpose.ogg`, `polarity_flip.ogg` et `impulse_cast.ogg` par des couches 100 % CC0 cloches/gong/cristal (`gong_02.ogg`, `bell_01/02.ogg`, `metal_05.ogg`, `glass_04.ogg`) et mise à jour de `assets/audio/LICENSES.md`.

---

## C. Validation Automatisée & Médias V1.3c (GitHub uniquement)

- **`tests/run_v1_tests.gd`** : **108 PASSED, 0 FAILED**, 0 erreur console, 0 fuite.
- **`tests/adversarial_playtest.gd`** : **78 PASSED, 0 FAILED**, 0 erreur console, 0 fuite :
  - 36/36 `SpawnPoints` sur sol solide ;
  - Blocage bas `Alg04` (`x = 1359.0 >= 1330`) & retour anti-softlock Ouest (`y = 564.1 <= 584`) ;
  - Grâce `0.8 s` *Le Binôme* (`5/5 PV` à `t = 0.53 s`) ;
  - Symétrie Est `Alg10` (`SWEEP_ACTIVE` jusqu'à `x = 1680.9 >= 1650`), arc `TRANSPOSE` (`min_y = 323.0`), 3 Impulsions à `0.45 s` (`dmg = 27`) ;
  - Duel tactique Boss `23.17 s` vs mêlée `64.58 s` (`2.79×`), orbite Phase 3 (`dx = 197.5 px`, `dy = 122.6 px`).
- **Remplacement strict des médias** : dossier `captures-godot-v1-3b/` supprimé (`git rm -rf`) et remplacé par `captures-godot-v1-3c/` :
  - `01_alg04_clean_arch.png`
  - `02_alg08_safe_spawn_hud.png`
  - `03_alg10_transpose_below_hud.png`
  - `04_alg10_phase3_clean_orbit.png`
  - `projet_x_v1_3c_check.mp4` (`1280×720 @ 30 FPS`, 920 frames / `30.7 s`, HDR→SDR `pow(val/255, 2.15)` + audio CC0 nettoyé).
