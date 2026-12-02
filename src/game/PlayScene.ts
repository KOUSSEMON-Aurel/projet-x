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
  stepCombatTimers,
  stepConstructions,
  triggerComboAttack,
  triggerParry,
  type ActiveConstruction,
  type CoreCombatState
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

/**
 * V2 Phase 0 PlayScene — "Démo Éveil — Algèbre"
 * - 5 continuous portal-free screens (origin-core <-> alg-01 <-> alg-02 <-> alg-03 <-> alg-boss)
 * - 100% vector rendering (MinimalRenderer 1C + HeroEpureRenderer 2B/2C + GlyphRigRenderer 4C/5B)
 * - 4 dedicated combat verbs (Combo + Parry/Absorb 3A + Impulse 3C + Construction 3B at 0ms latency)
 * - Soft harmonically quantized Web Audio (MathAudioEngine 7C)
 * - Zero tutorial text boxes!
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

  private hudGfx!: Phaser.GameObjects.Graphics;
  private debugGfx!: Phaser.GameObjects.Graphics;
  private carnetGfx!: Phaser.GameObjects.Graphics;
  private carnetPanel!: Phaser.GameObjects.Container;
  private carnetTitle!: Phaser.GameObjects.Text;
  private carnetBody!: Phaser.GameObjects.Text;

  private bossLabel!: Phaser.GameObjects.Text;
  private cornerHint!: Phaser.GameObjects.Text;
  private belvedereCrest!: Phaser.GameObjects.Text;
  private belvedereTimer = 0;
  private debugLabel!: Phaser.GameObjects.Text;

  private elapsed = 0;
  private hitstopTimer = 0;
  private invertFlashTimer = 0;
  private ghostTimer = 0;
  private showCarnet = false;
  private showDebug = false;
  private cameraTarget = { x: 0, y: 0 };

  constructor() {
    super('PlayScene');
  }

  create(): void {
    this.cameras.main.setBackgroundColor(INK_BG_HEX);
    this.cameras.main.setZoom(1.6);

    this.hudCam = this.cameras.add(0, 0, 960, 540);
    this.hudCam.setScroll(0, 0).setZoom(1);

    this.inputCtrl = new InputController(this);
    this.saveData = this.saveStore.load('origin-core');
    this.combat = createCoreCombatState(
      this.saveData.absorbedProperty,
      this.saveData.discoveredNotebook
    );

    this.input.keyboard?.on('keydown', () => this.audio.unlock());
    this.input.on('pointerdown', () => this.audio.unlock());

    this.minimalRenderer = new MinimalRenderer(this, this.hudCam);
    this.heroRenderer = new HeroEpureRenderer(this, this.hudCam);
    this.rigRenderer = new GlyphRigRenderer(this, this.hudCam);

    this.debugGfx = this.add.graphics().setDepth(35);
    this.hudCam.ignore(this.debugGfx);

    // Minimalist HD Vector HUD (hudCam 960x540)
    this.hudGfx = this.add.graphics().setScrollFactor(0).setDepth(80);

    this.cornerHint = this.add
      .text(942, 16, '[Tab] Carnet', {
        fontFamily: 'Georgia, serif',
        fontSize: '12px',
        color: '#94A3B8'
      })
      .setOrigin(1, 0)
      .setScrollFactor(0)
      .setDepth(81)
      .setAlpha(0.75);

    this.bossLabel = this.add
      .text(480, 492, 'L’ÉQUATION SOUVERAINE', {
        fontFamily: 'Georgia, serif',
        fontSize: '14px',
        color: CHALK_WHITE_CSS
      })
      .setOrigin(0.5, 1)
      .setScrollFactor(0)
      .setDepth(82)
      .setVisible(false);

    this.belvedereCrest = this.add
      .text(480, 140, '◇   ÉVEIL  ALGÈBRE  ACCOMPLI   ◇', {
        fontFamily: 'Georgia, serif',
        fontSize: '20px',
        color: '#E6C67A'
      })
      .setOrigin(0.5)
      .setScrollFactor(0)
      .setDepth(85)
      .setAlpha(0);

    this.debugLabel = this.add
      .text(18, 72, '', {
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

  private createCarnetOverlay(): void {
    const shade = this.add.rectangle(480, 270, 960, 540, INK_BG_HEX, 0.86);
    const frame = this.add
      .rectangle(480, 270, 780, 430, INK_BG_HEX, 0.98)
      .setStrokeStyle(1.5, CHALK_WHITE_HEX, 0.8);

    this.carnetTitle = this.add
      .text(480, 82, 'CARNET  DE  TERRAIN   ·   CONTINUUM', {
        fontFamily: 'Georgia, serif',
        fontSize: '18px',
        color: '#E6C67A'
      })
      .setOrigin(0.5);

    this.carnetGfx = this.add.graphics();

    this.carnetBody = this.add
      .text(130, 214, '', {
        fontFamily: 'Georgia, serif',
        fontSize: '13px',
        color: CHALK_WHITE_CSS,
        lineSpacing: 8,
        wordWrap: { width: 700 }
      })
      .setOrigin(0, 0);

    const footer = this.add
      .text(480, 464, '[Tab / M] Fermer   ·   [Échap] Menu', {
        fontFamily: 'Georgia, serif',
        fontSize: '12px',
        color: '#94A3B8'
      })
      .setOrigin(0.5);

    this.carnetPanel = this.add
      .container(0, 0, [shade, frame, this.carnetTitle, this.carnetGfx, this.carnetBody, footer])
      .setScrollFactor(0)
      .setDepth(92)
      .setVisible(false);
  }

  private refreshCarnetOverlay(): void {
    const g = this.carnetGfx;
    g.clear();

    // Top half: Minimalist vector Continuum Map of the 5 screens (gx 0..4)
    const cellW = 104;
    const cellH = 38;
    const gap = 22;
    const totalW = 5 * cellW + 4 * gap;
    const startX = 480 - totalW / 2;
    const rowY = 128;

    // Continuous unbroken baseline connecting visited adjacent screens
    g.lineStyle(1.6, CHALK_WHITE_HEX, 0.45);
    g.lineBetween(startX + cellW / 2, rowY + cellH / 2, startX + totalW - cellW / 2, rowY + cellH / 2);

    const awakenedSet = new Set(this.saveData.awakenedDomains);
    for (const s of PHASE0_SCREENS) {
      const visited = this.saveData.visitedScreens.includes(s.id);
      const x = startX + s.mapPos.gx * (cellW + gap);
      const y = rowY;
      const isCurrent = s.id === this.screen.id;
      const accent = getDomainMeta(s.domain).accentHex;

      g.fillStyle(INK_BG_HEX, 0.96);
      g.fillRect(x, y, cellW, cellH);
      g.lineStyle(isCurrent ? 2.2 : 1.2, visited ? accent : 0x334155, visited ? 0.92 : 0.45);
      g.strokeRect(x, y, cellW, cellH);

      if (isCurrent) {
        const cx = x + cellW / 2;
        const cy = y + cellH / 2;
        g.lineStyle(1.8, CHALK_WHITE_HEX, 1);
        g.beginPath();
        g.moveTo(cx, cy - 7);
        g.lineTo(cx + 6, cy);
        g.lineTo(cx, cy + 7);
        g.lineTo(cx - 6, cy);
        g.closePath();
        g.strokePath();
      }
    }

    // Subtle divider
    g.lineStyle(1, CHALK_WHITE_HEX, 0.25);
    g.lineBetween(126, 194, 834, 194);

    // Bottom half: Discovered Carnet de Terrain entries + animated mini geometric icons
    const entries = this.combat.discoveredNotebook
      .map((id) => NOTEBOOK_CATALOG[id])
      .filter(Boolean);

    if (entries.length === 0) {
      this.carnetBody.setText(
        'Aucune loi encore consignée.\nExplorez vers l’Ouest, observez les signes = et parez les opérateurs.'
      );
      return;
    }

    const lines: string[] = [];
    entries.forEach((e, idx) => {
      const iy = 224 + idx * 32;
      // Animated minimalist vector icon beside each notebook entry
      const pulse = Math.sin(this.elapsed * 3 + idx) * 2;
      g.lineStyle(1.4, getDomainMeta(e.domain).accentHex, 0.9);
      g.strokeCircle(110, iy, 8);
      if (e.diagramKind === 'balance-pair') {
        g.lineBetween(105, iy - 2 + pulse * 0.3, 115, iy - 2 - pulse * 0.3);
        g.lineBetween(105, iy + 2 - pulse * 0.3, 115, iy + 2 + pulse * 0.3);
      } else if (e.diagramKind === 'invert-sign') {
        g.lineBetween(105, iy, 115, iy);
      } else if (e.diagramKind === 'superposition') {
        g.beginPath();
        g.moveTo(110, iy - 4);
        g.lineTo(114, iy);
        g.lineTo(110, iy + 4);
        g.lineTo(106, iy);
        g.closePath();
        g.strokePath();
      } else {
        g.strokeRect(106, iy - 4, 8, 8);
      }

      lines.push(`[ ${e.symbol} ]  ${e.title}  —  ${e.intuitiveRule}   (${e.mathNote})`);
    });

    if (awakenedSet.has('algebra')) {
      lines.push('');
      lines.push('◇  Sceau d’Algèbre éveillé — Les Nœuds de Superposition à L’Origine sont solides.');
    }

    this.carnetBody.setText(lines.join('\n'));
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
    this.emitterTimers = (this.screen.emitters ?? []).map((e) => e.interval * 0.5);
    this.projectiles = [];
    this.constructions = [];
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
      this.showCarnet = !this.showCarnet;
      this.carnetPanel.setVisible(this.showCarnet);
      this.audio.uiTick();
      if (this.showCarnet) this.refreshCarnetOverlay();
    }

    if (this.showCarnet) {
      this.refreshCarnetOverlay();
      return;
    }

    if (input.debugJustPressed) {
      this.showDebug = !this.showDebug;
      this.debugLabel.setVisible(this.showDebug);
    }

    if (this.invertFlashTimer > 0) {
      this.invertFlashTimer = Math.max(0, this.invertFlashTimer - dt);
      this.cameras.main.setBackgroundColor(this.invertFlashTimer > 0 ? 0xf2f5fa : INK_BG_HEX);
    }

    if (this.hitstopTimer > 0) {
      this.hitstopTimer = Math.max(0, this.hitstopTimer - dt);
      return;
    }

    if (this.belvedereTimer > 0) {
      this.belvedereTimer = Math.max(0, this.belvedereTimer - dt);
      this.belvedereCrest.setAlpha(Math.min(1, this.belvedereTimer / 0.6));
    }

    this.combat = stepCombatTimers(this.combat, dt);
    this.constructions = stepConstructions(this.constructions, dt);
    this.rebuildWorld();

    // 1. Player Physics (reusing our rock-solid curve/segment controller & game feel!)
    const wasGrounded = this.player.grounded;
    const wasDash = this.player.dashTimer;
    this.player = stepPlayer(this.player, input, this.world, dt);

    if (wasDash <= 0 && this.player.dashTimer > 0) {
      this.audio.dash();
      this.heroRenderer.triggerSquash(1.34, 0.76);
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
      this.heroRenderer.triggerSquash(0.8, 1.26);
    } else if (!wasGrounded && this.player.grounded) {
      this.audio.land();
      this.heroRenderer.triggerSquash(1.25, 0.78);
    }

    if (this.player.dashTimer > 0) {
      this.ghostTimer -= dt;
      if (this.ghostTimer <= 0) {
        const accent = this.combat.activeDomain
          ? getDomainMeta(this.combat.activeDomain).accentHex
          : CHALK_WHITE_HEX;
        this.heroRenderer.spawnDashGhost(this.player.x, this.player.y, this.player.facing, accent);
        this.ghostTimer = 0.032;
      }
    }

    // 2. Step Equality Pair Mechanisms (=) — 5A immediate silent feedback!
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
      this.combat = recordNotebookEntry(this.combat, 'alg_balance_pair');
    }

    // 3. Calm Property Emitters (alg-03)
    (this.screen.emitters ?? []).forEach((em, idx) => {
      this.emitterTimers[idx] -= dt;
      if (this.emitterTimers[idx] <= 0) {
        this.emitterTimers[idx] = em.interval;
        this.projectiles.push({
          id: `em-${em.id}-${Math.round(this.elapsed * 1000)}`,
          x: em.x + em.dir * 12,
          y: em.y,
          vx: em.dir * 118,
          vy: 0,
          glyph: '−',
          property: em.property,
          friendly: false,
          radius: 9,
          life: 2.6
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

      // Strike GlyphRigs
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
        const hx = aimDir === 'right' ? this.player.x + 22 : aimDir === 'left' ? this.player.x - 22 : this.player.x;
        const hy = aimDir === 'up' ? this.player.y - 22 : aimDir === 'down' ? this.player.y + 22 : this.player.y;
        this.minimalRenderer.pushImpact(hx, hy, 108);
        this.heroRenderer.emitVectorSparks(hx, hy, CHALK_WHITE_HEX, 12);

        if (slashRes.equilibriumBreak) {
          this.hitstopTimer = COMBAT_CONSTANTS.hitstopBreakMs / 1000;
          this.invertFlashTimer = 0.032;
          this.cameras.main.shake(95, 0.005);
        } else {
          this.hitstopTimer = combo.hitstopMs / 1000;
          this.cameras.main.shake(55, 0.003);
        }

        // Guard-break / defeat auto-absorption if core is empty
        if (slashRes.absorbedFromBreak && !this.combat.absorbedProperty) {
          const abs = resolveParryAbsorption(this.combat, slashRes.absorbedFromBreak, false);
          this.combat = abs.state;
          this.audio.parryAbsorb();
          this.persistSave();
        }

        // 3B Equality Construction Link Echo Damage!
        for (const c of this.constructions) {
          if (c.kind !== 'equality-link' || c.linkedIds.length < 2) continue;
          const hitLinked = slashRes.hitIds.find((id) => c.linkedIds.includes(id));
          if (!hitLinked) continue;
          const otherId = c.linkedIds.find((id) => id !== hitLinked);
          if (!otherId) continue;
          this.rigs = this.rigs.map((r) => {
            if (r.id !== otherId || !r.alive) return r;
            const echo = damageGlyphRig({ ...r, invulnTimer: 0 }, 1, c.x, 0.25);
            this.minimalRenderer.pushImpact(r.x, r.y, 70);
            return echo.rig;
          });
        }
      }

      // Allow downward pogo or martial strikes on '=' mechanisms (5A discovery!)
      this.mechanisms = this.mechanisms.map((m) => {
        const [rA, rB] = mechanismToRects(m);
        const cx = this.player.x + (aimDir === 'right' ? 24 : aimDir === 'left' ? -24 : 0);
        const cy = this.player.y + (aimDir === 'down' ? 24 : aimDir === 'up' ? -24 : 0);
        const nearA = rectsOverlap(cx - 18, cy - 16, 36, 32, rA.x, rA.y, rA.width, rA.height);
        const nearB = rectsOverlap(cx - 18, cy - 16, 36, 32, rB.x, rB.y, rB.width, rB.height);
        if (nearA || nearB) {
          this.audio.mechanismPulse();
          this.minimalRenderer.pushImpact(cx, cy, 78);
          this.combat = recordNotebookEntry(this.combat, 'alg_balance_pair');
          if (aimDir === 'down' && !this.player.grounded) pogoHit = true;
          return interactWithMechanism(m, 'strike');
        }
        return m;
      });

      // Allow downward pogo off active 3B '=' Constructions
      if (aimDir === 'down' && !this.player.grounded) {
        for (const c of this.constructions) {
          if (
            rectsOverlap(
              this.player.x - 16,
              this.player.y + 4,
              32,
              28,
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
        this.player = { ...this.player, vy: -272, grounded: false };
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

      // Parry hostile projectiles
      this.projectiles = this.projectiles.map((p) => {
        if (p.friendly) return p;
        const dist = Math.hypot(p.x - this.player.x, p.y - this.player.y);
        if (dist <= 34) {
          absorbedProp = p.property;
          return { ...p, friendly: true, vx: -p.vx * 1.45, vy: -p.vy * 1.15, life: 2.8 };
        }
        return p;
      });

      // Parry telegraphing or attacking enemies nearby
      if (!absorbedProp) {
        this.rigs = this.rigs.map((r) => {
          if (!r.alive || absorbedProp) return r;
          const dist = Math.hypot(r.x - this.player.x, r.y - this.player.y);
          if (dist <= 56 && (r.aiState === 'attack' || r.aiState === 'telegraph')) {
            absorbedProp = r.absorbableProperty;
            return { ...r, aiState: 'staggered', aiTimer: 1.15, telegraph: null, flashTimer: 0.04 };
          }
          return r;
        });
      }

      if (absorbedProp) {
        const abs = resolveParryAbsorption(this.combat, absorbedProp);
        this.combat = abs.state;
        this.hitstopTimer = abs.hitstopMs / 1000;
        this.audio.parryAbsorb();
        this.minimalRenderer.pushImpact(this.player.x, this.player.y, 130);
        this.heroRenderer.emitVectorSparks(this.player.x, this.player.y, 0xe6c67a, 18);
        this.heroRenderer.triggerActionEpure(
          this.player.x,
          this.player.y,
          aimDir,
          'parry',
          this.combat.activeDomain
        );
        this.persistSave();
      }
    }

    // 6. Verb 3 — 3C Dedicated Impulsion (enemies, projectiles, AND mechanisms 5C!)
    if (input.impulseJustPressed && this.combat.absorbedProperty && this.combat.impulseCooldownTimer <= 0) {
      const prop = this.combat.absorbedProperty;
      let hitTarget: 'projectile' | 'enemy' | 'mechanism' | null = null;

      // Priority A: Invert nearby hostile projectile
      for (let i = 0; i < this.projectiles.length; i++) {
        const p = this.projectiles[i];
        if (!p.friendly && Math.hypot(p.x - this.player.x, p.y - this.player.y) <= 98) {
          this.projectiles[i] = { ...p, friendly: true, vx: -p.vx * 1.4, vy: -p.vy * 1.1, life: 2.8 };
          hitTarget = 'projectile';
          break;
        }
      }

      // Priority B: Impulse on nearest GlyphRig (mob or boss!)
      if (!hitTarget) {
        let bestIdx = -1;
        let bestDist = 130;
        this.rigs.forEach((r, idx) => {
          if (!r.alive) return;
          const d = Math.hypot(r.x - this.player.x, r.y - this.player.y);
          if (d < bestDist) {
            bestDist = d;
            bestIdx = idx;
          }
        });
        if (bestIdx >= 0) {
          const impRes = applyImpulse(this.combat, 'enemy');
          this.combat = impRes.state;
          const targetRig = this.rigs[bestIdx];
          const dmg = damageGlyphRig(
            { ...targetRig, invulnTimer: 0 },
            impRes.damage,
            this.player.x,
            impRes.staggerSeconds,
            prop === 'invert',
            prop === 'balance'
          );
          this.rigs[bestIdx] = dmg.rig;
          hitTarget = 'enemy';
          this.hitstopTimer = impRes.hitstopMs / 1000;
          this.minimalRenderer.pushImpact(targetRig.x, targetRig.y, 125);
          this.heroRenderer.emitVectorSparks(targetRig.x, targetRig.y, 0xe6c67a, 16);
        }
      }

      // Priority C: 5C Systemic Impulse on Equality Mechanism (=)
      if (!hitTarget) {
        for (let i = 0; i < this.mechanisms.length; i++) {
          const [rA, rB] = mechanismToRects(this.mechanisms[i]);
          const midX = (rA.x + rA.width / 2 + rB.x + rB.width / 2) / 2;
          const midY = (rA.y + rB.y) / 2;
          if (Math.hypot(midX - this.player.x, midY - this.player.y) <= 155) {
            const impRes = applyImpulse(this.combat, 'mechanism');
            this.combat = impRes.state;
            this.mechanisms[i] = interactWithMechanism(
              this.mechanisms[i],
              prop === 'invert' ? 'invert' : 'balance'
            );
            hitTarget = 'mechanism';
            this.hitstopTimer = impRes.hitstopMs / 1000;
            this.minimalRenderer.pushImpact(midX, midY, 120);
            this.heroRenderer.emitVectorSparks(midX, midY, 0xe6c67a, 14);
            this.persistSave();
            break;
          }
        }
      }

      if (hitTarget === 'projectile') {
        const impRes = applyImpulse(this.combat, 'projectile');
        this.combat = impRes.state;
        this.hitstopTimer = impRes.hitstopMs / 1000;
      }

      if (hitTarget) {
        this.audio.impulse();
        this.heroRenderer.triggerActionEpure(
          this.player.x,
          this.player.y,
          aimDir,
          'impulse',
          this.combat.activeDomain
        );
      }
    }

    // 7. Verb 4 — 3B Dedicated Construction (0 ms latency, full Resonance!)
    if (input.constructJustPressed && canConstruct(this.combat)) {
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
        this.constructions.push(built.construction);
        this.hitstopTimer = built.hitstopMs / 1000;
        this.audio.construct();
        this.minimalRenderer.pushImpact(built.construction.x, built.construction.y, 130);
        this.heroRenderer.emitVectorSparks(built.construction.x, built.construction.y, 0xe6c67a, 18);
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

    // 8. Step GlyphRigs (Mobs + Boss L'Équation Souveraine) & Projectiles
    const newProjectiles: RigProjectile[] = [];
    this.rigs = this.rigs.map((r) => {
      const step = stepGlyphRig(r, this.player, dt, this.elapsed);
      if (step.spawnedProjectiles.length > 0) newProjectiles.push(...step.spawnedProjectiles);
      if (step.rig.justEmittedAudioPulse) {
        this.audio.enemyPulse(isRigBoss(step.rig.archetype));
      }
      if (step.rig.justBrokePhase) {
        this.hitstopTimer = COMBAT_CONSTANTS.hitstopBreakMs / 1000;
        this.invertFlashTimer = 0.04;
        this.cameras.main.shake(120, 0.006);
        this.minimalRenderer.pushImpact(step.rig.x, step.rig.y, 160);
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

    // Active 3B '=' Construction reflects hostile projectiles!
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
          this.minimalRenderer.pushImpact(p.x, p.y, 85);
          return { ...p, friendly: true, vx: -p.vx * 1.4, vy: -p.vy * 1.1, life: 2.6 };
        }
      }
      return p;
    });

    // Friendly projectiles strike enemies / boss!
    for (let pi = this.projectiles.length - 1; pi >= 0; pi--) {
      const p = this.projectiles[pi];
      if (!p.friendly) continue;
      let consumed = false;
      this.rigs = this.rigs.map((r) => {
        if (consumed || !r.alive) return r;
        for (const part of r.parts) {
          const d = Math.hypot(r.x + part.x - p.x, r.y + part.y - p.y);
          if (d <= part.radius + p.radius + 4) {
            consumed = true;
            const dmg = damageGlyphRig({ ...r, invulnTimer: 0 }, 3, p.x, 0.75, p.property === 'invert');
            this.audio.impact(2);
            this.hitstopTimer = COMBAT_CONSTANTS.hitstopParryOrImpulseMs / 1000;
            this.minimalRenderer.pushImpact(p.x, p.y, 120);
            this.heroRenderer.emitVectorSparks(p.x, p.y, 0xe6c67a, 16);
            return dmg.rig;
          }
        }
        return r;
      });
      if (consumed) this.projectiles.splice(pi, 1);
    }

    // Check Boss Defeat -> 7C 0.45s Silence + Resolved Chord + Axiom Wave (6B)!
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
        this.invertFlashTimer = 0.05;
        this.cameras.main.shake(150, 0.008);
        this.minimalRenderer.triggerAxiomWave(r.x, r.y, 'algebra');
        this.heroRenderer.emitVectorSparks(r.x, r.y, 0xe6c67a, 28);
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
          this.cameras.main.shake(100, 0.006);
          this.heroRenderer.emitVectorSparks(this.player.x, this.player.y, CHALK_WHITE_HEX, 12);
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
          this.cameras.main.shake(90, 0.005);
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
        this.belvedereTimer = 4.2;
        this.minimalRenderer.triggerAxiomWave(this.player.x, this.player.y, 'algebra');
        this.audio.playAxiomClimax('algebra');
      }
    }

    // 10. Seamless Portal-Free Edge Transitions (6A)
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

    // 11. Step visual systems & render 100% vector layers!
    const hasAliveEnemies = this.rigs.some((r) => r.alive);
    const inCombatFocus = Boolean(this.screen.isCombatZone && hasAliveEnemies);
    this.minimalRenderer.stepEffects(inCombatFocus, dt);
    this.heroRenderer.step(this.player, dt, this.elapsed);

    this.cameraTarget.x = this.player.x + this.player.facing * 20;
    this.cameraTarget.y = this.player.y - 6;

    const awakenedSet = new Set(this.saveData.awakenedDomains);
    const linkedAnchors = new Map<string, Vec2>();
    for (const r of this.rigs) {
      if (r.alive) linkedAnchors.set(r.id, { x: r.x, y: r.y });
    }
    this.minimalRenderer.render(
      this.screen,
      { x: this.player.x, y: this.player.y },
      this.cameras.main.scrollX,
      awakenedSet,
      this.mechanisms,
      this.constructions,
      this.elapsed,
      this.saveData.reachedBelvedere,
      linkedAnchors
    );
    this.rigRenderer.render(this.rigs, this.projectiles, this.elapsed);
    this.heroRenderer.render(this.player, this.combat, this.elapsed);

    this.renderMinimalHud();
    this.renderDebug();
  }

  private renderMinimalHud(): void {
    const g = this.hudGfx;
    g.clear();

    const coreAccent = this.combat.activeDomain
      ? getDomainMeta(this.combat.activeDomain).accentHex
      : CHALK_WHITE_HEX;

    // 1. Top-Left Hollow Diamond Core Emblem + Resonance Ring
    const cx = 36;
    const cy = 34;
    const resRatio = this.combat.resonance / COMBAT_CONSTANTS.maxResonance;
    const resFull = canConstruct(this.combat);

    // Resonance progress arc around core
    g.lineStyle(1.5, 0x334155, 0.7);
    g.strokeCircle(cx, cy, 20);
    if (resRatio > 0) {
      g.lineStyle(resFull ? 2.6 : 2, resFull ? 0xe6c67a : CHALK_WHITE_HEX, resFull ? 1 : 0.9);
      g.beginPath();
      g.arc(cx, cy, 20, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * resRatio, false);
      g.strokePath();
    }

    // Hollow diamond core
    g.fillStyle(INK_BG_HEX, 0.95);
    g.beginPath();
    g.moveTo(cx, cy - 12);
    g.lineTo(cx + 10, cy);
    g.lineTo(cx, cy + 12);
    g.lineTo(cx - 10, cy);
    g.closePath();
    g.fillPath();
    g.lineStyle(2, coreAccent, 1);
    g.strokePath();

    // Draw absorbed operator inside HUD core diamond
    if (this.combat.absorbedProperty) {
      const sym = PROPERTY_METADATA[this.combat.absorbedProperty].symbol;
      g.lineStyle(2, CHALK_WHITE_HEX, 1);
      if (sym === '−') {
        g.lineBetween(cx - 4.5, cy, cx + 4.5, cy);
      } else if (sym === '=') {
        g.lineBetween(cx - 4.5, cy - 2, cx + 4.5, cy - 2);
        g.lineBetween(cx - 4.5, cy + 2, cx + 4.5, cy + 2);
      }
    }

    // 2. 5 Crisp Chalk Vitality Notches
    for (let i = 0; i < this.player.maxHp; i++) {
      const hx = 74 + i * 22;
      const hy = 34;
      g.beginPath();
      g.moveTo(hx, hy - 8);
      g.lineTo(hx + 6, hy);
      g.lineTo(hx, hy + 8);
      g.lineTo(hx - 6, hy);
      g.closePath();
      if (i < this.player.hp) {
        g.fillStyle(CHALK_WHITE_HEX, 0.95);
        g.fillPath();
      } else {
        g.lineStyle(1.3, 0x475569, 0.85);
        g.strokePath();
      }
    }

    // 3. Minimal Boss Bar (ONLY when L'Équation Souveraine is active)
    const boss = this.rigs.find((r) => isRigBoss(r.archetype) && r.alive);
    if (boss) {
      const barW = 420;
      const barX = 480 - barW / 2;
      const barY = 502;
      g.lineStyle(1, 0x475569, 0.8);
      g.lineBetween(barX, barY, barX + barW, barY);
      g.lineStyle(3.2, boss.phase === 2 ? 0xe6c67a : CHALK_WHITE_HEX, 0.95);
      g.lineBetween(barX, barY, barX + barW * (boss.hp / boss.maxHp), barY);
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

    // Player hitbox & velocity vector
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

    // GlyphRig part hitboxes
    for (const r of this.rigs) {
      if (!r.alive) continue;
      for (const p of r.parts) {
        this.debugGfx.strokeCircle(r.x + p.x, r.y + p.y, p.radius);
      }
    }
  }
}
