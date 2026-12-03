import Phaser from 'phaser';
import {
  addResonance,
  applyImpulse,
  canConstruct,
  COMBAT_CONSTANTS,
  createCoreCombatState,
  NOTEBOOK_CATALOG,
  PROPERTY_METADATA,
  recordNotebookEntry,
  resolveParryAbsorption,
  spawnConstruction,
  spawnImpulseWave,
  stepCombatTimers,
  stepConstructions,
  stepImpulseWaves,
  triggerComboAttack,
  triggerParry,
  type ActiveConstruction,
  type CoreCombatState,
  type ImpulseWave
} from '../core/combat/PropertySystem';
import {
  CHALK_WHITE_CSS,
  CHALK_WHITE_HEX,
  getDomainMeta,
  INK_BG_HEX
} from '../core/domains/DomainTypes';
import type { SlashAimDir } from '../core/entities/Enemy';
import type { Vec2 } from '../core/math/symmetry';
import { rectsOverlap } from '../core/physics/geometry';
import {
  createPlayerState,
  damagePlayer,
  PLAYER_CONSTANTS,
  stepPlayer,
  type PhysicsWorld,
  type PlayerState
} from '../core/physics/PlayerController';
import {
  applyMartialSlashToRigs,
  createGlyphRig,
  damageGlyphRig,
  isRigBoss,
  playerTouchesRig,
  playerTouchesRigProjectile,
  stepGlyphRig,
  stepRigProjectiles,
  type GlyphRigEntity,
  type RigProjectile
} from '../core/rig/GlyphRig';
import type { ContinuumSaveData } from '../core/save/ContinuumSaveData';
import {
  continuumScreenToPhysicsWorld,
  createMechanismStates,
  interactWithMechanism,
  mechanismToRects,
  stepMechanismStates,
  type ContinuumScreenDefinition,
  type EqualityMechanismState
} from '../core/world/ContinuumSchema';
import { getContinuumScreenById, PHASE0_SCREENS } from '../data/continuum';
import { MathAudioEngine } from './audio/MathAudioEngine';
import { InputController } from './InputController';
import { ContinuumSaveStore } from './LocalSaveStore';
import { GlyphRigRenderer } from './render/GlyphRigRenderer';
import { HeroEpureRenderer } from './render/HeroEpureRenderer';
import { MinimalRenderer } from './render/MinimalRenderer';
import {
  ensureProceduralTextures,
  MATH_FONT_FAMILY
} from './render/ProceduralTextureFactory';

const MAP_SHORT_LABELS: Record<string, string> = {
  'alg-boss': 'Boss',
  'alg-03': 'Signes',
  'alg-02': 'Couloir',
  'alg-01': 'Seuil',
  'origin-core': 'Origine'
};

interface CarnetCardSlot {
  title: Phaser.GameObjects.Text;
  rule: Phaser.GameObjects.Text;
  note: Phaser.GameObjects.Text;
}

/**
 * V2 Phase 0 PlayScene — Audited & Polished (P0 -> P3)
 * - ProceduralTextureFactory (ADD soft glows + 3x math serif typography)
 * - P0 fixes: 2x3 Carnet Card Grid (zero wrapping misalignment, hides HUD/boss bar/cornerHint),
 *   localized impact flash (zero aggressive full-screen white strobe), hitstop ±2px micro-shake
 * - P2: Boss 1.4s assembly + locked East arena barrier + active detachable module + '= 0' Annihilation
 * - P3: Silent learning cues (expressive '=' seesaw kick, slow 1st absorption tether, unused-property pulse, ambient audio pad)
 */
export class PlayScene extends Phaser.Scene {
  private inputCtrl!: InputController;
  private readonly audio = new MathAudioEngine();
  private readonly saveStore = new ContinuumSaveStore();
  private saveData!: ContinuumSaveData;

  private hudCam!: Phaser.Cameras.Scene2D.Camera;
  private minimalRenderer!: MinimalRenderer;
  private heroRenderer!: HeroEpureRenderer;
  private rigRenderer!: GlyphRigRenderer;

  private screen!: ContinuumScreenDefinition;
  private world!: PhysicsWorld;
  private player!: PlayerState;
  private combat!: CoreCombatState;
  private mechanisms: EqualityMechanismState[] = [];
  private emitterTimers: number[] = [];
  private rigs: GlyphRigEntity[] = [];
  private projectiles: RigProjectile[] = [];
  private constructions: ActiveConstruction[] = [];
  private impulseWaves: ImpulseWave[] = [];

  private hudGfx!: Phaser.GameObjects.Graphics;
  private debugGfx!: Phaser.GameObjects.Graphics;
  private carnetGfx!: Phaser.GameObjects.Graphics;
  private carnetPanel!: Phaser.GameObjects.Container;
  private carnetEmptyText!: Phaser.GameObjects.Text;
  private carnetCards: CarnetCardSlot[] = [];

  private bossLabel!: Phaser.GameObjects.Text;
  private cornerHint!: Phaser.GameObjects.Text;
  private belvedereCrest!: Phaser.GameObjects.Text;
  private belvedereTimer = 0;
  private debugLabel!: Phaser.GameObjects.Text;

  private elapsed = 0;
  private hitstopTimer = 0;
  private hitstopShakeIds = new Set<string>();
  private ghostTimer = 0;
  private emptyCorePulseTimer = 0;
  private timeSinceImpulse = 0;
  private hasEverAbsorbed = false;
  private wasResonanceFull = false;
  private showCarnet = false;
  private showDebug = false;
  private cameraTarget = { x: 0, y: 0 };
  private camKick = { x: 0, y: 0 };

  constructor() {
    super('PlayScene');
  }

  create(): void {
    ensureProceduralTextures(this);
    this.cameras.main.setBackgroundColor(INK_BG_HEX);
    this.cameras.main.setZoom(1.5);

    this.hudCam = this.cameras.add(0, 0, 960, 540);
    this.hudCam.setScroll(0, 0).setZoom(1);

    this.inputCtrl = new InputController(this);
    this.saveData = this.saveStore.load('origin-core');
    this.combat = createCoreCombatState(
      this.saveData.absorbedProperty,
      this.saveData.discoveredNotebook
    );
    this.hasEverAbsorbed = this.saveData.absorbedProperty !== null;

    this.input.keyboard?.on('keydown', () => this.audio.unlock());
    this.input.on('pointerdown', () => this.audio.unlock());
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => this.audio.stopAmbient());

    this.minimalRenderer = new MinimalRenderer(this, this.hudCam);
    this.heroRenderer = new HeroEpureRenderer(this, this.hudCam);
    this.rigRenderer = new GlyphRigRenderer(this, this.hudCam);

    this.debugGfx = this.add.graphics().setDepth(35);
    this.hudCam.ignore(this.debugGfx);

    this.hudGfx = this.add.graphics().setScrollFactor(0).setDepth(80);

    this.cornerHint = this.add
      .text(942, 16, '[Tab] Carnet', {
        fontFamily: MATH_FONT_FAMILY,
        fontSize: '12px',
        color: '#94A3B8'
      })
      .setOrigin(1, 0)
      .setResolution(2)
      .setScrollFactor(0)
      .setDepth(81)
      .setAlpha(0.7);

    this.bossLabel = this.add
      .text(480, 490, 'L’ÉQUATION  SOUVERAINE', {
        fontFamily: MATH_FONT_FAMILY,
        fontSize: '13px',
        color: CHALK_WHITE_CSS
      })
      .setOrigin(0.5, 1)
      .setResolution(2)
      .setScrollFactor(0)
      .setDepth(82)
      .setVisible(false);

    this.belvedereCrest = this.add
      .text(480, 134, '◇   ÉVEIL  ALGÈBRE  ACCOMPLI   ◇', {
        fontFamily: MATH_FONT_FAMILY,
        fontSize: '20px',
        color: '#E6C67A'
      })
      .setOrigin(0.5)
      .setResolution(2)
      .setScrollFactor(0)
      .setDepth(85)
      .setAlpha(0);

    this.debugLabel = this.add
      .text(18, 76, '', {
        fontFamily: 'monospace',
        fontSize: '11px',
        color: '#E6C67A',
        backgroundColor: '#07090Fdd',
        padding: { x: 6, y: 4 }
      })
      .setScrollFactor(0)
      .setDepth(88)
      .setVisible(false);

    this.createCarnetOverlay();

    this.cameras.main.ignore([
      this.hudGfx,
      this.cornerHint,
      this.bossLabel,
      this.belvedereCrest,
      this.debugLabel,
      this.carnetPanel,
      ...this.inputCtrl.getHudObjects()
    ]);

    const startId = PHASE0_SCREENS.some((s) => s.id === this.saveData.currentScreenId)
      ? this.saveData.currentScreenId
      : 'origin-core';
    this.loadScreen(startId);
  }

  private kickCamera(dx: number, dy: number): void {
    this.camKick.x = Math.max(-14, Math.min(14, this.camKick.x + dx));
    this.camKick.y = Math.max(-10, Math.min(10, this.camKick.y + dy));
  }

  /**
   * P0 — Clean 2x3 Card Grid Carnet + Labeled 5-Screen Continuum Map
   * High-opacity backdrop (0.96) + hides HUD/boss bar/cornerHint cleanly when open.
   */
  private createCarnetOverlay(): void {
    const shade = this.add.rectangle(480, 270, 960, 540, 0x04060b, 0.96);
    const frame = this.add
      .rectangle(480, 270, 816, 444, INK_BG_HEX, 0.99)
      .setStrokeStyle(1.4, CHALK_WHITE_HEX, 0.78);

    const title = this.add
      .text(480, 72, 'CARNET  DE  TERRAIN   ·   CONTINUUM', {
        fontFamily: MATH_FONT_FAMILY,
        fontSize: '18px',
        color: '#E6C67A'
      })
      .setOrigin(0.5)
      .setResolution(2);

    this.carnetGfx = this.add.graphics();
    const children: Phaser.GameObjects.GameObject[] = [shade, frame, title, this.carnetGfx];

    // 5 crisp place labels beneath the 5 Continuum Map cells
    const cellW = 108;
    const gap = 22;
    const totalW = 5 * cellW + 4 * gap;
    const startX = 480 - totalW / 2;
    const orderedByGx = [...PHASE0_SCREENS].sort((a, b) => a.mapPos.gx - b.mapPos.gx);
    for (const s of orderedByGx) {
      const lx = startX + s.mapPos.gx * (cellW + gap) + cellW / 2;
      const lbl = this.add
        .text(lx, 152, MAP_SHORT_LABELS[s.id] ?? s.name, {
          fontFamily: MATH_FONT_FAMILY,
          fontSize: '11px',
          color: '#94A3B8'
        })
        .setOrigin(0.5, 0)
        .setResolution(2);
      children.push(lbl);
    }

    this.carnetEmptyText = this.add
      .text(
        480,
        304,
        'Aucune loi encore consignée.\nExplorez vers l’Ouest, observez les signes = et parez les opérateurs.',
        {
          fontFamily: MATH_FONT_FAMILY,
          fontSize: '14px',
          color: '#94A3B8',
          align: 'center',
          lineSpacing: 8
        }
      )
      .setOrigin(0.5)
      .setResolution(2);
    children.push(this.carnetEmptyText);

    // 2x3 Card Grid (6 cards max visible cleanly, ZERO wrapping overlap!)
    const cardW = 364;
    const cardH = 74;
    const colGap = 20;
    const rowGap = 12;
    const gridX = 480 - (cardW * 2 + colGap) / 2;
    const gridY = 192;

    this.carnetCards = [];
    for (let idx = 0; idx < 6; idx++) {
      const col = idx % 2;
      const row = Math.floor(idx / 2);
      const cx = gridX + col * (cardW + colGap);
      const cy = gridY + row * (cardH + rowGap);

      const cTitle = this.add
        .text(cx + 50, cy + 10, '', {
          fontFamily: MATH_FONT_FAMILY,
          fontSize: '13.5px',
          color: '#E6C67A',
          fontStyle: 'bold'
        })
        .setOrigin(0, 0)
        .setResolution(2);

      const cRule = this.add
        .text(cx + 50, cy + 30, '', {
          fontFamily: MATH_FONT_FAMILY,
          fontSize: '11.5px',
          color: CHALK_WHITE_CSS,
          wordWrap: { width: cardW - 60 }
        })
        .setOrigin(0, 0)
        .setResolution(2);

      const cNote = this.add
        .text(cx + 50, cy + 56, '', {
          fontFamily: MATH_FONT_FAMILY,
          fontSize: '10.5px',
          color: '#94A3B8',
          fontStyle: 'italic'
        })
        .setOrigin(0, 0)
        .setResolution(2);

      children.push(cTitle, cRule, cNote);
      this.carnetCards.push({ title: cTitle, rule: cRule, note: cNote });
    }

    const footer = this.add
      .text(480, 470, '[Tab / M] Fermer   ·   [Échap] Menu', {
        fontFamily: MATH_FONT_FAMILY,
        fontSize: '12px',
        color: '#94A3B8'
      })
      .setOrigin(0.5)
      .setResolution(2);
    children.push(footer);

    this.carnetPanel = this.add
      .container(0, 0, children)
      .setScrollFactor(0)
      .setDepth(95)
      .setVisible(false);
  }

  private refreshCarnetOverlay(): void {
    const g = this.carnetGfx;
    g.clear();

    // 1. Continuum Map (5 cells)
    const cellW = 108;
    const cellH = 34;
    const gap = 22;
    const totalW = 5 * cellW + 4 * gap;
    const startX = 480 - totalW / 2;
    const rowY = 108;

    g.lineStyle(1.4, CHALK_WHITE_HEX, 0.4);
    g.lineBetween(startX + cellW / 2, rowY + cellH / 2, startX + totalW - cellW / 2, rowY + cellH / 2);

    for (const s of PHASE0_SCREENS) {
      const visited = this.saveData.visitedScreens.includes(s.id);
      const x = startX + s.mapPos.gx * (cellW + gap);
      const y = rowY;
      const isCurrent = s.id === this.screen.id;
      const accent = getDomainMeta(s.domain).accentHex;

      g.fillStyle(INK_BG_HEX, 0.98);
      g.fillRect(x, y, cellW, cellH);
      g.lineStyle(isCurrent ? 2 : 1.1, visited ? accent : 0x334155, visited ? 0.92 : 0.45);
      g.strokeRect(x, y, cellW, cellH);

      if (isCurrent) {
        const cx = x + cellW / 2;
        const cy = y + cellH / 2;
        g.lineStyle(1.8, CHALK_WHITE_HEX, 1);
        g.beginPath();
        g.moveTo(cx, cy - 6.5);
        g.lineTo(cx + 5.5, cy);
        g.lineTo(cx, cy + 6.5);
        g.lineTo(cx - 5.5, cy);
        g.closePath();
        g.strokePath();
      }
    }

    g.lineStyle(1, CHALK_WHITE_HEX, 0.22);
    g.lineBetween(106, 176, 854, 176);

    // 2. 2x3 Card Grid for Discovered Entries
    const entries = this.combat.discoveredNotebook
      .map((id) => NOTEBOOK_CATALOG[id])
      .filter(Boolean)
      .slice(0, 6);

    this.carnetEmptyText.setVisible(entries.length === 0);

    const cardW = 364;
    const cardH = 74;
    const colGap = 20;
    const rowGap = 12;
    const gridX = 480 - (cardW * 2 + colGap) / 2;
    const gridY = 192;

    this.carnetCards.forEach((slot, idx) => {
      const entry = entries[idx];
      if (!entry) {
        slot.title.setVisible(false);
        slot.rule.setVisible(false);
        slot.note.setVisible(false);
        return;
      }

      const col = idx % 2;
      const row = Math.floor(idx / 2);
      const cx = gridX + col * (cardW + colGap);
      const cy = gridY + row * (cardH + rowGap);
      const accent = getDomainMeta(entry.domain).accentHex;

      // Card border & background
      g.fillStyle(0x0b0f1a, 0.88);
      g.fillRect(cx, cy, cardW, cardH);
      g.lineStyle(1.1, accent, 0.48);
      g.strokeRect(cx, cy, cardW, cardH);

      // Animated mini vector diagram in left slot
      const ix = cx + 25;
      const iy = cy + cardH / 2;
      const pulse = Math.sin(this.elapsed * 3.2 + idx) * 2.4;
      g.lineStyle(1.4, accent, 0.9);
      g.strokeCircle(ix, iy, 12);
      g.lineStyle(1.6, CHALK_WHITE_HEX, 0.95);
      if (entry.diagramKind === 'balance-pair') {
        g.lineBetween(ix - 6, iy - 2.5 + pulse * 0.35, ix + 6, iy - 2.5 - pulse * 0.35);
        g.lineBetween(ix - 6, iy + 2.5 - pulse * 0.35, ix + 6, iy + 2.5 + pulse * 0.35);
      } else if (entry.diagramKind === 'invert-sign') {
        g.lineBetween(ix - 6, iy, ix + 6, iy);
      } else if (entry.diagramKind === 'superposition') {
        g.beginPath();
        g.moveTo(ix, iy - 6);
        g.lineTo(ix + 5, iy);
        g.lineTo(ix, iy + 6);
        g.lineTo(ix - 5, iy);
        g.closePath();
        g.strokePath();
      } else {
        g.strokeRect(ix - 5, iy - 5, 10, 10);
      }

      slot.title.setText(`${entry.title}`).setVisible(true);
      slot.rule.setText(entry.intuitiveRule).setVisible(true);
      slot.note.setText(entry.mathNote).setVisible(true);
    });
  }

  private setCarnetVisible(visible: boolean): void {
    this.showCarnet = visible;
    this.carnetPanel.setVisible(visible);
    // P0 Fix: completely hide HUD, boss bar & [Tab] Carnet hint while Carnet modal is open!
    this.hudGfx.setVisible(!visible);
    this.cornerHint.setVisible(!visible);
    if (visible) {
      this.bossLabel.setVisible(false);
      this.refreshCarnetOverlay();
    }
  }

  private persistSave(): void {
    this.saveData.absorbedProperty = this.combat.absorbedProperty;
    this.saveData.discoveredNotebook = [...this.combat.discoveredNotebook];
    this.saveStore.save(this.saveData);
  }

  private loadScreen(screenId: string, spawnOverride?: Vec2, preserveHp?: number): void {
    this.screen = getContinuumScreenById(screenId);
    this.audio.setDomain(this.screen.domain);

    this.saveData.currentScreenId = this.screen.id;
    if (!this.saveData.visitedScreens.includes(this.screen.id)) {
      this.saveData.visitedScreens.push(this.screen.id);
    }
    this.persistSave();

    this.mechanisms = createMechanismStates(this.screen);
    this.emitterTimers = (this.screen.emitters ?? []).map((e) => e.interval * 0.45);
    this.projectiles = [];
    this.constructions = [];
    this.impulseWaves = [];
    this.hitstopShakeIds.clear();
    this.minimalRenderer.clearDynamicSprites();
    this.rigRenderer.clearLabels();

    this.rigs = (this.screen.enemies ?? []).map((spec) => {
      const r = createGlyphRig(spec);
      if (isRigBoss(r.archetype) && this.saveData.defeatedBosses.includes(r.id)) {
        return { ...r, hp: 0, alive: false };
      }
      return r;
    });

    const sx = spawnOverride?.x ?? this.screen.defaultSpawn.x;
    const sy = spawnOverride?.y ?? this.screen.defaultSpawn.y;
    const fresh = createPlayerState(sx, sy);
    this.player = {
      ...fresh,
      hp: preserveHp ?? fresh.hp
    };

    this.heroRenderer.reset(this.player.x, this.player.y);
    this.rebuildWorld();

    this.camKick.x = 0;
    this.camKick.y = 0;
    this.cameraTarget.x = this.player.x;
    this.cameraTarget.y = this.player.y;
    const cam = this.cameras.main;
    cam.setBounds(0, 0, this.screen.width, this.screen.height);
    cam.startFollow(this.cameraTarget, true, 0.16, 0.16);
  }

  private rebuildWorld(): void {
    const awakened = new Set(this.saveData.awakenedDomains);
    this.world = continuumScreenToPhysicsWorld(
      this.screen,
      awakened,
      this.mechanisms,
      this.constructions
    );
  }

  private getAimDir(input: ReturnType<InputController['poll']>): SlashAimDir {
    if (input.up) return 'up';
    if (input.down && !this.player.grounded) return 'down';
    return this.player.facing === 1 ? 'right' : 'left';
  }

  /** P2 — Executes '= 0' Mathematical Annihilation shockwave damaging nearby enemies */
  private triggerAnnihilationZero(originX: number, originY: number, sourceRigId: string): void {
    this.hitstopTimer = 0.11;
    this.hitstopShakeIds.add(sourceRigId);
    this.combat = addResonance(this.combat, 35);
    this.minimalRenderer.pushAnnihilationBurst(originX, originY);
    this.heroRenderer.emitVectorSparks(originX, originY, 0xe6c67a, 24);
    this.audio.annihilationZero();
    this.kickCamera(0, -6);

    // Shockwave damages nearby enemies within 135px
    this.rigs = this.rigs.map((other) => {
      if (!other.alive || other.id === sourceRigId) return other;
      if (Math.hypot(other.x - originX, other.y - originY) <= 135) {
        this.hitstopShakeIds.add(other.id);
        return damageGlyphRig({ ...other, invulnTimer: 0 }, 2, originX, 0.6).rig;
      }
      return other;
    });
  }

  private renderAllVisualLayers(): void {
    const awakenedSet = new Set(this.saveData.awakenedDomains);
    const linkedAnchors = new Map<string, Vec2>();
    for (const r of this.rigs) {
      if (r.alive) linkedAnchors.set(r.id, { x: r.x, y: r.y });
    }
    const arenaLockedEast = this.rigs.some((r) => isRigBoss(r.archetype) && r.alive);
    const unusedPropertyPulse =
      this.combat.absorbedProperty !== null && this.timeSinceImpulse > 3.5;

    this.minimalRenderer.render(
      this.screen,
      { x: this.player.x, y: this.player.y },
      this.cameras.main.scrollX,
      awakenedSet,
      this.mechanisms,
      this.constructions,
      this.elapsed,
      this.saveData.reachedBelvedere,
      linkedAnchors,
      this.impulseWaves,
      arenaLockedEast
    );
    this.rigRenderer.render(
      this.rigs,
      this.projectiles,
      this.elapsed,
      this.hitstopTimer > 0 ? this.hitstopShakeIds : new Set()
    );
    this.heroRenderer.render(this.player, this.combat, this.elapsed, unusedPropertyPulse);

    if (!this.showCarnet) {
      this.renderMinimalHud();
    }
    this.renderDebug();
  }

  update(_time: number, delta: number): void {
    const dt = Math.min(delta / 1000, 0.05);
    this.elapsed += dt;
    const input = this.inputCtrl.poll();

    if (input.menuJustPressed) {
      this.persistSave();
      this.scene.start('TitleScene');
      return;
    }

    if (input.journalJustPressed || input.mapJustPressed) {
      this.audio.uiTick();
      this.setCarnetVisible(!this.showCarnet);
    }

    if (this.showCarnet) {
      this.refreshCarnetOverlay();
      return;
    }

    if (input.debugJustPressed) {
      this.showDebug = !this.showDebug;
      this.debugLabel.setVisible(this.showDebug);
    }

    // P0 — During hitstop, keep rendering ±2px micro-shake & impact bursts instead of dead freeze!
    if (this.hitstopTimer > 0) {
      this.hitstopTimer = Math.max(0, this.hitstopTimer - dt);
      if (this.hitstopTimer === 0) this.hitstopShakeIds.clear();
      this.minimalRenderer.stepEffects(this.minimalRenderer.getCombatFocus() > 0.5, dt * 0.35);
      this.renderAllVisualLayers();
      return;
    }

    if (this.belvedereTimer > 0) {
      this.belvedereTimer = Math.max(0, this.belvedereTimer - dt);
      this.belvedereCrest.setAlpha(Math.min(1, this.belvedereTimer / 0.6));
    }

    if (this.combat.absorbedProperty) {
      this.timeSinceImpulse += dt;
    }

    this.emptyCorePulseTimer = Math.max(0, this.emptyCorePulseTimer - dt);
    this.camKick.x *= Math.pow(0.02, dt);
    this.camKick.y *= Math.pow(0.02, dt);

    this.combat = stepCombatTimers(this.combat, dt);
    this.constructions = stepConstructions(this.constructions, dt);
    this.rebuildWorld();

    // 1. Player Physics
    const wasGrounded = this.player.grounded;
    const wasDash = this.player.dashTimer;
    this.player = stepPlayer(this.player, input, this.world, dt);

    if (wasDash <= 0 && this.player.dashTimer > 0) {
      this.audio.dash();
      this.kickCamera(this.player.facing * 5, 0);
      this.heroRenderer.triggerSquash(1.3, 0.78);
      this.heroRenderer.triggerActionEpure(
        this.player.x,
        this.player.y,
        this.player.facing === 1 ? 'right' : 'left',
        'dash',
        this.combat.activeDomain
      );
      this.heroRenderer.emitVectorSparks(this.player.x, this.player.y, CHALK_WHITE_HEX, 8);
    }
    if (wasGrounded && !this.player.grounded && this.player.vy < 0) {
      this.audio.jump();
      this.heroRenderer.triggerSquash(0.82, 1.24);
    } else if (!wasGrounded && this.player.grounded) {
      this.audio.land();
      this.heroRenderer.triggerSquash(1.22, 0.8);
    }

    if (this.player.dashTimer > 0) {
      this.ghostTimer -= dt;
      if (this.ghostTimer <= 0) {
        const accent = this.combat.activeDomain
          ? getDomainMeta(this.combat.activeDomain).accentHex
          : CHALK_WHITE_HEX;
        this.heroRenderer.spawnDashGhost(this.player.x, this.player.y, this.player.facing, accent);
        this.ghostTimer = 0.03;
      }
    }

    // 2. Step Equality Pair Mechanisms (=) — P3 expressive silent feedback!
    const mechStep = stepMechanismStates(
      this.mechanisms,
      this.player.x,
      this.player.y + this.player.height / 2,
      this.player.grounded,
      dt
    );
    this.mechanisms = mechStep.mechanisms;
    if (mechStep.movedSignificantly) {
      this.audio.mechanismPulse();
      this.kickCamera(0, 3);
      this.combat = recordNotebookEntry(this.combat, 'alg_balance_pair');
    }

    // 3. Calm Property Emitters (alg-03)
    (this.screen.emitters ?? []).forEach((em, idx) => {
      this.emitterTimers[idx] -= dt;
      if (this.emitterTimers[idx] <= 0) {
        this.emitterTimers[idx] = em.interval;
        this.projectiles.push({
          id: `em-${em.id}-${Math.round(this.elapsed * 1000)}`,
          x: em.x + em.dir * 14,
          y: em.y,
          vx: em.dir * 124,
          vy: 0,
          glyph: '−',
          property: em.property,
          friendly: false,
          radius: 9.5,
          life: 2.8
        });
      }
    });

    const aimDir = this.getAimDir(input);

    // 4. Verb 1 — Martial 3-Hit Combo + 4-Dir + Pogo Bounce
    if (input.attackJustPressed && this.player.attackCooldown <= 0) {
      this.player = { ...this.player, attackCooldown: PLAYER_CONSTANTS.attackCooldownTime };
      const combo = triggerComboAttack(this.combat);
      this.combat = combo.state;
      this.audio.slash(combo.stepUsed);
      this.heroRenderer.triggerActionEpure(
        this.player.x,
        this.player.y,
        aimDir,
        'slash',
        this.combat.activeDomain,
        combo.stepUsed
      );

      const slashRes = applyMartialSlashToRigs(
        this.player,
        this.rigs,
        aimDir,
        combo.damage,
        combo.breaksGuard
      );
      this.rigs = slashRes.rigs;

      let pogoHit = slashRes.pogoBounce;

      if (slashRes.hitIds.length > 0) {
        this.combat = addResonance(this.combat, combo.resonanceOnHit);
        this.audio.impact(combo.stepUsed);
        for (const id of slashRes.hitIds) this.hitstopShakeIds.add(id);

        const dirSign = aimDir === 'right' ? 1 : aimDir === 'left' ? -1 : 0;
        const hx = this.player.x + dirSign * 26;
        const hy = aimDir === 'up' ? this.player.y - 24 : aimDir === 'down' ? this.player.y + 22 : this.player.y - 6;
        this.minimalRenderer.pushImpact(hx, hy, 110);
        this.heroRenderer.emitVectorSparks(hx, hy, CHALK_WHITE_HEX, 14);

        if (slashRes.equilibriumBreak) {
          this.hitstopTimer = COMBAT_CONSTANTS.hitstopBreakMs / 1000;
          this.minimalRenderer.pushLocalFlash(hx, hy, 96, 0xe6c67a, 0.12);
          this.kickCamera(dirSign * 9, -4);
        } else {
          this.hitstopTimer = combo.hitstopMs / 1000;
          this.minimalRenderer.pushLocalFlash(hx, hy, 46, CHALK_WHITE_HEX, 0.04);
          this.kickCamera(dirSign * 5.5, aimDir === 'down' ? -5 : 0);
        }

        if (slashRes.absorbedFromBreak && !this.combat.absorbedProperty) {
          const isFirst = !this.hasEverAbsorbed;
          this.hasEverAbsorbed = true;
          this.timeSinceImpulse = 0;
          const abs = resolveParryAbsorption(this.combat, slashRes.absorbedFromBreak, false);
          this.combat = abs.state;
          this.heroRenderer.triggerAbsorptionTether(hx, hy, slashRes.absorbedFromBreak, isFirst);
          this.audio.parryAbsorb();
          this.persistSave();
        }

        // 3B Equality Construction Link Echo Damage
        for (const c of this.constructions) {
          if (c.kind !== 'equality-link' || c.linkedIds.length < 2) continue;
          const hitLinked = slashRes.hitIds.find((id) => c.linkedIds.includes(id));
          if (!hitLinked) continue;
          const otherId = c.linkedIds.find((id) => id !== hitLinked);
          if (!otherId) continue;
          this.rigs = this.rigs.map((r) => {
            if (r.id !== otherId || !r.alive) return r;
            const echo = damageGlyphRig({ ...r, invulnTimer: 0 }, 1, c.x, 0.25);
            this.minimalRenderer.pushImpact(r.x, r.y, 76);
            return echo.rig;
          });
        }
      }

      // Strike or downward-pogo '=' mechanisms (5A discovery!)
      this.mechanisms = this.mechanisms.map((m) => {
        const [rA, rB] = mechanismToRects(m);
        const cx = this.player.x + (aimDir === 'right' ? 26 : aimDir === 'left' ? -26 : 0);
        const cy = this.player.y + (aimDir === 'down' ? 24 : aimDir === 'up' ? -24 : 0);
        const nearA = rectsOverlap(cx - 22, cy - 18, 44, 36, rA.x, rA.y, rA.width, rA.height);
        const nearB = rectsOverlap(cx - 22, cy - 18, 44, 36, rB.x, rB.y, rB.width, rB.height);
        if (nearA || nearB) {
          this.audio.mechanismPulse();
          this.kickCamera(0, 3);
          this.minimalRenderer.pushImpact(cx, cy, 86);
          this.combat = recordNotebookEntry(this.combat, 'alg_balance_pair');
          if (aimDir === 'down' && !this.player.grounded) pogoHit = true;
          return interactWithMechanism(m, 'strike');
        }
        return m;
      });

      if (aimDir === 'down' && !this.player.grounded) {
        for (const c of this.constructions) {
          if (
            rectsOverlap(
              this.player.x - 18,
              this.player.y + 2,
              36,
              30,
              c.x - c.width / 2,
              c.y - c.height / 2,
              c.width,
              c.height
            )
          ) {
            pogoHit = true;
            this.audio.mechanismPulse();
          }
        }
      }

      if (pogoHit) {
        this.player = { ...this.player, vy: -276, grounded: false };
      }
    }

    // 5. Verb 2 — 3A Parade / Absorption
    if (input.parryJustPressed) {
      const parryRes = triggerParry(this.combat);
      this.combat = parryRes.state;
      if (parryRes.triggered) {
        this.heroRenderer.triggerActionEpure(
          this.player.x,
          this.player.y,
          aimDir,
          'parry',
          this.combat.activeDomain
        );
        this.audio.dash();
      }
    }

    if (this.combat.parryActiveTimer > 0) {
      let absorbedProp = null as ReturnType<typeof createCoreCombatState>['absorbedProperty'];
      let tetherSrc = { x: this.player.x, y: this.player.y - 12 };

      this.projectiles = this.projectiles.map((p) => {
        if (p.friendly) return p;
        const dist = Math.hypot(p.x - this.player.x, p.y - (this.player.y - 8));
        if (dist <= 40) {
          absorbedProp = p.property;
          tetherSrc = { x: p.x, y: p.y };
          return { ...p, friendly: true, vx: -p.vx * 1.5, vy: -p.vy * 1.15, life: 3.0 };
        }
        return p;
      });

      if (!absorbedProp) {
        this.rigs = this.rigs.map((r) => {
          if (!r.alive || absorbedProp) return r;
          const dist = Math.hypot(r.x - this.player.x, r.y - this.player.y);
          if (dist <= 64 && (r.aiState === 'attack' || r.aiState === 'telegraph')) {
            absorbedProp = r.absorbableProperty;
            tetherSrc = { x: r.x, y: r.y };
            this.hitstopShakeIds.add(r.id);
            return { ...r, aiState: 'staggered', aiTimer: 1.2, telegraph: null, flashTimer: 0.04 };
          }
          return r;
        });
      }

      if (absorbedProp) {
        const isFirst = !this.hasEverAbsorbed;
        this.hasEverAbsorbed = true;
        this.timeSinceImpulse = 0;
        const abs = resolveParryAbsorption(this.combat, absorbedProp);
        this.combat = abs.state;
        this.hitstopTimer = abs.hitstopMs / 1000;
        this.kickCamera(-this.player.facing * 6, -3);
        this.audio.parryAbsorb();
        this.minimalRenderer.pushLocalFlash(this.player.x, this.player.y - 12, 76, 0xe6c67a, 0.09);
        this.minimalRenderer.pushImpact(this.player.x, this.player.y, 130);
        this.heroRenderer.triggerAbsorptionTether(tetherSrc.x, tetherSrc.y, absorbedProp, isFirst);
        this.heroRenderer.emitVectorSparks(this.player.x, this.player.y - 8, 0xe6c67a, 20);
        this.persistSave();
      }
    }

    // 6. Verb 3 — 3C Dedicated Physical ImpulseWave
    if (input.impulseJustPressed) {
      if (!this.combat.absorbedProperty) {
        this.emptyCorePulseTimer = 0.25;
        this.audio.uiTick();
      } else if (this.combat.impulseCooldownTimer <= 0) {
        this.timeSinceImpulse = 0;
        const dirX = aimDir === 'right' ? 1 : aimDir === 'left' ? -1 : 0;
        const dirY = aimDir === 'up' ? -1 : aimDir === 'down' ? 1 : 0;
        const fired = spawnImpulseWave(
          this.combat,
          this.player.x,
          this.player.y - 10,
          dirX || this.player.facing,
          dirY
        );
        this.combat = fired.state;
        if (fired.wave) {
          this.impulseWaves.push(fired.wave);
          this.audio.impulse();
          this.kickCamera(-(dirX || this.player.facing) * 4.5, 0);
          this.heroRenderer.triggerActionEpure(
            this.player.x,
            this.player.y,
            aimDir,
            'impulse',
            this.combat.activeDomain
          );
        }
      }
    }

    this.impulseWaves = stepImpulseWaves(
      this.impulseWaves,
      dt,
      this.screen.width,
      this.screen.height
    );

    for (const wave of this.impulseWaves) {
      if (wave.consumed) continue;

      // A) Reflect hostile projectiles
      for (let pi = 0; pi < this.projectiles.length; pi++) {
        const p = this.projectiles[pi];
        if (!p.friendly && Math.hypot(p.x - wave.x, p.y - wave.y) <= wave.radius + p.radius + 8) {
          this.projectiles[pi] = { ...p, friendly: true, vx: -p.vx * 1.5, vy: -p.vy * 1.15, life: 3.0 };
          wave.consumed = true;
          this.combat = addResonance(this.combat, 22);
          this.hitstopTimer = COMBAT_CONSTANTS.hitstopParryOrImpulseMs / 1000;
          this.minimalRenderer.pushLocalFlash(p.x, p.y, 64, 0xe6c67a, 0.08);
          this.heroRenderer.emitVectorSparks(p.x, p.y, 0xe6c67a, 14);
          this.audio.impact(1);
          break;
        }
      }
      if (wave.consumed) continue;

      // B) Strike GlyphRigs (with P2 '= 0' Mathematical Annihilation when − hits +!)
      for (let ri = 0; ri < this.rigs.length; ri++) {
        const r = this.rigs[ri];
        if (!r.alive || r.aiState === 'assemble') continue;
        const hitPart = r.parts.some(
          (pt) => Math.hypot(r.x + pt.x - wave.x, r.y + pt.y - wave.y) <= wave.radius + pt.radius + 6
        );
        if (hitPart) {
          wave.consumed = true;
          this.combat = addResonance(this.combat, 24);
          const sourcePol = wave.property === 'invert' ? (-1 as const) : undefined;
          const dmg = damageGlyphRig(
            { ...r, invulnTimer: 0 },
            2,
            wave.x,
            0.85,
            wave.property === 'invert',
            wave.property === 'balance',
            sourcePol
          );
          this.rigs[ri] = dmg.rig;
          this.hitstopShakeIds.add(r.id);

          if (dmg.annihilated) {
            this.triggerAnnihilationZero(r.x, r.y, r.id);
          } else {
            this.hitstopTimer = COMBAT_CONSTANTS.hitstopParryOrImpulseMs / 1000;
            this.minimalRenderer.pushLocalFlash(wave.x, wave.y, 76, 0xe6c67a, 0.09);
            this.kickCamera(wave.vx >= 0 ? 7 : -7, -2);
            this.heroRenderer.emitVectorSparks(wave.x, wave.y, 0xe6c67a, 18);
            this.audio.impact(2);
          }
          break;
        }
      }
      if (wave.consumed) continue;

      // C) 5C Systemic interaction with Equality Pair Mechanisms (=)
      for (let mi = 0; mi < this.mechanisms.length; mi++) {
        const [rA, rB] = mechanismToRects(this.mechanisms[mi]);
        const midX = (rA.x + rA.width / 2 + rB.x + rB.width / 2) / 2;
        const midY = (rA.y + rB.y) / 2;
        const hitFulcrum = Math.hypot(midX - wave.x, midY - wave.y) <= wave.radius + 26;
        const hitPlatA = rectsOverlap(
          wave.x - wave.radius,
          wave.y - wave.radius,
          wave.radius * 2,
          wave.radius * 2,
          rA.x,
          rA.y,
          rA.width,
          rA.height
        );
        const hitPlatB = rectsOverlap(
          wave.x - wave.radius,
          wave.y - wave.radius,
          wave.radius * 2,
          wave.radius * 2,
          rB.x,
          rB.y,
          rB.width,
          rB.height
        );

        if (hitFulcrum || hitPlatA || hitPlatB) {
          wave.consumed = true;
          const impRes = applyImpulse(
            { ...this.combat, impulseCooldownTimer: 0, absorbedProperty: wave.property },
            'mechanism'
          );
          this.combat = {
            ...this.combat,
            discoveredNotebook: impRes.state.discoveredNotebook,
            resonance: impRes.state.resonance
          };
          this.mechanisms[mi] = interactWithMechanism(
            this.mechanisms[mi],
            wave.property === 'invert' ? 'invert' : 'balance'
          );
          this.hitstopTimer = COMBAT_CONSTANTS.hitstopParryOrImpulseMs / 1000;
          this.minimalRenderer.pushLocalFlash(midX, midY, 88, 0xe6c67a, 0.08);
          this.heroRenderer.emitVectorSparks(midX, midY, 0xe6c67a, 16);
          this.audio.parryAbsorb();
          this.persistSave();
          break;
        }
      }
    }

    // 7. Verb 4 — 3B Dedicated Construction (0 ms latency, full Resonance!)
    const nowFull = canConstruct(this.combat);
    if (nowFull && !this.wasResonanceFull) {
      this.audio.uiTick();
    }
    this.wasResonanceFull = nowFull;

    if (input.constructJustPressed && nowFull) {
      const aliveIds = this.rigs.filter((r) => r.alive).map((r) => r.id);
      const built = spawnConstruction(
        this.combat,
        this.screen.domain,
        this.player.x,
        this.player.y,
        this.player.facing,
        aliveIds
      );
      if (built.construction) {
        this.combat = built.state;
        this.wasResonanceFull = false;
        this.constructions.push(built.construction);
        this.hitstopTimer = built.hitstopMs / 1000;
        this.audio.construct();
        this.kickCamera(0, -4);
        this.minimalRenderer.pushLocalFlash(built.construction.x, built.construction.y, 92, 0xe6c67a, 0.08);
        this.heroRenderer.emitVectorSparks(built.construction.x, built.construction.y, 0xe6c67a, 20);
        this.heroRenderer.triggerActionEpure(
          this.player.x,
          this.player.y,
          aimDir,
          'construct',
          this.combat.activeDomain
        );
        this.persistSave();
      }
    }

    // 8. Step GlyphRigs & Projectiles
    const newProjectiles: RigProjectile[] = [];
    this.rigs = this.rigs.map((r) => {
      const step = stepGlyphRig(r, this.player, dt, this.elapsed);
      if (step.spawnedProjectiles.length > 0) newProjectiles.push(...step.spawnedProjectiles);
      if (step.rig.justLockedAssembly) {
        this.audio.bossAssemblyLock();
        this.minimalRenderer.pushLocalFlash(step.rig.x, step.rig.y, 130, 0xe6c67a, 0.11);
        this.kickCamera(0, -6);
      } else if (step.rig.justEmittedAudioPulse) {
        this.audio.enemyPulse(isRigBoss(step.rig.archetype));
      }
      if (step.rig.justBrokePhase) {
        this.hitstopTimer = COMBAT_CONSTANTS.hitstopBreakMs / 1000;
        this.hitstopShakeIds.add(step.rig.id);
        this.minimalRenderer.pushLocalFlash(step.rig.x, step.rig.y, 150, 0xe6c67a, 0.12);
        this.kickCamera(0, -8);
        this.combat = recordNotebookEntry(this.combat, 'boss_sovereign_equation');
      }
      return step.rig;
    });
    this.projectiles.push(...newProjectiles);
    this.projectiles = stepRigProjectiles(
      this.projectiles,
      dt,
      this.screen.width,
      this.screen.height
    );

    // Active 3B '=' Construction reflects hostile projectiles
    this.projectiles = this.projectiles.map((p) => {
      if (p.friendly) return p;
      for (const c of this.constructions) {
        if (
          rectsOverlap(
            p.x - p.radius,
            p.y - p.radius,
            p.radius * 2,
            p.radius * 2,
            c.x - c.width / 2,
            c.y - c.height / 2,
            c.width,
            c.height
          )
        ) {
          this.audio.impulse();
          this.minimalRenderer.pushLocalFlash(p.x, p.y, 58, 0xe6c67a, 0.06);
          return { ...p, friendly: true, vx: -p.vx * 1.45, vy: -p.vy * 1.1, life: 2.8 };
        }
      }
      return p;
    });

    // Friendly projectiles strike enemies / boss (with '= 0' Annihilation on opposite sign!)
    for (let pi = this.projectiles.length - 1; pi >= 0; pi--) {
      const p = this.projectiles[pi];
      if (!p.friendly) continue;
      let consumed = false;
      const projPolarity: 1 | -1 = p.glyph === '−' ? -1 : 1;
      this.rigs = this.rigs.map((r) => {
        if (consumed || !r.alive || r.aiState === 'assemble') return r;
        for (const part of r.parts) {
          const d = Math.hypot(r.x + part.x - p.x, r.y + part.y - p.y);
          if (d <= part.radius + p.radius + 6) {
            consumed = true;
            const dmg = damageGlyphRig(
              { ...r, invulnTimer: 0 },
              3,
              p.x,
              0.8,
              p.property === 'invert',
              false,
              projPolarity
            );
            this.hitstopShakeIds.add(r.id);
            if (dmg.annihilated) {
              this.triggerAnnihilationZero(r.x, r.y, r.id);
            } else {
              this.audio.impact(2);
              this.hitstopTimer = COMBAT_CONSTANTS.hitstopParryOrImpulseMs / 1000;
              this.kickCamera(p.vx >= 0 ? 6 : -6, -2);
              this.minimalRenderer.pushLocalFlash(p.x, p.y, 84, 0xe6c67a, 0.09);
              this.heroRenderer.emitVectorSparks(p.x, p.y, 0xe6c67a, 18);
            }
            return dmg.rig;
          }
        }
        return r;
      });
      if (consumed) this.projectiles.splice(pi, 1);
    }

    // Boss Defeat -> 7C 0.45s Silence + Resolved Chord + Axiom Wave (6B)!
    for (const r of this.rigs) {
      if (isRigBoss(r.archetype) && !r.alive && !this.saveData.defeatedBosses.includes(r.id)) {
        this.saveData.defeatedBosses.push(r.id);
        if (!this.saveData.awakenedDomains.includes('algebra')) {
          this.saveData.awakenedDomains.push('algebra');
        }
        this.combat = recordNotebookEntry(this.combat, 'boss_sovereign_equation');
        this.combat = recordNotebookEntry(this.combat, 'axiom_wave_algebra');
        this.persistSave();

        this.hitstopTimer = COMBAT_CONSTANTS.hitstopBreakMs / 1000;
        this.kickCamera(0, -10);
        this.minimalRenderer.pushLocalFlash(r.x, r.y, 220, 0xe6c67a, 0.14);
        this.minimalRenderer.triggerAxiomWave(r.x, r.y, 'algebra');
        this.heroRenderer.emitVectorSparks(r.x, r.y, 0xe6c67a, 32);
        this.audio.playAxiomClimax('algebra');
      }
    }

    // Player contact damage
    for (const r of this.rigs) {
      if (playerTouchesRig(this.player, r)) {
        const prevHp = this.player.hp;
        this.player = damagePlayer(this.player, 1, r.x);
        if (this.player.hp < prevHp || !this.player.alive) {
          this.audio.hurt();
          this.kickCamera(this.player.x >= r.x ? 8 : -8, -4);
          this.heroRenderer.emitVectorSparks(this.player.x, this.player.y, CHALK_WHITE_HEX, 14);
        }
        break;
      }
    }
    for (let pi = this.projectiles.length - 1; pi >= 0; pi--) {
      const p = this.projectiles[pi];
      if (playerTouchesRigProjectile(this.player, p)) {
        const prevHp = this.player.hp;
        this.player = damagePlayer(this.player, 1, p.x);
        this.projectiles.splice(pi, 1);
        if (this.player.hp < prevHp || !this.player.alive) {
          this.audio.hurt();
          this.kickCamera(this.player.x >= p.x ? 7 : -7, -3);
        }
        break;
      }
    }

    if (!this.player.alive) {
      this.saveData.deaths += 1;
      this.persistSave();
      this.loadScreen(this.screen.id);
      return;
    }

    // 9. Secret Belvedere Check in origin-core (6B validation!)
    if (
      this.screen.belvedereZone &&
      this.saveData.awakenedDomains.includes(this.screen.belvedereZone.requiredDomain) &&
      rectsOverlap(
        this.player.x - this.player.width / 2,
        this.player.y - this.player.height / 2,
        this.player.width,
        this.player.height,
        this.screen.belvedereZone.x,
        this.screen.belvedereZone.y,
        this.screen.belvedereZone.width,
        this.screen.belvedereZone.height
      )
    ) {
      if (!this.saveData.reachedBelvedere) {
        this.saveData.reachedBelvedere = true;
        this.persistSave();
        this.belvedereTimer = 4.5;
        this.minimalRenderer.triggerAxiomWave(this.player.x, this.player.y, 'algebra');
        this.audio.playAxiomClimax('algebra');
      }
    }

    // 10. Seamless Portal-Free Edge Transitions (East locked during active Boss duel!)
    const arenaLockedEast = this.rigs.some((r) => isRigBoss(r.archetype) && r.alive);
    const movingWest = input.left || (this.player.dashTimer > 0 && this.player.dashDir === -1);
    const movingEast = input.right || (this.player.dashTimer > 0 && this.player.dashDir === 1);
    for (const edge of this.screen.edges) {
      if (
        edge.edge === 'west' &&
        this.player.x <= this.player.width / 2 + 2 &&
        movingWest &&
        this.player.y >= (edge.minCoord ?? 0) &&
        this.player.y <= (edge.maxCoord ?? this.screen.height)
      ) {
        this.audio.dash();
        this.loadScreen(edge.targetScreenId, edge.targetSpawn, this.player.hp);
        return;
      }
      if (
        edge.edge === 'east' &&
        !arenaLockedEast &&
        this.player.x >= this.screen.width - this.player.width / 2 - 2 &&
        movingEast &&
        this.player.y >= (edge.minCoord ?? 0) &&
        this.player.y <= (edge.maxCoord ?? this.screen.height)
      ) {
        this.audio.dash();
        this.loadScreen(edge.targetScreenId, edge.targetSpawn, this.player.hp);
        return;
      }
    }

    // 11. Step visual systems & render all layers
    const hasAliveEnemies = this.rigs.some((r) => r.alive);
    const inCombatFocus = Boolean(this.screen.isCombatZone && hasAliveEnemies);
    this.minimalRenderer.stepEffects(inCombatFocus, dt);
    this.heroRenderer.step(this.player, dt, this.elapsed);

    this.cameraTarget.x = this.player.x + this.player.facing * 22 + this.camKick.x;
    this.cameraTarget.y = this.player.y - 8 + this.camKick.y;

    this.renderAllVisualLayers();
  }

  private renderMinimalHud(): void {
    const g = this.hudGfx;
    g.clear();

    const coreAccent = this.combat.activeDomain
      ? getDomainMeta(this.combat.activeDomain).accentHex
      : CHALK_WHITE_HEX;

    // 1. Acclaimed Minimalist Top-Left HUD (Hollow Diamond Core + Resonance Arc + 5 Chalk Shards)
    const cx = 38;
    const cy = 36;
    const resRatio = this.combat.resonance / COMBAT_CONSTANTS.maxResonance;
    const resFull = canConstruct(this.combat);
    const emptyKick = this.emptyCorePulseTimer > 0 ? Math.sin(this.elapsed * 40) * 2.5 : 0;

    g.lineStyle(1.3, 0x334155, 0.72);
    g.strokeCircle(cx, cy, 20);
    if (resRatio > 0) {
      g.lineStyle(resFull ? 2.6 : 1.9, resFull ? 0xe6c67a : CHALK_WHITE_HEX, 1);
      g.beginPath();
      g.arc(cx, cy, 20, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * resRatio, false);
      g.strokePath();
    }

    const dx = cx + emptyKick;
    g.fillStyle(INK_BG_HEX, 0.98);
    g.beginPath();
    g.moveTo(dx, cy - 12);
    g.lineTo(dx + 9.5, cy);
    g.lineTo(dx, cy + 12);
    g.lineTo(dx - 9.5, cy);
    g.closePath();
    g.fillPath();
    g.lineStyle(2, coreAccent, 1);
    g.strokePath();

    if (this.combat.absorbedProperty) {
      const sym = PROPERTY_METADATA[this.combat.absorbedProperty].symbol;
      g.lineStyle(2, CHALK_WHITE_HEX, 1);
      if (sym === '−') {
        g.lineBetween(dx - 4, cy, dx + 4, cy);
      } else if (sym === '=') {
        g.lineBetween(dx - 4, cy - 1.8, dx + 4, cy - 1.8);
        g.lineBetween(dx - 4, cy + 1.8, dx + 4, cy + 1.8);
      }
    }

    for (let i = 0; i < this.player.maxHp; i++) {
      const hx = 78 + i * 22;
      const hy = 36;
      g.beginPath();
      g.moveTo(hx, hy - 8);
      g.lineTo(hx + 5.8, hy);
      g.lineTo(hx, hy + 8);
      g.lineTo(hx - 5.8, hy);
      g.closePath();
      if (i < this.player.hp) {
        g.fillStyle(CHALK_WHITE_HEX, 0.96);
        g.fillPath();
      } else {
        g.lineStyle(1.3, 0x475569, 0.85);
        g.strokePath();
      }
    }

    // 2. P2 — Diegetic Compact Graduated Boss Equilibrium Line (280px instead of generic 440px bar!)
    const boss = this.rigs.find((r) => isRigBoss(r.archetype) && r.alive);
    if (boss) {
      const barW = 280;
      const barX = 480 - barW / 2;
      const barY = 502;

      // Graduated track + 50% Phase 2 notch
      g.lineStyle(1, 0x475569, 0.82);
      g.lineBetween(barX, barY, barX + barW, barY);
      g.lineBetween(barX, barY - 4, barX, barY + 4);
      g.lineBetween(barX + barW, barY - 4, barX + barW, barY + 4);
      g.lineStyle(1.2, 0xe6c67a, 0.7);
      g.lineBetween(480, barY - 5, 480, barY + 5);

      // Symmetrical shrinking equilibrium vitality line from center outward!
      const halfHp = (barW / 2) * (boss.hp / boss.maxHp);
      g.lineStyle(2.6, boss.phase === 2 ? 0xe6c67a : CHALK_WHITE_HEX, 0.98);
      g.lineBetween(480 - halfHp, barY, 480 + halfHp, barY);

      // Live balance tilt diamond pivot
      const pivotX = 480 + boss.balanceTilt * 56;
      g.fillStyle(INK_BG_HEX, 1);
      g.beginPath();
      g.moveTo(pivotX, barY - 5);
      g.lineTo(pivotX + 4.5, barY);
      g.lineTo(pivotX, barY + 5);
      g.lineTo(pivotX - 4.5, barY);
      g.closePath();
      g.fillPath();
      g.lineStyle(1.4, 0xe6c67a, 1);
      g.strokePath();

      this.bossLabel.setVisible(true);
    } else {
      this.bossLabel.setVisible(false);
    }
  }

  private renderDebug(): void {
    this.debugGfx.clear();
    if (!this.showDebug) return;

    const fps = Math.round(this.game.loop.actualFps);
    this.debugLabel.setText(
      `FPS:${fps}  screen:${this.screen.id}  focus:${this.minimalRenderer.getCombatFocus().toFixed(2)}  ` +
        `core:${this.combat.absorbedProperty ?? 'void'}  res:${this.combat.resonance}%  ` +
        `pos:(${this.player.x.toFixed(0)},${this.player.y.toFixed(0)})`
    );

    this.debugGfx.lineStyle(1, 0xe6c67a, 0.9);
    this.debugGfx.strokeRect(
      this.player.x - this.player.width / 2,
      this.player.y - this.player.height / 2,
      this.player.width,
      this.player.height
    );
    this.debugGfx.lineBetween(
      this.player.x,
      this.player.y,
      this.player.x + this.player.vx * 0.12,
      this.player.y + this.player.vy * 0.12
    );

    for (const r of this.rigs) {
      if (!r.alive) continue;
      for (const p of r.parts) {
        this.debugGfx.strokeCircle(r.x + p.x, r.y + p.y, p.radius);
      }
    }
  }
}
