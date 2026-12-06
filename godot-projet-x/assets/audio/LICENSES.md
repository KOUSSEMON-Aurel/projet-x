# Licences & Traçabilité Audio — Projet X (100 % CC0 / Domaine Public)

Tous les bruitages (`sfx/*.ogg`) et ambiances musicales (`ambience/*.ogg`) de `res://assets/audio/` proviennent exclusivement de packs audio libres sous licence **CC0 1.0 Universal (Public Domain)**, post-traités en local via `tools/postprocess_audio.py` (trim d'attaque < 5 ms, EQ 40 Hz–6.5 kHz, normalisation -3 dBFS SFX / -18 LUFS ambiances, crossfade 0.55 s).

## Sources CC0 utilisées

| Pack / Piste | Auteur | Licence | URL Source |
| :--- | :--- | :--- | :--- |
| **50 RPG Sound Effects (RPG Audio)** | Kenney (`kenney.nl`) | CC0 1.0 Universal | https://opengameart.org/content/50-rpg-sound-effects |
| **51 UI Sound Effects** | Kenney (`kenney.nl`) | CC0 1.0 Universal | https://opengameart.org/content/51-ui-sound-effects-buttons-switches-and-clicks |
| **RPG Sound Pack** | artisticdude | CC0 1.0 Universal | https://opengameart.org/content/rpg-sound-pack |
| **100 CC0 SFX** | Rubberduck | CC0 1.0 Universal | https://opengameart.org/content/100-cc0-sfx |
| **Emerald Tower** | OpenGameArt Community | CC0 1.0 Universal | https://opengameart.org/content/emerald-tower |
| **Mysterious Ambience (song21)** | cynicmusic / OpenGameArt | CC0 1.0 Universal | https://opengameart.org/content/mysterious-ambience-song21 |

## Mapping des fichiers générés

- `sfx/slash_1.ogg`, `slash_2.ogg`, `slash_3.ogg` : RPG Sound Pack (`swing`, `swing2`, `swing3`, `cloth-heavy`) + Kenney RPG (`knifeSlice`, `knifeSlice2`, `chop`)
- `sfx/hit_light.ogg`, `hit_heavy.ogg` : 100 CC0 SFX (`hit_01`, `hit_03`, `wooden_02`, `slam_02`)
- `sfx/pogo.ogg` : 100 CC0 SFX (`metal_05`, `bell_03`)
- `sfx/dash.ogg` : RPG Sound Pack (`cloth-heavy`) + Kenney RPG (`cloth3`)
- `sfx/parry_clang.ogg` : RPG Sound Pack (`metal-ringing`, `sword-unsheathe2`) + 100 CC0 SFX (`bell_01`)
- `sfx/impulse_cast.ogg` : 100 CC0 SFX (`metal_05`, `bell_02`, `slam_01`) + Kenney RPG (`metalClick`)
- `sfx/wall_slam.ogg` : 100 CC0 SFX (`slam_05`, `explosion`)
- `sfx/annihilation_zero.ogg` : 100 CC0 SFX (`slam_03`, `gong_01`)
- `sfx/construct_eq.ogg` : Kenney RPG (`metalLatch`) + Kenney UI (`switch14`) + 100 CC0 SFX (`bell_02`)
- `sfx/boss_entry.ogg`, `boss_slam.ogg`, `boss_sweep.ogg`, `boss_transpose.ogg`, `boss_collapse.ogg` : 100 CC0 SFX (`gong_02`, `bell_01`, `glass_04`, `slam_04/06/07`, `door_close_03`, `metal_09`) + Kenney RPG (`doorClose_4`) + RPG Sound Pack (`sword-unsheathe5`, `swing3`)
- `sfx/victory_chord.ogg` : Emerald Tower (cadence acoustique) + 100 CC0 SFX (`bell_01`)
- `sfx/mechanism_shift.ogg`, `sanctuary_heal.ogg`, `secret_shard.ogg` : Kenney RPG (`metalLatch`, `doorOpen_1`) + 100 CC0 SFX (`bell_01`, `bell_02`, `bell_03`)
- `sfx/armor_ricochet.ogg`, `polarity_flip.ogg`, `split_2x.ogg`, `heal_resonance.ogg`, `boss_overload_neg.ogg` (V1.3c) : 100 CC0 SFX (`metal_02/05/07`, `bell_01/02/03`, `glass_02/04`, `slam_02`, `explosion`, `gong_01`) + Kenney RPG (`metalClick`) + RPG Sound Pack (`sword-unsheathe2`)
- `ambience/origin_pad.ogg`, `algebra_pad.ogg`, `boss_phase3_layer.ogg` : Emerald Tower & Mysterious Ambience song21 (boucles crossfade 0.55 s, -18 LUFS)
