# Sources Motion Capture 2D (`labo/mocap_raw/`)

Ce dossier contient les extraits `.bvh` authentiques (120 Hz, domaine public) issus de la **CMU Graphics Lab Motion Capture Database** (conversion BVH cgspeed / `una-dinosauria/cmu-mocap`), cuits en un unique fichier léger `res://labo/hero/hero_motion_clips.json` via `res://labo/tools/bake_mocap_2d.py`.

## Remplacer une animation par un clip Mixamo (en 30 secondes)

1. Téléchargez gratuitement votre animation sur Mixamo (sans peau / *Without Skin* ou *With Skin*, format **`.bvh`**, **`.fbx`** ou **`.glb`**).
2. Renommez le fichier selon l'état à remplacer (`idle`, `walk`, `run`, `jump_rise`, `jump_fall`, `double_jump`, `land`, `dodge`, `skid`, `strike`, `parry`, `aim_hold`, `throw`) et déposez-le ici (ex. `run.fbx` ou `strike.bvh`).
   - Les noms d'os `mixamorig:*` sont reconnus automatiquement.
   - Si vous déposez un `.fbx` ou `.glb`, extrayez d'abord ses poses 3D avec Godot headless (puis `bake_mocap_2d.py` le privilégiera automatiquement sur le `.bvh` du même nom) :
     ```bash
     /home/aurel/.local/bin/godot --headless --path godot-projet-x --import --quit
     /home/aurel/.local/bin/godot --headless --path godot-projet-x -s res://labo/tools/bake_mocap_glb.gd
     ```
3. Relancez la cuisson 2D (100 % Python standard) :
   ```bash
   python3 godot-projet-x/labo/tools/bake_mocap_2d.py
   ```
4. *(Optionnel)* Pour générer une planche de contrôle visuelle des courbes cuites (nécessite Pillow) :
   ```bash
   python3 godot-projet-x/labo/tools/bake_mocap_2d.py --preview /tmp/mocap_bake_check.png
   ```

## Crédits des clips CMU inclus (domaine public)
- `idle.bvh` : CMU `140_06` (*Idle* — posture debout détendue / respiration)
- `walk.bvh` : CMU `02_01` (marche naturelle)
- `run.bvh` : CMU `09_01` (sprint athlétique)
- `jump_rise.bvh`, `jump_fall.bvh`, `land.bvh` : CMU `127_21` (*Run Jump Stop Run*)
- `double_jump.bvh` : CMU `127_25` (*Run Jump Over* — regroupement aérien)
- `dodge.bvh` : CMU `127_29` (*Run Duck Underneath* — esquive rasante)
- `skid.bvh` : CMU `127_05` (*Run to Quick Stop* — freinage actif)
- `strike.bvh`, `aim_hold.bvh` : CMU `135_09` (*Oiduki* — fente martiale karaté)
- `parry.bvh` : CMU `135_10` (*Syutouuke* — parade / garde karaté)
- `throw.bvh` : CMU `113_24` (*Throw* — lancer athlétique complet)
