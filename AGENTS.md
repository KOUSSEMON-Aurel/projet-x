# AGENTS.md — Projet X v3.0 : Édition Indie & Animation vs. Math (`v3.0.0` — Branche `v3-indie-edition`)

## Objectif
Version `v3.0.0` complète jouable de bout en bout (**`res://game/MainGame.tscn`**) bâtie sur le socle figé `Labo_Slice02` (`res://labo/Labo_Slice02.tscn`, conservé intact comme témoin) dans un **Vide Mathématique pur `#030408` esprit *Animation vs. Math***.

## Règles Strictes (non négociables)
1. **Vide Mathématique pur & hiérarchie visuelle 3 niveaux :**
   - Fond `#030408` uniquement : Tier 1 parallaxe `0.14×` (**7 sculptures optiques Blender Cycles 4K→1024px mipmappées** sur 1 seul `Sprite2D` additif + 17 formules `STIXTwoMath` statiques + 7 landmarks animés + `MathEcosystem` 48 créatures), Tier 2 géométrie jouable lumineuse avec badges diégétiques (`×2`, `×i`, `j→−j`, encoches `w`, tethers de puzzles), Tier 3 VFX optiques Blender (`512×512` mipmappés, `<= 4` quads actifs, `<= 6` quads optiques total/frame) & popups d'équations flottantes. Zéro mur opaque, zéro temple/boîte, zéro pilier/corniche/câble, zéro barre de vie UI flottante.
   - Ne jamais casser `res://labo/Labo_Slice02.tscn` ni `captures-labo-slice02/`.
2. **Héros `AstrolabeHeroRig` (`~88 px`, design commit `364ca84` préservé) & Ergonomie v3 :**
   - Conserver intégralement la Mocap 2D CMU (13 clips), la dynamique du 2nd ordre, les demi-membres géométriques nets à tirets variés (zéro courbe « nouille »), les ombres cinétiques `#3B4F6E`, la boussole diégétique sur la tête, le fantôme Astrolabe zéro-alloc du Vecteur `v` et le pivot torse sans `scale.y` négatif.
   - **Axiome Contextuel (`smart_axiom`)** sur `R` / `Clic Molette` / Manette `RB` (`debug_reset` strictement sur `Shift + R`), **saisie/lancer opérateur hybride** (tap = porter librement, maintien `> 0.18 s` = ralenti `0.22×`, `LMB` lance toujours sans hijack `j_flip`, aim-assist `±20°` / `210 px`), **4D `w` manette** (`D-Pad ↑/↓`, PC `Molette` / `1` & `2`, zéro collision AZERTY `A`/`T`).
3. **Monde Ouvert 7 Domaines, *Animation vs. Math* & Narration *Le Théorème Brisé* :**
   - Atlas continu `~12 200 × 4 200 px` (`MathField` 7 composantes `[0.06, 1.00]`).
   - **Acte 0 interactif à l'Origine `(0, 0)`** (`[ − ]` seul opérateur Origine + barrière corrompue `+1` -> explosion dorée `1 − 1 = 0!`), **5 Autels d'Éveil** (pas de double-éveil en Mode Libre), **10 Balises-Sanctuaires**, **6 Puzzles Actifs & Barrières d'Axiome** (double miroir Est 45° à `y = -165`, garde proximité `gate_west <= 1100 px`, progression active Fibonacci SW, accès NE ponté, garde Sud 4D `<= 880 px`), **12 Fragments de Théorème** (`3/6/9/12`), **30 anomalies *AvM*** (7 archétypes à corps obsidienne, yeux expressifs & `math_callout`), **6 Boss *AvM*** (garde `k_plane` sur Boss mono-plan, mêlée/rappel anneau du Compas Harmonique, parade onde de L'Asymptote) + **L'Hyper-Souverain** (`X = 0`), **Rival `e`**, **Esprits libérés (`x ∫ i w φ ∞`)**, **Carnet `IV. CHRONIQUE`** et **Fin en 3 Battements**.
4. **Zéro Lag / Performance :**
   - Renderer `gl_compatibility`, `viewport/hdr_2d = false`, `physics_interpolation = true`, `1280×720` (`canvas_items`).
   - Batching zéro-allocation (`Slice02VectorBatch` AA + `ImmediateMesh` `PRIMITIVE_LINES`), pré-chauffage OpenGL frame 1 des 14 textures optiques mipmappées (`1024/512 px`), `Sprite2D` unique pour les sculptures, redraws pilotés par dirty-flags (`_world_badges_canvas`, `_popups_canvas`, `HudOverlay.update_power_dock`), mobs auto-dessinés `20 Hz` (1 passe glyphe), culling strict par frustum, budget max 1 `PlaneK` par tick.
   - Audio 100 % pré-rendu `.ogg` 48 kHz hors-ligne (`55` fichiers générés via `res://game/tools/generate_fullgame_audio.py`, incluant 5 SFX v3 `annihilation_zero`, `impact_frame`, `formula_snap`, `chapter_chime`, `rival_appear`, `0 %` CPU synthèse).
   - **Zéro `Engine.time_scale` global** : hitstop, ralenti tactique (`0.18×` / `0.22×`), ralenti debug `F4` (`0.25×`) et pause utilisent strictement une horloge locale.
5. **Tests techniques uniquement (zéro bot de fun) :**
   - Audits automatisés (`--audit-all` / `run_fullgame_audit.gd`) + benchmarks réels `DISPLAY=:0` (15 s) + profilage moteur `--video`, `0` erreur/warning, `0` fuite `ObjectDB`, `0` session Colab active.
6. **Pause humaine obligatoire :**
   - Livrer sur GitHub (`v3-indie-edition` + tag `v3.0.0`, zéro synchro Drive, zéro accumulation média), donner la commande de lancement et attendre le verdict humain.

## Stack & Commandes
- **Moteur :** Godot `4.7.2-stable` (`/home/aurel/.local/bin/godot`)
- **Scène principale (`v3-indie-edition`) :** `res://game/MainGame.tscn`
- **Scène témoin :** `res://labo/Labo_Slice02.tscn`
- **Lancement :** `/home/aurel/.local/bin/godot --path /home/aurel/GAME/godot-projet-x res://game/MainGame.tscn`
- **Audit CLI :** `/home/aurel/.local/bin/godot --headless --path /home/aurel/GAME/godot-projet-x --script res://game/tools/run_fullgame_audit.gd`

## `v3.0.0` Validé (Intel Iris Xe, `DISPLAY=:0`)
- **Audits :** `AUDIT_V3_PASS`, `AUDIT_V2_PASS`, `AUDIT_ANIMATIONS_PASS`, `AUDIT_ALL_PASS` (`polar_clear = 130.0 px`, `susp_clear = 200.0 px`, `blender = 14/14`, `55/55` `.ogg`, `0` erreur/warning/fuite, Save/Load v3 rétro-compatible v1/v2, `Labo_Slice02.tscn` intact).
- **Performance :** Profilage 3 602 frames **`2.12 ms/frame`** combiné (CPU `1.57 ms` + GPU `0.55 ms`, `~471 FPS` plafond moteur) ; benchmarks live 15 s sur batterie en décharge `EPP=power` (`684 MHz` CPU / `300 MHz` GPU) : **`254.66 FPS`** Boss VSync OFF, **`203.24–224.65 FPS`** Explore VSync OFF, **`59.97–60.00 FPS`** VSync ON (`Labo_Slice02` témoin : `323.61 FPS` sous même bride).
- **Captures & vidéo (`captures-v3/`) :** 5 PNG `1280×720` + `projet_x_v3_showcase.mp4` (`60.03 s @ 60 FPS`, H.264 BT.709 + AAC 48 kHz stéréo, `mean -17.1 dB`, `peak -1.8 dB`).
