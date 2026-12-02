# Projet X — Document de Conception V2 (Bible Officielle)

> **Statut :** Direction verrouillée pour la refonte V2 (Prototype vertical slice puis V1 complète).
> **ADN :** La matière vivante et l'inventivité d'*Animation vs. Math* + le tempo, la parade et le *juice* de *Dead Cells* + l'exploration silencieuse, le *pogo* et la gravité monumentale de *Hollow Knight*.

---

## 0. Règle d'Or du Projet

**Les mathématiques ne sont pas un thème décoratif ni un exercice scolaire : elles sont la physique vivante de l'univers.**

* **Zéro calcul mental imposé :** le joueur observe, pare, absorbe, inverse ou construit en temps réel ; le moteur résout les conséquences visuellement et instantanément.
* **Zéro tutoriel textuel :** toutes les règles se découvrent par l'interaction silencieuse dans le décor et les télégraphies en combat.
* **S'inspirer sans copier :** on reprend les principes de mise en scène d'Alan Becker (géométrie vivante, corps articulés de symboles, transformations physiques), avec notre propre héros (*L'Inconnu*), notre esthétique sombre minimaliste et notre monde continu.

---

## 1. Direction Artistique — « Encre, Craie & Focus » (`1C`)

Fini la cathédrale peinte, la pierre texturée, les Normal Maps Sobel et le bloom lourd. La DA suit la règle stricte **« 3 Couches, 2 Accents Max »** :

1. **Socle immuable (premier plan) :**
   * Fond très sombre mat (encre / obsidienne `#07090F`, jamais noir pur aveugle).
   * Plateformes, courbes, segments et obstacles rendus **100 % en vectoriel blanc craie net** (`#F2F5FA`), avec graduations fines ou hachures géométriques légères.
2. **Identité par domaine (arrière-plan d'exploration — style `1B`) :**
   * Chaque domaine modifie uniquement **deux éléments** en parallaxe discrète (opacité `10 %` à `18 %`) :
     * Une **silhouette monumentale propre au domaine** (axes et balances en Algèbre, grands arcs de compas en Géométrie, spirales et escaliers en Suites, courbes tendues en Analyse).
     * **Une seule couleur d'accent signature** par domaine :
       * **L'Origine :** Blanc pur / Gris argenté (`#E6ECF5`)
       * **Algèbre :** Or pâle (`#E6C67A`)
       * **Géométrie :** Bleu ardoise / Cyan froid (`#6EC6E6`)
       * **Suites :** Corail sourd / Ambre (`#E0846C`)
       * **Analyse & Fonctions :** Émeraude clair (`#6ED6A8`)
   * **Interdiction stricte :** jamais plus de **2 couleurs actives** à l'écran (l'accent du héros + l'accent du domaine). Aucun rendu « soupe néon multicolore ».
3. **Transition dynamique en combat (style `1C`) :**
   * Dès qu'un combat soutenu ou un boss démarre, l'arrière-plan de la région recule et s'assombrit de `50 %` (effet *focus*).
   * Une grille ou un repère cartésien très fin s'allume localement sous les pas et les impacts.
   * À la fin du combat, le décor revient en fondu doux sur `1.0s`.

---

## 2. Le Héros — « L'Inconnu qui se Résout » (`2B + 2C` Évolutif)

Le héros n'est pas une lettre `x` rigide : il incarne **la variable indéfinie**, qui prend sens au contact des lois qu'il maîtrise.

* **Silhouette de base (`2B`) :** Corps d'encre calligraphique fluide, nerveux et expressif, surmonté d'un **noyau losange vide** à la place du visage.
* **État vierge (début de partie, aucune propriété absorbée) :**
  * Noyau blanc creux.
  * Les frappes, sauts et dashs ne tracent **aucun symbole mathématique** : uniquement des déchirures d'encre blanche vive et rapide.
* **Épures d'action dynamiques (`2C` évolutif) :**
  * Dès que le héros absorbe une propriété ou canalise un domaine, son noyau prend la forme et la teinte subtile correspondante.
  * À la frame exacte de ses actions (frappe, parade, dash, *pogo*, Impulsion), des **épures blanches au compas et à la règle** se dessinent autour de son corps puis s'effacent en `0.3s`, adaptées au domaine actif :
    * **Algèbre :** Crochets `[ ]`, barres d'équilibre et segments de séparation secs.
    * **Géométrie :** Arcs de compas, angles droits ($90^\circ$) et axes de symétrie.
    * **Suites :** Échos géométriques espacés derrière la trajectoire ($1, 1, 2, 3$).
    * **Analyse :** Courbes tangentes fluides et ondes prolongeant le geste.

---

## 3. Système de Combat — 4 Boutons, Zéro Ramassage (`3A + 3B + 3C`)

Le joueur ne ramasse jamais d'objets au sol. Le combat reste un duel martial nerveux à la *Dead Cells / Hollow Knight* où la physique mathématique amplifie et renverse les situations.

### 3.1 Les 4 verbes fondamentaux

1. **Attaque Rapide (Base) :** Combo martial nerveux en 3 coups + attaque 4 directions + *pogo bounce* vers le bas. Inflige des dégâts directs, déstabilise et remplit la jauge de **Résonance**.
2. **Parade / Absorption (`3A`) :** Fenêtre de parade courte ou brise-garde. Parer un projectile ou briser un ennemi **absorbe instantanément sa Propriété mathématique** dans le noyau du héros (une seule propriété stockée à la fois, lisible sur le noyau, et enregistrée dans le **Carnet**).
3. **Impulsion (`3C` — touche fixe unique) :** Applique immédiatement la Propriété stockée dans le noyau, aussi bien sur les ennemis que sur le décor :
   * Exemples : **Inverser** ($-$) retourne un ennemi, renvoie un projectile ou bascule une plateforme ; **Pivoter** ($90^\circ$) dévie un rayon laser ou redresse un pont ; **Scinder** ($\div$) sépare un ennemi blindé ; **Équilibrer** ($=$) transfère un impact à l'entité liée.
4. **Construction (`3B` — touche dédiée à 0 ms de latence) :** Disponible quand la jauge de **Résonance** est pleine. Permet de **dessiner une structure mathématique physique** directement dans l'arène selon le domaine actif :
   * **Algèbre :** Lien d'égalité (relie deux cibles ou crée une barrière de renvoi).
   * **Géométrie :** Axe-miroir (renvoie les projectiles et permet la traversée symétrique).
   * **Suites :** Marche/écho récurrent qui prolonge les attaques ou sert de tremplin en série.
   * **Analyse :** Courbe-rail tangente permettant de surfer ou *pogo* au-dessus d'un boss.

### 3.2 Mapping des Contrôles (PC, Manette, Tactile)

Toutes les touches sont remappables via la couche d'entrées unifiée existante :

| Action | PC Clavier + Souris | PC 100 % Clavier | Manette | Tactile |
| :--- | :--- | :--- | :--- | :--- |
| **Déplacement / Visée** | `Z Q S D` / `W A S D` | `Flèches` | Stick / D-Pad | Stick virtuel |
| **Saut / Pogo** | `Espace` | `Espace` / `W` | `A` / Croix | Bouton Saut |
| **Dash (i-frames)** | `Shift` | `Shift` / `L` | `B` / `R1` | Bouton Dash |
| **Attaque (Combo)** | `Clic Gauche` | `J` / `X` | `X` / Carré | Bouton Attaque |
| **Parade / Absorption (`3A`)** | `Clic Droit` | `K` / `C` | `LB` / `L1` | Bouton Parade |
| **Impulsion (`3C`)** | `E` (ou pouce souris) | `U` / `V` | `Y` / Triangle | Bouton Impulsion |
| **Construction (`3B`)** | `F` ou `A` | `I` / `F` | `RT` / `R2` | Bouton Construction |
| **Carte / Carnet** | `Tab` / `M` | `Tab` / `M` | `Select` | Icône Carnet |

---

## 4. Mobs & Boss — « Glyph Rigs » Uniques par Domaine (`4C`)

Aucun sprite 2D peint. Tous les ennemis et boss sont des **squelettes procéduraux de glyphes et vecteurs** (`GlyphRig` dans `src/core/`) animés par ressorts, avec *squash & stretch* et réécriture physique lors des changements de phase.

**Règle anti-répétition :** Chaque boss de domaine possède **sa propre mécanique de formation et son propre genre de combat**.

| Domaine | Boss | Formation / Assemblage | Boucle de Combat Unique |
| :--- | :--- | :--- | :--- |
| **Algèbre** | **L'Équation Souveraine** | Deux corps d'opérateurs s'alignent autour d'un grand `$=$` central flottant. | **Duel d'équilibre :** frapper un seul côté fait pencher le `$=$` et déclenche une riposte de compensation. **Phase 2 :** les termes sautent par-dessus le `$=$` en inversant leur signe ($+$ en $-$ et inversement). |
| **Géométrie** | **Le Compas / Le Miroir** | Zéro essaim : un point trace un cercle au compas, puis le boss se déplie par symétrie comme un origami tranchant. | **Escrime rapide (*Mantis Lords*) :** tranche l'arène d'axes blancs et attaque depuis ses propres reflets. Le joueur utilise symétrie et rotations pour briser ses angles morts. |
| **Suites** | **La Récurrence** | **Le Boss-Essaim :** commence en simple mob `$1$`, absorbe `$1, 2, 3, 5, 8$` en direct pour bâtir un colosse articulé à tête `$\Sigma$`. | **Rythme et rupture :** chaque attaque combine les deux précédentes. Briser un maillon détache la queue en mobs autonomes à éliminer avant réassemblage. |
| **Analyse** | **L'Intégrale** | Les courbes du sol et du plafond s'arrachent du décor autour d'une faux `$\int$` verticale. | **Terrain déformable :** dessine des courbes surfables en l'air puis remplit l'aire sous la courbe d'énergie explosive. Le joueur surfe et *pogo* ses propres ondes. |
| **L'Origine (Final)** | **L'Équation Totale** | Synthèse monumentale au Cœur de L'Origine combinant les 4 silhouettes géométriques. | **Climax de synthèse :** enchaîne les 4 lois puis les superpose en phase finale. Phase secrète (Vraie Fin) où L'Inconnu s'isole et résout l'univers. |

---

## 5. Boucle d'Apprentissage & Réflexion (`5A + 5B + 5C`)

* **Exploration (`5A` — L'Indice Silencieux) :** Chaque nouvelle règle apparaît d'abord sur un élément de décor sans danger et sans texte (ex. deux plateformes reliées par `$=$`, un rayon réfléchi par un axe). La réflexion peut prendre son temps en exploration.
* **Combat (`5B` — Lecture Réflexe $< 1\text{ s}$) :** En combat, jamais de pause scolaire. Les ennemis esquissent leurs attaques par des **pointillés géométriques fins** une demi-seconde avant l'impact, permettant soit d'esquiver classiquement, soit de détourner la géométrie en plein mouvement.
* **Systémique (`5C` — Lois Transversales) :** Chaque propriété absorbée (`3A`) ou construite (`3B`) fonctionne de manière cohérente sur les ennemis *et* sur les mécanismes environnementaux.
* **Le Carnet de Terrain :** Accessible en pause. Enregistre visuellement chaque propriété absorbée et chaque interaction cachée prouvée par le joueur, sous forme de **schéma minimaliste animé** accompagné d'une discrète annotation mathématique.

---

## 6. Architecture du Monde — Continuum Stratifié & Superpositions (`6A + 6B`)

Zéro portail magique, zéro salle-frontière cloisonnée. Le monde est **un espace ouvert continu** centré sur **L'Origine (`0`)**, conçu techniquement pour `$N$` domaines (`DomainId` extensible), mais **strictement cadré sur 4 Domaines Fondateurs + L'Origine pour la V1**.

### 6.1 Les 3 Strates (Extensibles)

* **Centre — L'Origine (`0`) :** Carrefour ouvert dans toutes les directions, contenant dès la minute 1 le **Cœur scellé du Boss Final** (4 sceaux visibles).
* **Strate Surface :** **Algèbre** (Ouest) et **Géométrie** (Est).
* **Strate Sous-sols :** **Suites & Arithmétique** *(emplacements prévus post-V1 : Logique & Ensembles, Probabilités & Chaos)*.
* **Strate Hauteurs :** **Analyse & Fonctions** *(emplacements prévus post-V1 : Plan Complexe, Topologie)*.

### 6.2 Deux Parcours, Zéro Blocage

1. **La Voie Libre (Fin Normale) :** Le joueur explore les 4 domaines dans **l'ordre de son choix**. Chaque domaine est 100 % terminable avec sa seule loi interne. Vaincre les 4 Gardiens brise les 4 sceaux de L'Origine et ouvre directement le Boss Final.
2. **Les Nœuds de Superposition (Combinaisons, Raccourcis & Vraie Fin) :**
   * Chaque domaine abrite sur des embranchements secondaires des **tracés en pointillés gris dormants** appartenant à d'autres domaines.
   * Dans `src/core/`, l'état global suit `awakenedDomains: Set<DomainId>`.
   * Vaincre un Gardien déclenche une **Onde d'Axiome** : tous les Nœuds de Superposition de ce domaine s'allument en trait plein dans le reste du monde.
   * Ces Nœuds ouvrent des **épreuves hybrides optionnelles** (ex. Géométrie $\times$ Analyse), des raccourcis directs entre strates, des bonus de Résonance et l'accès à la **Vraie Fin** — sans jamais bloquer un joueur qui suit la Voie Libre.

---

## 7. Game Feel, *Juice* Typographique & Audio Mathématique (`7C`)

### 7.1 *Juice* Visuel
* **Hitstop différencié :** `35ms` sur un coup martial, `80ms` sur une parade/absorption ou Impulsion réussie, `130ms` + bref flash inversé sur une rupture de phase ou annulation.
* **Élasticité :** *squash & stretch* sur chaque glyphe touché, flash blanc `2 frames`, particules vectorielles fines (micro-segments, points, opérateurs).

### 7.2 Audio Procédural Web Audio API (Doux, Musical, Zéro Fatigue)
* **Quantification harmonique :** Chaque domaine possède une gamme consonante douce (ex. dorien / pentatonique). Toute note déclenchée par un rebond, une courbe ou un impact est verrouillée sur cette gamme.
* **Timbres organiques filtrés :** Piano feutré, marimba/bois sec, pizzicato, craie douce, basse ronde. **Interdiction des ondes brutes stridentes.**
* **Plafond & Respiration :**
  * Maximum **2 pistes rythmiques d'ennemis actives** simultanément.
  * Micro-cooldown (`60ms`) sur les sons d'impacts rapides (anti-mitraillette).
  * Silence respiratoire de `0.4s` à `0.5s` suivi d'un accord pur à la mort d'un boss ou lors d'une Onde d'Axiome.