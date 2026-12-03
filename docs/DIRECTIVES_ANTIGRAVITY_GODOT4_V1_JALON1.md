# **DIRECTIVES ANTIGRAVITY V1 — Bible Officielle & Plan d'Exécution de A à Z (Godot 4 · Voie A)**

Date : 3 décembre 2026  
Statut : DOCUMENT MAÎTRE OFFICIEL V1 (consolide et remplace toutes les notes Phaser 4 et les directives de sprint antérieures)  
Moteur & Pipeline : Godot 4 (Vulkan Forward+ · GDScript · Voie A : Assets Blender/SVG HD \+ Skeleton2D \+ AnimationPlayer \+ TileMapLayer \+ Path2D \+ Line2D \+ GPUParticles2D \+ Shaders GLSL \+ WorldEnvironment Glow HDR calibré)  
Branche Git cible : godot/projet-x (depuis le commit validé Sprint 1.5)

# **0\. Synthèse de l'ADN & Règles d'Or Non Négociables**

Projet X fusionne trois piliers complémentaires, chacun gouvernant une couche précise du jeu :

* **Animation vs. Math** : la matière physique vivante. Les ennemis, les boss et les mécanismes sont des entités articulées dont les symboles mathématiques forment le squelette et les armes. Les règles provoquent des réactions physiques immédiates et mémorables (inversions de trajectoire, équilibres, annulations \= 0).  
* **Dead Cells** : le tempo nerveux, les combos secs, la parade/absorption gratifiante, les impacts violents (hitstop court, trauma shake, shockwave) et la fluidité sans temps mort.  
* **Hollow Knight** : l'exploration silencieuse sans tutoriel textuel, le pogo bounce généreux, les boss lisibles à danser autour et la gravité monumentale d'un monde interconnecté autour d'un Cœur scellé.

Les quatre garde-fous absolus (valables du Jalon 1 jusqu'à la fin de la V1) :

* **Zéro calcul mental imposé** : le joueur observe, pare, absorbe, inverse ou construit en temps réel ; le moteur calcule et résout tout visuellement et physiquement.  
* **Zéro boîte de texte tutoriel** : toutes les règles se découvrent par l'environnement silencieux (5A), les télégraphies rapides de moins d'une seconde en combat (5B) et les interactions transversales (5C).  
* **Zéro dessin procédural via \_draw(), draw\_line() ou draw\_rect()** pour le héros, les mobs, les boss ou les plateformes : 100 % Voie A (assets Blender/SVG HD anti-crénelés \+ TileMapLayer \+ Skeleton2D/AnimationPlayer).  
* **Zéro boîte octogonale et zéro WordArt flottant pour les boss** : chaque boss possède une vraie anatomie sculpturale d'encre et de craie propre à son domaine.

# **1\. Récapitulatif Verrouillé des 7 Piliers du Jeu (Décisions Finales)**

## **1.1 Direction Artistique « Encre, Craie & Focus » (1C)**

Règle stricte : 3 Couches, 2 Accents Max (jamais de soupe néon arc-en-ciel ni de jaune citron fluo).

* **Fond** : obsidienne mat (\#07090F) avec dégradé atmosphérique et parallaxe monumentale propre au domaine (opacité 12 à 16 % en exploration ; recule et s'assombrit de \-50 % en Focus Combat pendant qu'une fine grille réactive locale s'allume sous les pas et les impacts).  
* **Premier plan** : monolithes obsidienne à arête supérieure blanc craie net (\#F2F5FA), sans répétition de briques ni artefacts sur les bords.  
* **Glow HDR (WorldEnvironment) verrouillé** : glow\_hdr\_threshold \= 1.15, glow\_intensity \= 0.34, glow\_bloom \= 0.08.  
* **Accents par domaine (1 seul accent actif \+ le héros)** :  
  * L'Origine : Blanc argenté (\#E6ECF5)  
  * Algèbre : Or pâle champagne (\#E6C67A)  
  * Géométrie : Cyan ardoise (\#6EC6E6)  
  * Suites : Corail ambre (\#E0846C)  
  * Analyse & Fonctions : Émeraude clair (\#6ED6A8)  
* **Code couleur universel Algèbre** : Blanc craie \= Positif (+) / Brut ; Or champagne \= Négatif (−) / Parable / Inversible.

## **1.2 Le Héros « L'Inconnu qui se Résout » (2B \+ 2C Évolutif)**

* Silhouette d'encre calligraphique fluide (pièces Blender HD avec contour blanc fin continu anti-crénelé \+ contre-jour lunaire dorsal pour lisibilité parfaite), pose idle d'escrimeur relâchée, cape Line2D 12 segments souple, noyau tête en losange creux (◇) proportionné.  
* **État vierge** (aucune propriété absorbée) : noyau blanc creux ; slashs, dashs et pogos en encre blanche pure (zéro notation mathématique).  
* **État actif** (propriété absorbée dans le noyau) : le noyau affiche discrètement le symbole et la teinte du domaine ; les actions déclenchent pendant 0.30s les épures 2C propres à ce domaine :  
  * Algèbre : crochets \[ \] et double compas champagne.  
  * Géométrie : arcs de compas, angles droits 90° et axes de symétrie cyan.  
  * Suites : échos géométriques espacés derrière le mouvement (1, 1, 2, 3\) corail.  
  * Analyse : courbes tangentes et ondes prolongeant le geste émeraude.

## **1.3 Les 4 Verbes de Combat (3A \+ 3B \+ 3C — 0 ms de latence, zéro ramassage)**

* **Attaque Rapide** (Clic Gauche / J / X manette) : combo martial 3 coups \+ visée 4 directions \+ pogo bounce vers le bas (reset dash sur pogo). Remplit la Résonance.  
* **Parade / Absorption 3A** (Clic Droit / K / LB) : fenêtre vive (0.24s) qui pare un tir ou une charge physique, étourdit l'attaquant et absorbe sa propriété dans le noyau losange (avec lien lumineux).  
* **Impulsion 3C** (E / pouce souris / U / V / Y manette) : touche fixe unique avec cooldown court (0.35s) qui applique la propriété stockée sans vider le noyau, aussi bien sur les ennemis que sur le décor (5C).  
* **Construction 3B** (F ou A AZERTY / I / RT manette) : à 100 % Résonance, pose instantanément une structure physique du domaine (Algèbre : barre \= solide qui renvoie les tirs, relie 2 cibles et sert de tremplin pogo).

## **1.4 Boss & Mobs Uniques par Domaine (4C)**

Chaque domaine possède un boss à la formation et à la boucle de combat totalement distinctes :

* **Algèbre — L'Équation Souveraine** : cœur mécanique \= (astrolabe \+ aiguille pivot \+ 2 lames effilées) \+ deux bras-gardiens asymétriques (+x blanc, −a champagne) \+ couronne-dague 2\. Duel d'équilibre (Slam, Fauchage du \=, Charge de compensation parable, Transposition Phase 2 avec inversion des signes \+ effondrement vulnérable 2.5s).  
* **Géométrie — Le Compas / Le Miroir** : zéro essaim ; un point trace un cercle au compas puis le boss se déplie en origami tranchant. Escrime ultra-rapide (Mantis Lords) à travers des axes miroirs.  
* **Suites — La Récurrence** : le vrai Boss-Essaim ; démarre en unité 1, absorbe 1, 2, 3, 5, 8 pour bâtir un colosse articulé à tête Σ dont les maillons se détachent si on brise la chaîne.  
* **Analyse — L'Intégrale** : les courbes du décor s'arrachent autour d'une grande faux ∫. Combat sur sol déformable où l'aire sous la courbe se charge et explose.  
* **Boss Final (Cœur de L'Origine) — L'Équation Totale** : synthèse grandiose des 4 domaines \+ phase secrète Vraie Fin débloquée par les Superpositions.

## **1.5 Apprentissage & Réflexion (5A \+ 5B \+ 5C \+ Carnet)**

* **5A (Exploration)** : règle exposée sans danger ni texte dans le décor (ex. plateformes liées par \=).  
* **5B (Combat \< 1s)** : télégraphies géométriques fines 0.45s avant l'impact pour esquiver, parer ou retourner la géométrie.  
* **5C (Systémique)** : toute propriété absorbée fonctionne sur les ennemis et sur les mécanismes de salle (ex. Impulsion − sur une balance \= inversée pour aligner un pont).  
* **Carnet de Terrain** (Tab / M) : grille de cartes 2x3 propre avec carte nommée du Continuum, mini-schéma animé, règle intuitive en 1 ligne et note mathématique discrète en italique.

## **1.6 Architecture du Monde — Continuum Stratifié & Superpositions (6A \+ 6B)**

Zéro portail magique, zéro salle-frontière cloisonnée. Monde continu centré sur L'Origine (0) en 3 Strates extensibles (DomainId ouvert à N domaines post-V1, mais V1 verrouillée sur 4 Domaines Fondateurs \+ L'Origine) :

* **Centre** : L'Origine (0) abritant dès la minute 1 le Cœur scellé du Boss Final (4 Sceaux visibles).  
* **Surface** : Algèbre (Ouest) et Géométrie (Est).  
* **Sous-sols** : Suites & Arithmétique (place post-V1 : Logique, Probabilités).  
* **Hauteurs** : Analyse & Fonctions (place post-V1 : Plan Complexe, Topologie).

Deux parcours, zéro blocage :

* **Voie Libre (Fin Normale)** : chaque domaine est 100 % terminable dans n'importe quel ordre avec sa seule loi interne ; vaincre les 4 Gardiens ouvre directement le Boss Final.  
* **Nœuds de Superposition (Combinaisons, Raccourcis & Vraie Fin)** : tracés en pointillés gris dormants sur des chemins optionnels ; vaincre un Gardien déclenche une Onde d'Axiome (awakened\_domains) qui les solidifie en trait plein dans tout le monde.

## **1.7 Audio Procédural Harmonique Doux (7C)**

Synthèse PCM douce quantifiée sur la gamme consonante du domaine (zéro bip brut), nappe ambiante feutrée, plafond de 2 voix rythmiques ennemies simultanées, micro-cooldown 60 ms sur les impacts, silence absolu de 0.45s suivi d'un accord pur sur victoire de boss / Onde d'Axiome.

# **2\. ÉTAPE PRÉALABLE OBLIGATOIRE — Patch 1.5b (Audit Code Sprint 1.5)**

À exécuter et tester avant de créer la moindre nouvelle salle du Jalon 1\. Ces 4 correctifs proviennent de la revue technique du Sprint 1.5 :

| ID | Fichier(s) | Problème identifié | Correctif obligatoire |
| :---- | :---- | :---- | :---- |
| FIX-1 (Critique) | core/arena\_juice.gd \+ arenas/ | trigger\_hitstop() passe Engine.time\_scale \= 0.03, mais \_process(delta) décrémente \_hitstop\_timer \-= delta qui est déjà multiplié par time\_scale (un hitstop de 36 ms gèle le jeu 1.2s, et 110 ms gèle 3.6s \!). | Calculer var real\_delta: float \= delta / maxf(Engine.time\_scale, 0.001) et décrémenter \_hitstop\_timer \-= real\_delta. Forcer Engine.time\_scale \= 1.0 dans set\_paused(), reset\_arena(), transitions de salle et mort du héros. |
| FIX-2 (Gameplay) | core/property\_system.gd \+ entities/hero/hero\_controller.gd | \_fire\_impulse() appelle consume\_property() : le noyau redevient vierge dès le 1er tir, coupant les épures 2C et empêchant d'emmener une propriété vers une énigme 5C dans la salle voisine. | La propriété absorbée reste persistante dans le noyau jusqu'à l'absorption d'une nouvelle propriété (ou reset de partie). Remplacer la consommation par un cooldown dédié d'Impulsion (\_impulse\_cd\_timer \= 0.35s). |
| FIX-3 (Ennemis) | entities/mobs/mob\_glyph.gd \+ nouveau projectile | MobPlus (+) et MobMinus (−) ont exactement le même comportement de charge au corps-à-corps ; aucun projectile ennemi n'existe encore pour valoriser la Parade 3A et le renvoi de tirs de la Construction \= (3B). | Garder la charge brutale sur MobPlus (Le Bélier-Somme, blanc craie). Transformer MobMinus (Le Faucheur-Inverseur, or champagne) en unité à distance lévitante qui maintient sa distance (260–420 px), incline son anneau orbital (télégraphie 0.45s) et tire une lame/orbe « − » lente et parable (3A) que la Construction « \= » (3B) ou Impulsion (3C) renvoie violemment (déclenchant Annulation \= 0 si elle touche un mob \+). |
| FIX-4 (Stabilité) | boss\_sovereign\_equation.gd \+ math\_audio\_engine.gd | Un coup cassant l'équilibre et passant sous 50 % PV simultanément écrase l'effondrement par \_start\_phase2\_transposition() ; un effondrement durant le tween de transposition ne tue pas le tween. De plus play\_hit() n'a pas de cooldown 60 ms. | Stocker \_transpose\_tween et le tuer proprement dans \_trigger\_collapse(). Si state \== COLLAPSED au passage sous 50 % PV, lever un flag \_pending\_phase2\_transpose \= true et lancer la transposition à la fin de l'effondrement. Ajouter un cooldown de 60 ms dans MathAudioEngine.play\_hit(). |

# **3\. PLAN D'EXÉCUTION V1 — JALON 1 : « L'Origine \+ Domaine Algèbre Complet »**

Une fois le Patch 1.5b validé, déployer le Jalon 1 dans l'ordre exact suivant :

## **3.1 Architecture Globale Continuum & Sauvegarde Locale**

Créer les singletons et gestionnaires propres dans res://core/ et res://world/ :

* `res://core/save_manager.gd` : sauvegarde locale JSON dans user://projet\_x\_v1\_save.json (version, current\_room\_id, checkpoint\_room\_id, checkpoint\_pos, visited\_rooms, awakened\_domains, absorbed\_property, discovered\_notebook, defeated\_bosses, reached\_secrets, deaths). Tests unitaires de sérialisation et désérialisation.  
* `res://core/notebook_catalog.gd` : catalogue pur des entrées du Carnet (alg\_balance\_pair, prop\_invert, prop\_balance, construct\_equality, systemic\_invert\_bridge, boss\_sovereign\_equation, axiom\_wave\_algebra), chacune avec id, domain, symbol, title, intuitive\_rule (1 ligne courte max), math\_note (italique discret) et diagram\_kind.  
* `res://world/WorldRoot.tscn` \+ `world_manager.gd` : gère le chargement continu bord-à-bord des salles sans portail (fondu ultra-rapide 0.14s ou glissement continu propre), conserve l'état du héros (PV, Résonance, propriété stockée), met à jour la caméra et l'audio du domaine, et expose les transitions edge\_west, edge\_east, edge\_north, edge\_south.  
* Conserver ArenaCombatLab.tscn accessible depuis le menu debug ou une scène séparée comme laboratoire de test rapide.

## **3.2 Écran Titre Sculptural (res://ui/TitleScene.tscn)**

Reprendre la composition asymétrique validée et la porter en qualité Godot 4 Voie A :

* **Colonne droite** : typographie serif pure « PROJET X », sous-titre champagne « É V E I L · A L G È B R E », séparation architecturale fine, menu navigable clavier/souris/manette avec sélection entre crochets \[ \] : Continuer (grisé si aucune sauvegarde), Nouvelle Équation, Commandes, Quitter.  
* **Colonne gauche** : le héros Voie A (pièces Blender HD \+ contour blanc continu \+ cape Line2D souple \+ noyau ◇) posé sur un socle d'obsidienne monolithique, avec parallaxe douce de balance céleste et d'astrolabe \+ particules d'encre organiques montantes.  
* **Sous-menu Commandes** propre (PC Clavier+Souris, PC 100 % Clavier, Manette).

## **3.3 Les 6 Salles Continues du Jalon 1 (Zéro Portail, Zéro Texte Tutoriel)**

| Salle | Scène & Dimensions | Domaine / Rôle | Contenu exact & Boucle de Gameplay |
| :---- | :---- | :---- | :---- |
| 0\. L'Origine | OriginCore.tscn (1800x900) | L'Origine (Blanc argenté) | Carrefour central ouvert. En parallaxe monumentale : le Cœur scellé de L'Équation Totale avec les 4 Sceaux (Ouest Algèbre, Est Géométrie, Bas Suites, Haut Analyse). Héros démarre en état vierge (noyau vierge). Sortie ouverte vers l'Ouest (Algèbre) ; 3 horizons scellés/futurs visibles vers Est, Bas et Haut. En hauteur à droite : 2 Nœuds de Superposition en pointillés gris dormants (required\_domain \= ALGEBRA) menant au Belvédère secret (Éclat de Résonance / stèle de fin de Jalon 1). |
| 1\. Seuil d'Algèbre | Alg01\_Seuil.tscn (1600x760) | Algèbre — Découverte silencieuse 5A | Transition douce vers l'accent Or champagne et la parallaxe de balances. Mécanisme EqualityBalancePair (2 plateformes liées par un grand fulcre « \= » sculptural Blender/SVG proprement centré sur son socle, zéro chevauchement). Sauter ou frapper A déplace immédiatement B avec lien lumineux et léger kick caméra. Grande courbe parabolique surfable dans le bassin. Enregistre silencieusement alg\_balance\_pair dans le Carnet. |
| 2\. Couloir d'Équilibre | Alg02\_Couloir.tscn (1920x800) | Algèbre — Combat 3A/3B/3C \+ 2C \+ 5B | Focus Combat 1C déclenché automatiquement. Combinaison de relief, 1 courbe sinusoïdale surfable Path2D et plateformes hautes. Rencontre des 2 archétypes distincts : 2 Béliers-Sommes (+) qui chargent et 1 Faucheur-Inverseur (−) à distance qui tire des lames parables. Lors de la toute première absorption de la partie, ralentir légèrement (+0.2s) le lien lumineux vers le noyau ◇ pour rendre le stockage évident sans texte. |
| 3\. Chambre des Signes | Alg03\_ChambreSignes.tscn (1680x800) | Algèbre — Réflexion Systémique 5C | Salle tactique mêlant plateforme haute et énigme silencieuse. Un pont-balance « \= » inversé empêche d'atteindre la corniche Ouest haute / alcôve secrète. Un émetteur géométrique calme (ou un Faucheur −) permet d'absorber − puis d'envoyer une Impulsion 3C directement sur le mécanisme « \= » : la balance bascule en mode égal, aligne les deux plateformes et ouvre un raccourci/récompense (enregistré systemic\_invert\_bridge dans le Carnet). |
| 4\. Antichambre du Pivot | Alg04\_Antichambre.tscn (1280x720) | Algèbre — Respiration & Checkpoint | Courte salle calme et monumentale avant le boss (zéro ennemi). Contient un Nœud d'Équilibre « 0 » au sol (sanctuaire minimaliste : s'y tenir ou appuyer sur E / Interaction restaure tous les PV, déclenche un accord doux \+ petite onde dorée et sauvegarde le point de réapparition). |
| 5\. Arène Souveraine | Alg05\_BossArena.tscn (1600x760) | Algèbre — Boss 4C L'Équation Souveraine | Grande arène sculptée avec parabole centrale, 2 perchoirs hauts et barrière dorée verrouillant la sortie Est pendant le duel. Entrée magnétique 1.2s \+ 4 attaques physiques (Slam, Fauchage du \=, Charge parable, Transposition Phase 2 \+ couronne-dague 2 \+ effondrement). Victoire : silence absolu 0.45s \+ accord résolu 7C \+ Onde d'Axiome (awakened\_domains ajoute ALGEBRA, enregistre boss\_sovereign\_equation et axiom\_wave\_algebra, déverrouille la sortie Est). |

**Validation du Retour (Climax du Jalon 1\)** : le joueur retraverse à pied vers L'Origine \-\> le conduit Ouest et le premier Sceau du Cœur central sont allumés en Or champagne, et les deux Nœuds de Superposition en pointillés de OriginCore.tscn sont solidifiés en plateformes lumineuses permettant d'atteindre le Belvédère secret.

## **3.4 Carnet de Terrain, Carte & Menu Pause (UI Propre)**

* **Carnet de Terrain** (`res://ui/CarnetOverlay.tscn`, touches Tab / M / Select) :  
  * Fond très opaque (0.95) qui masque complètement le HUD et la barre du boss lorsqu'il est ouvert.  
  * En haut : carte propre du Continuum montrant les 6 salles nommées (Boss, Antichambre, Signes, Couloir, Seuil, Origine) reliées par des traits fins, avec un losange blanc sur la salle actuelle et l'état des 4 Sceaux.  
  * En dessous : grille de cartes 2x3 (ou 2x4) sans aucun débordement ni décalage, chaque carte contenant son mini-diagramme vectoriel animé, son titre champagne, sa règle intuitive en 1 ligne et sa note mathématique en italique.  
* **Menu Pause** (Échap / Start) : Reprendre, Carnet, Commandes, Retour Écran Titre, Quitter (toujours avec Engine.time\_scale \= 1.0 garanti).

## **3.5 Outils de Validation Automatisée (Anti-Softlock)**

Créer un script de tests GDScript (`res://tests/run_v1_tests.gd`) exécutable en CLI headless qui vérifie :

* Tous les tests core/ (PropertySystem persistant \+ cooldown, CombatMath, SaveManager JSON, DomainRegistry).  
* Invariant Continuum Voie Libre : toutes les salles Alg01 à Alg05 sont connectées bidirectionnellement (zéro transition cassée) et traversables avec awakened\_domains vide.  
* Invariant Superposition : dans OriginCore, les nœuds dormants sont inactifs sans ALGEBRA et deviennent des plateformes solides actives une fois ALGEBRA éveillé.

# **4\. FEUILLE DE ROUTE V1 COMPLÈTE (Jalons 2, 3 et 4 — Après Validation « Go » du Jalon 1\)**

Ne pas commencer ces jalons avant validation complète des livrables du Jalon 1 :

## **Jalon 2 — Domaine Géométrie (Est de L'Origine)**

* Accent Cyan ardoise (\#6EC6E6), parallaxe grands compas/cercles, épures 2C compas \+ angles droits 90°.  
* Nouvelles propriétés absorbables : mirror (\|) et rotate90 (90°) \+ Construction 3B Axe-Miroir.  
* 5 salles continues (découverte silencieuse d'axes de reflet 5A, mobs Géométrie, énigmes de rotation 5C, antichambre, arène).  
* Boss Le Compas / Le Miroir : formation origami/cercle sans essaim, duel d'escrime ultra-rapide façon Mantis Lords.  
* Premiers Nœuds de Superposition croisés (Algèbre × Géométrie) allumant des raccourcis et défis hybrides optionnels.

## **Jalon 3 — Domaines Suites (Sous-sols) & Analyse (Hauteurs)**

* **Suites (Sous-sols de L'Origine)** : Accent Corail (\#E0846C), échos 2C (1, 1, 2, 3), propriété split (÷), plateformes à rythme récurrent, Boss-Essaim La Récurrence (1 → 1+1=2 → 3, 5, 8 → colosse Σ dont les maillons se détachent en unités autonomes).  
* **Analyse & Fonctions (Hauteurs de L'Origine)** : Accent Émeraude (\#6ED6A8), tangentes 2C, propriété tangent (∂), grandes courbes surfables Path2D, Boss L'Intégrale (grande faux ∫ \+ terrain sinusoïdal déformable \+ aire explosive sous la courbe).  
* Nœuds de Superposition croisés dans toutes les strates (sans jamais bloquer la Voie Libre).

## **Jalon 4 — L'Équation Totale (Boss Final), Vraie Fin & Release V1**

* Les 4 Sceaux brisés ouvrent le Cœur de L'Origine.  
* Boss Final L'Équation Totale : combat monumental enchaînant puis combinant les 4 lois déjà apprises.  
* Vraie Fin (optionnelle) : si le joueur a activé les Nœuds de Superposition secrets, phase cachée finale où L'Inconnu s'isole et résout l'univers.  
* Polish global, remapping complet des touches dans le menu, export PC propre (Linux/Windows).  
* *(Post-V1 / Extensions déjà prêtes dans DomainRegistry : Logique & Ensembles, Probabilités & Chaos, Plan Complexe / Topologie).*

# **5\. Checklist de Livraison & Synchronisation Drive du Jalon 1**

Avant de conclure le Jalon 1, Antigravity doit vérifier et synchroniser dans Google Drive (Game/) :

- [ ] Patch 1.5b 100 % appliqué : vrai real\_delta sur le hitstop (zéro gel de 1–3s), propriété persistante \+ cooldown 0.35s sur Impulsion, MobMinus tire un projectile parable/renvoyable, tween Phase 2 du boss sécurisé, cooldown 60 ms sur play\_hit().  
- [ ] Écran Titre Voie A propre \+ Menu Pause \+ Carnet 2x3 avec carte des 6 salles nommées \+ Sauvegarde locale JSON fonctionnelle.  
- [ ] 6 salles continues sans portail jouables de bout en bout (OriginCore ↔ Alg01 ↔ Alg02 ↔ Alg03 ↔ Alg04 ↔ Alg05) : zéro texte tutoriel, 5A sur \=, combat 3A/3B/3C sur \+ et −, puzzle 5C, Boss L'Équation Souveraine, Onde d'Axiome, puis retour à L'Origine avec 1er Sceau allumé et Belvédère accessible.  
- [ ] 0 appel \_draw() sur entités/décors, 0 jaune citron fluo, 0 erreur console, 60 FPS stables sur Vulkan Forward+, tous les tests CLI GDScript au vert.  
- [ ] Captures live déposées dans Game/captures/godot4-v1-jalon1/ :  
  * 01-title-scene-v1.png  
  * 02-origin-core-sealed.png  
  * 03-alg01-balance-5a.png  
  * 04-alg02-ranged-minus-combat.png  
  * 05-alg03-systemic-5c.png  
  * 06-alg05-boss-sovereign.png  
  * 07-origin-awakened-belvedere.png  
  * 08-carnet-continuum-v1.png  
- [ ] Export consolidé Markdown du code GDScript déposé dans Game/src-review/godot4/GODOT4\_CODE\_REVIEW\_V1\_JALON1.md pour audit direct dans Drive.

