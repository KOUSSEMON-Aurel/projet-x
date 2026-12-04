---
description: Procédure standard /playtest — tests structurels, playtest adversarial (7 scénarios), enregistrement vidéo Vulkan avec audio CC0 et auto-inspection visuelle.
---

# Workflow `/playtest` — Projet X (Godot 4.7.2)

Exécuter dans l'ordre strict depuis `/home/aurel/GAME/godot-projet-x` :

## 1. Vérification d'import et tests structurels headless
```bash
/home/aurel/.local/bin/godot --headless --path /home/aurel/GAME/godot-projet-x --import --quit
/home/aurel/.local/bin/godot --headless --path /home/aurel/GAME/godot-projet-x --script res://tests/run_v1_tests.gd
```
Critère : **100 % PASS**, 0 erreur, 0 fuite.

## 2. Suite de Playtest Adversarial (7 critères bloquants)
```bash
/home/aurel/.local/bin/godot --headless --path /home/aurel/GAME/godot-projet-x --script res://tests/adversarial_playtest.gd
```
*(Ou en mode éditeur ouvert via `godot-mcp-toolkit` : `game_start`, `input_simulate`, `runtime_screenshot`.)*

Les 7 scénarios doivent TOUS passer :
1. **Anti-Mange-Inputs (Hitstop Buffer)** : `jump`/`dash` injectés à `t = 40 ms` pendant un hitstop de `90 ms` s'exécutent dans les 2 frames suivant la fin du hitstop.
2. **Fluidité Courbes Surfables** : vitesse en montée `>= 95 %` de `move_speed` et `is_on_floor() == true` en descente (`Alg01` parabole & `Alg02` sinusoïde).
3. **Anti-Contournement 5A (`Alg01_Seuil`)** : maintenir `move_left` 6s sans activer `EqualityBalance5A` bloque le joueur (`x > 120`) ; l'activer ouvre la sortie Ouest et débloque `alg_balance_pair`.
4. **Anti-Empilement Construction `=`** : 3 constructions consécutives laissent exactement `1` nœud dans `"constructs"`.
5. **Anti-Spam Impulsion 3C** : 5 tentatives en combat actif ne déclenchent que `2` tirs avant recharge mêlée/parade.
6. **Anti-Cheese Boss** : `arena_center.y <= 460`, `floor_y == 640`, durée `>= 18 s`, écart entre deux effondrements `>= 8.0 s`, `phase == 2`, `SWEEP_ACTIVE` et `TRANSPOSE` exécutés avant la mort.
7. **Garde Audio & Visuel** : 0 `_synth_` / `sin(TAU` dans `math_audio_engine.gd`, 100 % des `.ogg`/`.wav` présents + `LICENSES.md`, 0 `_draw()` / `draw_line()` / `draw_rect()`.

Si un seul test échoue : corriger le jeu immédiatement et relancer jusqu'à **100 % PASS**.

## 3. Enregistrement Vidéo Live Vulkan (45–60s avec audio CC0)
```bash
DISPLAY=:0 /home/aurel/.local/bin/godot --path /home/aurel/GAME/godot-projet-x res://tests/PlaythroughVideo.tscn \
  --write-movie /home/aurel/GAME/captures-godot-v1-2/projet_x_v1_2_raw.avi --fixed-fps 30
ffmpeg -y -i /home/aurel/GAME/captures-godot-v1-2/projet_x_v1_2_raw.avi \
  -c:v libx264 -pix_fmt yuv420p -crf 20 -preset fast -movflags +faststart -c:a aac -b:a 160k \
  /home/aurel/GAME/captures-godot-v1-2/projet_x_v1_2_playthrough.mp4
```

## 4. Auto-inspection visuelle obligatoire
Extraire une grille de frames de la vidéo et inspecter les captures clés pour vérifier :
- Absence totale de moignons de murs coupés dans les coins.
- Lisibilité du héros (spritesheet animée, cape 3D fluide, zéro sautillement de pivot).
- Séparation nette des VFX (`SlashSmear`, `ParryGuard3A`, `Epure2C`).
- Palette `1C` respectée (zéro jaune citron fluo).
