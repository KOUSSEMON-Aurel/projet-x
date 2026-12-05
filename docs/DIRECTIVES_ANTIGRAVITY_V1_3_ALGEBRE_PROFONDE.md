DIRECTIVES ANTIGRAVITY V1.3 — Algèbre Profonde (Curseur 7/10) & Grand Domaine Metroidvania (10 Salles)

Date : 5 décembre 2026Statut : DOCUMENT MAÎTRE V1.3 (remplace le périmètre court de 5 salles du Jalon 1 — le Jalon 2 Géométrie et la transformation 2C restent STRICTEMENT GELÉS jusqu'à validation humaine complète de V1.3a puis V1.3b)Base Git cible : branche godot/projet-x depuis le commit validé V1.2c (d51ecc0)Objectif fondamental : transformer le Domaine Algèbre d'un couloir d'action de 5 salles en un vrai premier biome Metroidvania de 10 salles interconnectées (~10–15 min de jeu) où lire et manipuler les règles mathématiques en temps réel donne un avantage tactique massif (Curseur 7/10) sans jamais bloquer un joueur très adroit.

0. Règles Permanentes & Acquis V1.2c à Préserver Intégralement

Toutes les lois d'AGENTS.md (V1.2c) restent strictement obligatoires :

Héros 2B 100 % Piste B 2D + Touche A validés : ne pas regénérer ni altérer les 12 états / 26 frames Piste B (hero_frames_2b_pure.tres) ni les rubans organiques courts + InkWispsParticles. Conserver l'architecture set_hero_form() prête pour la transformation 2C sans l'implémenter encore.

Zéro _draw(), zéro outline artificiel 1,5 px, zéro son synthétique sinus (_synth_*) : 100 % assets rendus proprement (Blender Cycles HD pour les nouveaux ennemis/architectures 2.5D, LUT cohérente sur les fonds 1B) et 100 % samples audio réels CC0 dans res://assets/audio/ avec LICENSES.md.

Zéro texte tutoriel : toute nouvelle règle (armure +, inversion −(−x)=+x, lien = sur 2x, balance à contrepoids, soin par Résonance) se comprend par le feedback visuel, sonore et physique (5A / 5B / 5C), jamais par des pop-ups explicatifs.

Règle Drive stricte : zéro upload d'images ou de vidéos sur Google Drive — toutes les captures et vidéos .mp4 restent en local (captures-godot-v1-3a/, captures-godot-v1-3b/), et seule la revue de code Markdown consolidée est synchronisée dans Game/src-review/godot4/.

Entretien technique V1.2c à intégrer dès V1.3a : supprimer les fonctions mortes héritées de l'ancien Skeleton2D dans tools/build_scenes.gd (_make_bone, _attach_limb_sprite, _populate_hero_animations), vérifier le confort de tous les sauts humains (marge >= 25 px par rapport au saut max), et maintenir 0 fuite ObjectDB sur 100 % des suites de tests.

1. Le Curseur 7 / 10 (« Tactique & Exigeant ») — Les Maths au Cœur du Combat

Principe directeur : chaque ennemi, mini-boss et boss reste battable en mêlée pure par un joueur très adroit, mais bourriner sans lire les lois est long, risqué et punitif ; à l'inverse, lire les signes, parer, inverser ou relier par = procure une récompense physique et sonore immédiate (explosion = 0, bris d'armure, dégâts partagés ×1,5).

1.1 Matrice de Combat Tactique (Algèbre 7/10)

Entité / Mécanique

Si le joueur bourrine en mêlée pure (dur mais faisable)

Si le joueur exploite la règle algébrique (avantage décisif)

Bélier-Somme Blindé (+)

Armure frontale blanc craie renforcée : coups frontaux réduits à 40 % des dégâts, zéro recul, son métallique sourd (armor_ricochet.ogg) et charge punitive. Demande d'esquiver dans le dos sur 8–10 coups.

Tout impact − (Impulsion 3C ou projectile − paré/renvoyé) déclenche Annulation = 0 : l'armure saute net, −65 % PV immédiats + onde de choc qui étourdit les ennemis proches pendant 1,1 s.

Faucheur-Inverseur (−)

Maintient sa distance (260–440 px), tire des salves rythmées et recule dès qu'on s'approche : chasse exigeante en l'air.

Parade 3A sur sa lame : renvoie le tir à 2× vitesse + absorbe −. Impulsion − sur lui (−(−x) = +x) : inverse sa polarité en blanc +, coupe sa lévitation, l'écrase au sol étourdi (1,6 s) et le rend vulnérable à une Annulation = 0.

NOUVEAU — Le Multiplicateur (2x)

Colosse lourd (135 PV). Dès qu'il passe sous 60 % PV, il se divise en 2 clones synchronisés (x + x) rapides et agressifs à gérer simultanément.

Poser Construction = entre les deux clones trace un lien lumineux d'égalité actif : dégâts partagés ×1,5 — frapper un seul clone inflige les dégâts aux deux et les fait s'effondrer ensemble.

NOUVEAU Mini-Boss — Le Binôme (+x lié à −b)

Deux duellistes agiles reliés par un fil d'égalité =. Si leurs PV divergent de plus de 25 %, le lien transfère de l'énergie, soigne légèrement le plus faible et enrage le duo.

Garder leurs barres équilibrées, provoquer leur collision via Impulsion − (choc = 0 massif) ou poser Construction = pour partager les dégâts et briser le lien d'un coup.

Boss — L'Équation Souveraine (Refonte 3 Phases)

Frapper un seul côté sans compenser penche la balance, blinde ce côté (−60 % dégâts) et déclenche une contre-attaque rapide du côté opposé. Survivre en mêlée pure demande une exécution quasi parfaite sur un long duel.

Lire l'équilibre + Transposition Phase 2 (+x = −a ↔ −x = +a) : Impulsion − sur le bras actuellement + fracasse sa posture (Annulation = 0 massive) ; Impulsion − sur le bras actuellement − déclenche −(−) = + (surcharge dangereuse qui libère une onde de choc à esquiver/parer !).

1.2 Gestion de la Vie, Soin à Risque & Récompense de Parade

Persistance des PV entre salles : le héros conserve ses 5 éclats de vie entre les salles (pas de soin automatique aux transitions). Les Sanctuaires 0 (Alg03, Alg09) restent les seuls points de soin gratuit + sauvegarde de checkpoint.

Soin à Risque par Résonance : nouvelle action tactique (maintenir la touche Soin / Concentration H / R / LB+RT ou maintien 0,75 s de C / Focus quand Résonance == 100 %) qui immobilise le héros brièvement dans un halo blanc calme et dépense 100 % Résonance pour restaurer +2 PV (interrompu si touché). Crée un vrai dilemme permanent entre soin et Construction =.

Parade 3A valorisée : réussir une parade recharge immédiatement +1 charge d'Impulsion 3C et +35 % de Résonance (récompense le jeu actif et nerveux).

Évolution permanente secrète : trouver le Théorème d'Équilibre dans Alg06_ChambreDuTheoreme porte max_impulse_charges de 2 à 3 de manière permanente (sauvegardé dans SaveManager, 3ᵉ losange champagne affiché sur le HUD).

1.3 Vraie Balance à Contrepoids (EqualityBalancePair v2 — Fin de l'Ascenseur Gratuit)

Corriger définitivement le comportement « ascenseur » d'Alg01_Seuil :

Physique réelle de levier = : monter sur PlatformA fait descendre A sous le poids du héros pendant que B monte exactement de la même hauteur (Δy_B = −Δy_A) en mode égal, avec un léger amorti qui laisse 1,1 s de fenêtre pour bondir de A vers B en hauteur ; frapper A vers le bas (pogo ou frappe lourde) donne une impulsion sèche qui catapulte B au sommet.

Impossibilité de tricher en attendant : rester immobile sur A maintient A en position basse — le joueur DOIT utiliser le transfert physique entre les deux plateaux (ou le mode inversé a = −b → a = +b dans Alg04) pour franchir l'obstacle.

2. Architecture du Grand Domaine Algèbre — 10 Salles Interconnectées (Metroidvania 2D)

Fini la ligne droite de 5 salles. Le domaine s'organise autour d'un grand puits vertical central (Alg03_PuitsDesBalances) reliant deux branches (Haute = Réflexion 5C, Basse = Combat 2x), une salle secrète de maîtrise, des raccourcis ouvrables de l'autre côté, un Mini-Boss et le Boss 3 Phases.

2.1 Topologie & Liaisons des 10 Salles (Carte 2D Multi-Strates)

#

Salle (res://world/rooms/)

Dimensions

Strate / Position Carte 2D

Connexions Bidirectionnelles

Rôle, Mécanismes & Contenu Clé

0

OriginCore.tscn

1800×900

Centre (X=5, Y=1)

Ouest ↔ Alg01_Seuil

Hub central aux 4 Sceaux + Belvédère de Superposition (solidifié après Alg10).

1

Alg01_Seuil.tscn

1800×800

Surface (X=4, Y=1)

Est ↔ OriginCore ; Ouest ↔ Alg02_ParvisDesSignes

Vraie découverte 5A : balance à contrepoids réelle (A descend, B monte) devant le monolithe =. Impossible à contourner ni à franchir en attendant immobile sur A. Parabole surfable + entrée Carnet alg_balance_pair.

2

Alg02_ParvisDesSignes.tscn

2000×840

Surface (X=3, Y=1)

Est ↔ Alg01_Seuil ; Ouest ↔ Alg03_PuitsDesBalances

Combat asymétrique 7/10 : relief à 2 étages + courbe sinusoïdale surfable. 2 Béliers + blindés + 1 Faucheur −. Met immédiatement en valeur le contraste entre bourrinage (ricochet 40 %) et Annulation = 0 / inversion −(−x)=+x.

3

Alg03_PuitsDesBalances.tscn

1600×1440

Puits Vertical (X=2, Y=0..2)

Est-Milieu ↔ Alg02 ; Ouest-Haut ↔ Alg04 ; Ouest-Bas ↔ Alg05 ; Est-Haut (raccourci/accès haut) ↔ Alg06 ; Ouest-Milieu (porte raccourci verrouillée côté Ouest) ↔ Alg07

Carrefour Metroidvania vertical : wall-jumps, courbes en cascade, Sanctuaire 0 (Checkpoint 1) au palier central, et 2 portes de raccourci visibles qui s'ouvriront depuis le Viaduc (Alg07) et l'Antichambre (Alg09).

4

Alg04_GalerieDesSignes.tscn

1920×840

Branche Haute (X=1, Y=0)

Est ↔ Alg03 (Haut) ; Ouest ↔ Alg07_ViaducDesTermes (Haut)

Énigme systémique 5C en 2 temps (non contournable) : un Inverseur de Flux − repousse le héros et une balance inversée (a = −b) bloque la traversée. Il faut absorber −, inverser le pivot = en a = +b, puis transférer l'élan du contrepoids (ou poser Construction =) pour atteindre la sortie Ouest.

5

Alg05_FosseDesFacteurs.tscn

2000×880

Branche Basse (X=1, Y=2)

Est ↔ Alg03 (Bas) ; Ouest ↔ Alg08_TribunalDuPivot (Bas)

Fosse de combat & introduction du 2x : arène encaissée à plateformes hautes et courbes de vitesse. Premier Multiplicateur 2x (split en 2 clones x à 60 % PV) + 1 Faucheur −. Récompense l'usage de Construction = (dégâts partagés ×1,5).

6

Alg06_ChambreDuTheoreme.tscn

1600×900

Alcôve Secrète (X=3, Y=0)

Ouest ↔ Alg03 (Est-Haut, accessible par wall-jump + dash précis)

Salle Secrète Optionnelle (Défi de maîtrise) : parcours tendu sans ennemi banal (surf rapide, pogo sur projectiles d'émetteur −, inversion en l'air sur balance inversée). Récompense permanente : Stèle du Théorème d'Équilibre (max_impulse_charges passe de 2 à 3 + entrée secrète Carnet).

7

Alg07_ViaducDesTermes.tscn

2400×900

Viaduc Ouest (X=0, Y=0..1)

Est-Haut ↔ Alg04 ; Sud ↔ Alg08_TribunalDuPivot ; Est-Milieu (levier raccourci) ↔ Alg03

Grande traversée nerveuse : long viaduc suspendu mêlant balances à contrepoids, courbes surfables et escouade mixte (+ blindé + − + 2x). Au bout, un Pivot-Raccourci = déverrouille définitivement le retour direct vers le Sanctuaire du Puits (Alg03).

8

Alg08_TribunalDuPivot.tscn

1800×840

Tribunal (X=0, Y=2)

Nord ↔ Alg07 ; Est ↔ Alg05 ; Ouest ↔ Alg09_Antichambre

Mini-Boss — Le Binôme (+x lié à −b) : porte verrouillée durant le combat. Duo chorégraphié relié par un fil d'égalité =. Vaincre Le Binôme déverrouille la voie vers l'Antichambre et enregistre l'entrée Carnet miniboss_binomial.

9

Alg09_Antichambre.tscn

1400×760

Sanctuaire Final (X=-1, Y=2)

Est ↔ Alg08 ; Ouest ↔ Alg10_AreneSouveraine

Respiration & Sanctuaire 0 (Checkpoint 2) : salle silencieuse monumentale avant le boss, grandes balances oscillant dans la brume.

10

Alg10_AreneSouveraine.tscn

1800×840

Arène Finale (X=-2, Y=2)

Est ↔ Alg09 (barrière verrouillée durant le duel)

Boss L'Équation Souveraine (3 Phases) : parabole centrale + 2 perchoirs. Victoire : silence 0,45 s + accord piano + Onde d'Axiome (ALGEBRA éveillé) + raccourci lumineux/retour vers OriginCore (1ᵉʳ Sceau allumé + Belvédère solidifié).

Invariant Voie Libre garanti : le joueur peut atteindre Alg08 et Alg10 aussi bien par la Branche Haute (Alg03 → Alg04 → Alg07 → Alg08) que par la Branche Basse (Alg03 → Alg05 → Alg08), et zéro Nœud de Superposition n'est requis pour finir le Domaine Algèbre.

3. Plan d'Exécution Strict en 2 Sous-Étapes (Anti-Bâclage)

Antigravity DOIT exécuter V1.3a complètement, passer tous les tests et livrer la vidéo + la revue de code pour validation humaine d'Aurel AVANT de commencer V1.3b.

SOUS-ÉTAPE V1.3a — « Profondeur Tactique 7/10, Nouveaux Ennemis & Boss 3 Phases »

Objectif : verrouiller la profondeur mathématique, les nouveaux ennemis (2x, Le Binôme), la vraie balance à contrepoids et le Boss 3 Phases sur les salles existantes / une arène de test dédiée avant d'étendre la carte à 10 salles.

1. Nettoyage & Préparation

Supprimer les fonctions mortes Skeleton2D dans tools/build_scenes.gd (_make_bone, _attach_limb_sprite, _populate_hero_animations).

Étendre SaveManager (core/save_manager.gd) pour supporter opened_shortcuts: Array, defeated_minibosses: Array, max_impulse_charges: int (défaut 2, passe à 3 avec le Théorème secret) et hero_hp: int persistant entre salles.

2. Refonte Mécanique 7/10 (entities/, world/, core/)

EqualityBalancePair v2 (world/mechanisms/equality_balance_pair.gd) : implémenter la vraie physique de contrepoids (A descend quand le héros est dessus, B monte d'autant avec amorti 1,1 s ; frappe/pogo sur A catapulte B). Adapter Alg01_Seuil pour que le joueur doive réellement utiliser le transfert A → B pour franchir le monolithe =.

MobPlus blindé (+) & MobMinus inversible (−) (entities/mobs/mob_glyph.gd) :

MobPlus : armure frontale active au spawn (halo/plaque craie nette sur l'avant). Mêlée frontale = 40 % dégâts + ricochet visuel/sonore (armor_ricochet.ogg) ; mêlée dans le dos = 100 % dégâts ; Impulsion − ou projectile − renvoyé = Annulation = 0 (armure détruite + −65 % PV + onde de choc étourdissante 1,1 s).

MobMinus : Impulsion − sur lui déclenche Inversion de Polarité −(−x) = +x (bascule visuelle en blanc +, chute au sol étourdi 1,6 s, son polarity_flip.ogg, devient alors éligible à une Annulation = 0).

Héros (hero_controller.gd) : persistance des PV entre transitions, bonus Parade (+1 charge Impulsion, +35 % Résonance), et Soin à Risque (maintenir C / H pendant 0,75 s à 100 % Résonance → dépense 100 % Résonance pour +2 PV, annulé si coup reçu, VFX halo calme + heal_resonance.ogg).

NOUVEAU — Le Multiplicateur (2x) (entities/mobs/mob_multiplier.gd + asset Blender Cycles HD) :

Silhouette sculpturale obsidienne/craie portant un 2x extrudé propre (zéro _draw()).

À <= 60 % PV, se divise en 2 clones x indépendants (split_2x.ogg) qui attaquent en duo.

Si une Construction = est posée à proximité des 2 clones (rayon <= 320 px), un fil doré d'égalité les relie automatiquement et applique dégâts partagés ×1,5 à chaque coup sur l'un des deux.

NOUVEAU — Mini-Boss Le Binôme (+x lié à −b) (entities/boss/miniboss_binomial.gd + assets Blender Cycles HD) :

Deux entités rapides (+x blanc craie, −b or champagne) reliées par une barre/fil d'égalité tendu.

Règle d'équilibre du duo : si |hp_x - hp_b| > 25 %, le lien pulse en rouge-ambre, transfère 12 PV et accélère leurs attaques pendant 4 s.

Contre-jeux : les équilibrer, projeter −b sur +x par Impulsion − pour provoquer un choc = 0 qui les étourdit tous les deux, ou poser Construction = pour partager les dégâts.

Refonte Boss L'Équation Souveraine (3 Phases — boss_sovereign_equation.gd) :

Phase 1 (100 % → 60 % PV) : frapper 3 fois de suite le même bras sans compenser fait pencher la balance, blinde ce bras (−60 % dégâts, plaque lumineuse visible) pendant 4,5 s et déclenche immédiatement une contre-attaque rapide du bras opposé.

Phase 2 (60 % → 20 % PV) : Transposition dynamique (+x = −a ↔ −x = +a) avec vraie règle de signe :

Impulsion − sur le bras actuellement + → Annulation = 0 (dégâts massifs ×2,2, gros tilt, étourdissement bref du bras).

Impulsion − sur le bras actuellement − → Surcharge −(−) = + (boss_overload_neg.ogg, le bras s'embrase et libère une onde de choc rapide à esquiver/parer !).

Phase 3 (20 % → 0 % PV — Isolation Finale) : les deux bras externes se verrouillent/résorbent en orbite serrée autour du cœur = exposé ; tempo plus rapide (Fauchages courts + piqué du 2 + charges parables), couche musicale CC0 d'intensité boss_phase3_layer.ogg, jusqu'au coup de grâce final.

3. Audio CC0 V1.3a (FFmpeg + LICENSES.md)

Ajouter et post-traiter (< 5 ms latence, normalisés -3 dBFS) les 6 nouveaux samples CC0 : armor_ricochet.ogg, polarity_flip.ogg, split_2x.ogg, heal_resonance.ogg, boss_overload_neg.ogg, boss_phase3_layer.ogg (boucle croisée propre superposée en Phase 3 / Mini-Boss).

4. Tests & Livrables Obligatoires V1.3a (Porte de Validation avant V1.3b)

Ajouter les nouveaux tests comportementaux dans tests/adversarial_playtest.gd :

test_balance_counterweight_v2 : rester immobile sur PlatformA dans Alg01 fait descendre A (ne monte JAMAIS en ascenseur) ; transférer vers B permet de franchir le monolithe.

test_mob_plus_armor_and_cancel : mêlée frontale sur MobPlus = 40 % dégâts ; Impulsion − casse l'armure et retire >= 60 % PV.

test_mob_minus_polarity_flip : Impulsion − sur MobMinus inverse son signe en + (−(−x)=+x) et l'écrase au sol étourdi.

test_multiplier_2x_split_and_eq_link : 2x se dédouble à <= 60 % PV ; Construction = relie les 2 clones et partage les dégâts (×1,5).

test_boss_3_phases_and_7_of_10_advantage : vérifie la sanction de blindage Phase 1, la surcharge −(−)=+ en Phase 2 si on tire − sur un bras −, l'entrée réelle en Phase 3 (Isolation), et vérifie que le bot tactique (lisant les signes) bat le boss au moins 1,8× plus vite que le bot mêlée pure (les deux restant gagnables).

test_miniboss_binomial : vérifie le transfert d'énergie sur déséquilibre > 25 % et la défaite propre de Le Binôme.

Livrables V1.3a (en local + code Drive, puis PAUSE pour Go humain d'Aurel) :

0 erreur console, 0 fuite ObjectDB, 100 % PASS sur run_v1_tests.gd + adversarial_playtest.gd.

En local (captures-godot-v1-3a/) : 5 captures Vulkan live (Alg01 contrepoids, MobPlus blindé vs = 0, 2x dédoublé lié par =, Mini-Boss Le Binôme, Boss Phase 3 Isolation) + vidéo projet_x_v1_3a_combat_boss_check.mp4 (45–60 s avec audio CC0).

Push GitHub + synchronisation de GODOT4_CODE_REVIEW_V1_3A.md dans Game/src-review/godot4/ sur Drive (zéro image/vidéo sur Drive).

SOUS-ÉTAPE V1.3b — « Grand Domaine Algèbre (10 Salles Metroidvania), Carte 2D & Finitions »

(NE PAS DÉMARRER avant le Go explicite d'Aurel sur V1.3a)

1. Variations Atmosphériques & Architecture 2.5D

Générer 3 déclinaisons LUT/atmosphère cohérentes à partir de bg_algebra_1b_master.jpg (dans assets/sprites/bg/) pour marquer la progression spatiale :

bg_algebra_threshold.png (Seuil / Parvis : arches lumineuses et balance céleste lisible),

bg_algebra_depths.png (Puits / Fosse 2x : brume plus dense et profonde, teinte obsidienne légèrement plus froide),

bg_algebra_viaduct.png (Viaduc / Tribunal / Arène : arches monumentales hautes à rehauts or champagne).

Utiliser le kit 2.5D validé (ogives sobres, dalles biseautées, piliers) sans aucun artefact de coin ni moignon coupé.

2. Construction des 10 Salles & WorldManager 4 Directions

Étendre WorldManager pour gérer proprement les transitions edge_west, edge_east, edge_north, edge_south (y compris paliers multiples du puits vertical Alg03 via des RoomTransitionZone nommées exit_id -> target_room:target_spawn).

Construire les 10 salles de la Section 2.1 (OriginCore + Alg01 à Alg10) avec :

2 Sanctuaires 0 (Alg03 et Alg09) sauvegardant la position + restaurant les 5 PV.

Raccourci persistant Alg07 ↔ Alg03 activé par un Pivot = côté Viaduc et sauvegardé dans SaveManager.opened_shortcuts.

Énigme 5C non-contournable en 2 temps dans Alg04_GalerieDesSignes (Inverseur de flux − + balance a = −b).

Salle secrète Alg06_ChambreDuTheoreme avec Stèle du Théorème d'Équilibre (débloque définitivement la 3ᵉ charge d'Impulsion max_impulse_charges = 3 + 3ᵉ losange champagne sur le HUD).

Arène du Mini-Boss Le Binôme dans Alg08_TribunalDuPivot et Boss 3 Phases dans Alg10_AreneSouveraine.

3. Carnet de Terrain v2 — Carte 2D Metroidvania & 12 Lois

Remplacer la carte linéaire 1D de CarnetOverlay.tscn par une vraie Carte 2D multi-strates (Haut / Milieu / Bas) affichant les 10 salles à leurs coordonnées (X, Y) réelles, les couloirs horizontaux et verticaux, les raccourcis (pointillés si fermés, or champagne si ouverts), les icônes de Sanctuaires 0, l'icône Secrète (si découverte), le losange blanc sur la salle actuelle et les 4 Sceaux du Cœur.

Enrichir NotebookCatalog à 12 lois observables (avec pagination propre 2×3 sur 2 pages ou grille 3×4 sans aucun débordement) : alg_balance_pair, prop_invert, armor_cancel_zero, polarity_double_neg, construct_equality, multiplier_link_2x, systemic_invert_bridge, miniboss_binomial, secret_theorem_charges, resonance_heal_choice, boss_sovereign_equation, axiom_wave_algebra.

4. Validation Anti-Softlock & Livrables Finaux V1.3b

Ajouter les invariants V1.3b dans run_v1_tests.gd et adversarial_playtest.gd :

Graphe complet des 10 salles connecté bidirectionnellement (chaque RoomTransitionZone pointe vers un spawn existant et réciproque).

Voie Libre traversable jusqu'à Alg10 aussi bien via la Branche Haute (Alg04 → Alg07) que la Branche Basse (Alg05 → Alg08) avec awakened_domains vide.

Persistance JSON complète (sauver après ouverture du raccourci Alg07, victoire Le Binôme et obtention du Théorème Secret 3 charges, recharger, vérifier 100 % de l'état restauré).

0 erreur console, 0 fuite ObjectDB, 0 _draw(), 0 sinus audio, ~60 FPS Vulkan.

Enregistrer en local (captures-godot-v1-3b/) :

6 captures Vulkan live (Alg03 Puits vertical + Sanctuaire, Alg04 énigme 2 temps, Alg05 Fosse 2x, Alg06 Stèle Théorème 3 charges, Alg08 Mini-Boss Le Binôme, Carnet v2 Carte 2D complète).

1 playthrough live Vulkan complet de 60–75 s avec audio CC0 (projet_x_v1_3b_algebre_complete.mp4).

Push GitHub + synchronisation de GODOT4_CODE_REVIEW_V1_3B.md dans Game/src-review/godot4/ sur Drive (zéro image/vidéo sur Drive).

Rester en pause avant le Jalon 2 (Domaine Géométrie + Transformation 2C) en attendant le verdict final d'Aurel.
