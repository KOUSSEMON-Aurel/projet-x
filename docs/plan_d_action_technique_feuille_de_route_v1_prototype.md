# Plan d'Action Technique — Refonte V2 & Prototype « Démo Éveil »

> **Public cible :** Agent IA Antigravity / Équipe technique.
> **Stack existante conservée :** `Phaser 4 + TypeScript + Vite + Vitest + Git` (`960x540` WebGL).

---

## 1. Arbitrage sur le Code Existant (Avant la Première Ligne de Code)

### 1.1 Action Git préalable (Obligatoire)
1. Taguer ou archiver l'état actuel : `git tag archive/v1-cathedral` (ou branche `archive/v1-cathedral`).
2. Créer une branche propre pour le prototype vertical slice : `git checkout -b proto/v2-eveil-algebre`.

### 1.2 Matrice Conserver / Transformer / Retirer

| Statut | Éléments du projet actuel |
| :--- | :--- |
| **CONSERVER TEL QUEL** | Séparation stricte `src/core/` (pur, zéro Phaser/DOM) vs `src/game/` ; contrôleur joueur 2D sur segments et courbes (*coyote time*, *jump buffering*, *apex hang-time*, *ceiling corner correction*, *wall-slide*, *wall-jump*, *dash* + *i-frames*) ; couche d'entrées unifiée (clavier/manette/tactile) ; interface `SaveStore` hors-ligne ; validateur anti-softlock Vitest ; mode debug (hitboxes, vecteurs, FPS). |
| **TRANSFORMER** | Remplacer la touche magique `E` + stèles par le système `Parade/Absorption (3A)` + `Impulsion (3C)` + `Construction (3B)`. Transformer le schéma de salles JSON pour la continuité sans portails et les `SuperpositionNode` en pointillés. |
| **ARCHIVER / RETIRER DU RENDU V2** | Assets PNG peints (`public/assets/game/*`), Normal Maps Sobel (`*_n.png`), éclairage 2D de cathédrale, brume, bloom lourd, portes-portails gothiques, Médaillon d'Axiome, zone Probabilités (décalée post-V1). |

---

## 2. Nouveaux Modules d'Architecture

### 2.1 Couche Pure `src/core/` (100 % testable sous Vitest)

1. **`src/core/domains/DomainTypes.ts`**
   * Définit `DomainId = 'origin' | 'algebra' | 'geometry' | 'sequences' | 'analysis'` (conçu comme type ouvert/extensible).
   * Définit les métadonnées pures par domaine : couleur d'accent hex, gamme musicale de référence, propriétés absorbables associées.
2. **`src/core/combat/PropertySystem.ts`**
   * Modélise les propriétés absorbables (`MathProperty`: `'invert' | 'balance' | 'mirror' | 'rotate90' | 'split' | 'tangent' | ...`).
   * Gère l'état du noyau joueur : `absorbedProperty: MathProperty | null`, `resonance: number` (`0..100`), `discoveredInNotebook: Set<string>`.
   * Gère la résolution pure `applyImpulse(property, target)` sur ennemis *et* mécanismes du décor (`5C`), ainsi que `spawnConstruction(domain, playerState)` (`3B`).
3. **`src/core/rig/GlyphRig.ts`**
   * Remplace les sprites d'ennemis et boss par une structure modulaire pure :
     * `parts: GlyphPart[]` (chaque pièce a une forme vectorielle ou un glyphe, une position cible locale, une raideur de ressort, un état de *squash & stretch*, une hitbox et un drapeau `detachable`).
     * `telegraph: TelegraphShape | null` (pointillés géométriques `5B` émis `0.45s` avant une attaque).
     * Transitions de phase fluides par interpolation des positions cibles des `parts`.
4. **`src/core/world/ContinuumSchema.ts`**
   * Étend le schéma JSON des salles :
     * Connexions continues bord-à-bord (zéro portail obligatoire).
     * `superpositionNodes: SuperpositionNode[]` contenant `requiredDomain: DomainId`, `dormantVisual: 'dashed'`, et `effect` (pont, axe, courbe, raccourci, salle secrète).
   * Met à jour le validateur anti-softlock Vitest pour vérifier **deux invariants** :
     * **Invariant Voie Libre :** chaque domaine est 100 % traversable et son boss joignable avec `awakenedDomains = empty`.
     * **Invariant Superposition :** quand `awakenedDomains` inclut le domaine requis, les nœuds correspondants débloquent un chemin valide sans softlock.

### 2.2 Couche Rendu & Audio `src/game/` (Phaser 4 + Web Audio)

1. **`src/game/render/MinimalRenderer.ts`**
   * Rendu vectoriel ultra-net (`Phaser.GameObjects.Graphics` + typographie vectorielle/crisp) respectant la règle **3 Couches, 2 Accents Max** (`1C`).
   * Gère le facteur `combatFocus` (`0..1`) : lissage de l'assombrissement de l'arrière-plan parallaxe (`-50 %`) et de l'illumination locale de la grille sous le joueur et les impacts.
2. **`src/game/render/HeroEpureRenderer.ts`**
   * Dessine le héros `2B` (encre fluide + noyau losange vide réactif à `absorbedProperty`).
   * Sur les frames d'action (attaque, parade, dash, pogo, Impulsion), trace les épures `2C` pendant `300ms` (encre blanche brute si aucune propriété/domaine actif ; épures du domaine sinon).
3. **`src/game/render/GlyphRigRenderer.ts`**
   * Rend tout `GlyphRig` (mobs et boss), ses ressorts, son flash blanc (`2 frames`), son *squash & stretch*, et ses pointillés de télégraphie (`5B`).
4. **`src/game/audio/MathAudioEngine.ts`**
   * Moteur Web Audio léger sans gros fichiers audio :
     * Synthétise des timbres doux filtrés (piano feutré, bois/marimba, pizzicato, craie, basse ronde).
     * Verrouille toute note jouée sur la gamme du `DomainId` courant.
     * Applique les garde-fous anti-fatigue : plafond à `2` couches rythmiques d'ennemis, micro-cooldown `60ms` sur les impacts, respiration silencieuse `450ms` + accord résolu sur les climax.

---

## 3. Phase 0 (Priorité Absolue) — Prototype Vertical Slice « Démo Éveil — Algèbre »

**Objectif :** En 1 branche (`proto/v2-eveil-algebre`), prouver en 5 minutes de jeu que la vibe *Animation vs. Math × Dead Cells × Hollow Knight* fonctionne, **avant** de construire les 3 autres domaines.

### Les 5 Écrans du Prototype (Continus, Zéro Portail)

1. **Écran 0 — L'Origine (`origin-core`) :**
   * Fond sombre minimaliste (`1B`), Cœur scellé du Boss Final visible en parallaxe (4 sceaux éteints).
   * Héros vierge (`2B`), traînées d'encre blanches pures.
   * Sur un rebord en hauteur : **1 Nœud de Superposition en pointillés** (`requiredDomain: 'algebra'`), clairement visible mais inactif.
   * Sortie continue vers l'Ouest (Algèbre).
2. **Écran 1 — Seuil d'Algèbre (`alg-01` — Apprentissage silencieux `5A`) :**
   * Transition douce de teinte vers l'accent Or pâle et parallaxe de balances.
   * Deux plateformes reliées par un grand `$=$` blanc lumineux : sauter ou frapper la première fait réagir la seconde. Le joueur comprend la règle d'équilibre en 3 secondes sans aucun mot.
3. **Écran 2 — Couloir d'Action (`alg-02` — Combat `3A/3B/3C` + Épures `2C` + `5B`) :**
   * Déclenchement de la transition **Focus Combat (`1C`)** et de l'audio quantifié (`7C`).
   * Deux archétypes de mobs en `GlyphRig` : un *Terme Positif* (`+`) qui charge en ligne télégraphiée, et un *Inverseur* (`-`) qui tire un projectile lent.
   * Le joueur valide : combo 3 coups PC, *pogo*, parade/absorption (`3A`) -> le noyau s'allume et les frappes tracent des **épures algébriques (`2C`)**, Impulsion (`3C`) pour inverser un mob/projectile, et première **Construction (`3B`)** à pleine Résonance.
4. **Écran 3 — Salle Systémique (`alg-03` — Réflexion `5C`) :**
   * Petite salle calme où une propriété absorbée sur un mob ou un émetteur permet d'inverser/équilibrer un mécanisme de pont et d'ouvrir un raccourci optionnel. L'entrée correspondante s'inscrit dans le **Carnet**.
5. **Écran 4 — Arène de *L'Équation Souveraine* (`alg-boss` — Boss `4C`) :**
   * Assemblage minimaliste autour d'un grand `$=$` central (3 à 4 modules propres, zéro fouillis visuel).
   * **Phase 1 :** Balance vivante — taper uniquement un côté fait pencher le `$=$` et déclenche une onde de compensation télégraphiée de l'autre côté.
   * **Phase 2 :** Transposition — les termes sautent par-dessus le `$=$` en inversant leur signe (`+` <-> `-`), changeant leur comportement en direct.
   * **Victoire :** Silence `0.45s` + accord pur -> **Onde d'Axiome** (`awakenedDomains.add('algebra')`).
   * **Le Retour (Validation `6B`) :** Le joueur retourne à pied dans `origin-core` -> le 1er sceau du Cœur est allumé, et le Nœud en pointillés en hauteur est devenu solide, ouvrant un petit belvédère secret de fin de démo.

### Critères de Validation (« Go / No-Go » avant la suite)
- [ ] `60 FPS` constants sur PC (et fluide sur mobile).
- [ ] `0` texture PNG peinte, `0` texte tutoriel à l'écran, `<= 2` couleurs d'accent simultanées.
- [ ] Combat immédiatement lisible et nerveux au clavier/souris et à la manette (`0 ms` de délai entre Impulsion et Construction).
- [ ] Tous les tests Vitest (`GlyphRig`, `PropertySystem`, `ContinuumSchema` anti-softlock Voie Libre + Superposition) passent au vert.

---

## 4. Feuille de Route V1 Complète (Après Validation du Prototype)

Une fois la branche `proto/v2-eveil-algebre` validée et fusionnée dans `main`, dérouler les 4 jalons suivants dans l'ordre :

* **Jalon V2.1 — Domaine 1 Complet (Algèbre) & Carnet de Terrain :**
  * Finaliser 5 à 6 salles continues d'Algèbre, polir *L'Équation Souveraine*, et implémenter l'écran pause du **Carnet** (schémas animés + notes discrètes).
* **Jalon V2.2 — Domaine 2 (Géométrie — Est de L'Origine) :**
  * Accent Cyan/Ardoise, épures `2C` de compas/angles droits, mécaniques de symétrie & rotation $90^\circ$, Boss **Le Compas / Le Miroir** (escrime rapide), + pose des premiers Nœuds de Superposition croisés (Algèbre $\times$ Géométrie).
* **Jalon V2.3 — Domaine 3 (Suites — Sous-sols) & Domaine 4 (Analyse — Hauteurs) :**
  * **Suites :** Accent Corail/Ambre, échos `2C`, plateformes récurrentes, Boss-Essaim **La Récurrence** (`1, 1, 2, 3, 5, 8` -> `$\Sigma$`).
  * **Analyse :** Accent Émeraude, tangentes `2C`, surf sur courbes (réutilisation plein potentiel du contrôleur sur courbes), Boss **L'Intégrale** (`$\int$` + aire explosive).
* **Jalon V2.4 — L'Équation Totale (Boss Final), Vraie Fin & Polish V1 :**
  * Ouverture du Cœur de L'Origine (4 sceaux brisés), combat final synthétisant les 4 domaines, phase secrète débloquée via les Nœuds de Superposition, équilibrage audio (`7C`), tests PC + mobile.

*(Post-V1 / Extensions déjà prévues par l'architecture `DomainId` : Logique & Ensembles, Probabilités & Chaos, Plan Complexe / Topologie.)*