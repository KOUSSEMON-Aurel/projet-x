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

/**
 * V2 Phase 0 PlayScene — "Démo Éveil — Algèbre"
 * - 5 continuous portal-free screens (640x360 viewport @ zoom 1.5 across 800..880x360 rooms)
 * - 100% high-craft vector rendering (MinimalRenderer 1C + HeroEpureRenderer 2B/2C + GlyphRigRenderer 4C/5B)
 * - 4 dedicated combat verbs (Combo + Parry/Absorb 3A + travelling ImpulseWave 3C + Construction 3B at 0ms latency)
 * - Directional camera kick, absorption tethers, quantized Web Audio (7C), zero tutorial text!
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
  private emptyCorePulseTimer = 0;
  private wasResonanceFull = false;
  private showCarnet = false;
  private showDebug = false;
  private cameraTarget = { x: 0, y: 0 };
  private camKick = { x: 0, y: 0 };

  constructor() {
    super('PlayScene');
  }

  create(): void {
    this.cameras.main.setBackgroundColor(INK_BG_HEX);
    // 960/1.5 = 640, 540/1.5 = 360 -> exact 1:1 vertical fit for 360px continuous rooms!
    this.cameras.main.setZoom(1.5);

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

    this.hudGfx = this.add.graphics().setScrollFactor(0).setDepth(80);

    this.cornerHint = this.add
      .text(942, 16, '[Tab] Carnet', {
        fontFamily: 'Georgia, serif',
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
        fontFamily: 'Georgia, serif',
        fontSize: '13.5px',
        color: CHALK_WHITE_CSS
      })
      .setOrigin(0.5, 1)
      .setResolution(2)
      .setScrollFactor(0)
      .setDepth(82)
      .setVisible(false);

    this.belvedereCrest = this.add
      .text(480, 134, '◇   ÉVEIL  ALGÈBRE  ACCOMPLI   ◇', {
        fontFamily: 'Georgia, serif',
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

  private createCarnetOverlay(): void {
    const shade = this.add.rectangle(480, 270, 960, 540, INK_BG_HEX, 0.88);
    const frame = this.add
      .rectangle(480, 270, 790, 434, INK_BG_HEX, 0.98)
      .setStrokeStyle(1.6, CHALK_WHITE_HEX, 0.85);

    this.carnetTitle = this.add
      .text(480, 80, 'CARNET  DE  TERRAIN   ·   CONTINUUM', {
        fontFamily: 'Georgia, serif',
        fontSize: '18px',
        color: '#E6C67A'
      })
      .setOrigin(0.5)
      .setResolution(2);

    this.carnetGfx = this.add.graphics();

    this.carnetBody = this.add
      .text(134, 214, '', {
        fontFamily: 'Georgia, serif',
        fontSize: '13px',
        color: CHALK_WHITE_CSS,
        lineSpacing: 8,
        wordWrap: { width: 706 }
      })
      .setOrigin(0, 0)
      .setResolution(2);

    const footer = this.add
      .text(480, 466, '[Tab / M] Fermer   ·   [Échap] Menu', {
        fontFamily: 'Georgia, serif',
        fontSize: '12px',
        color: '#94A3B8'
      })
      .setOrigin(0.5)
      .setResolution(2);

    this.carnetPanel = this.add
      .container(0, 0, [shade, frame, this.carnetTitle, this.carnetGfx, this.carnetBody, footer])
      .setScrollFactor(0)
      .setDepth(92)
      .setVisible(false);
  }

  private refreshCarnetOverlay(): void {
    const g = this.carnetGfx;
    g.clear();

    const cellW = 106;
    const cellH = 38;
    const gap = 22;
    const totalW = 5 * cellW + 4 * gap;
    const startX = 480 - totalW / 2;
    const rowY = 126;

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
      g.lineStyle(isCurrent ? 2.2 : 1.2, visited ? accent : 0x334155, visited ? 0.95 : 0.45);
      g.strokeRect(x, y, cellW, cellH);

      if (isCurrent) {
        const cx = x + cellW / 2;
        const cy = y + cellH / 2;
        g.lineStyle(2, CHALK_WHITE_HEX, 1);
        g.beginPath();
        g.moveTo(cx, cy - 7);
        g.lineTo(cx + 6, cy);
        g.lineTo(cx, cy + 7);
        g.lineTo(cx - 6, cy);
        g.closePath();
        g.strokePath();
      }
    }

    g.lineStyle(1, CHALK_WHITE_HEX, 0.25);
    g.lineBetween(122, 192, 838, 192);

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
      const pulse = Math.sin(this.elapsed * 3.2 + idx) * 2.2;
      g.lineStyle(1.5, getDomainMeta(e.domain).accentHex, 0.92);
      g.strokeCircle(110, iy, 8.5);
      if (e.diagramKind === 'balance-pair') {
        g.lineBetween(105, iy - 2 + pulse * 0.3, 115, iy - 2 - pulse * 0.3);
        g.lineBetween(105, iy + 2 - pulse * 0.3, 115, iy + 2 + pulse * 0.3);
      } else if (e.diagramKind === 'invert-sign') {
        g.lineBetween(105, iy, 115, iy);
      } else if (e.diagramKind === 'superposition') {
        g.beginPath();
        g.moveTo(110, iy - 4.5);
        g.lineTo(114.5, iy);
        g.lineTo(110, iy + 4.5);
        g.lineTo(105.5, iy);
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
    this.emitterTimers = (this.screen.emitters ?? []).map((e) => e.interval * 0.45);
    this.projectiles = [];
    this.constructions = [];
    this.impulseWaves = [];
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
      this.heroRenderer.triggerSquash(1.32, 0.76);
      this.heroRenderer.triggerActionEpure(
        this.player.x,
        this.player.y,
        this.player.facing === 1 ? 'right' : 'left',
        'dash',
        this.combat.activeDomain
      );
      this.heroRenderer.emitVectorSparks(this.player.x, this.player.y, CHALK_WHITE_HEX, 9);
    }
    if (wasGrounded && !this.player.grounded && this.player.vy < 0) {
      this.audio.jump();
      this.heroRenderer.triggerSquash(0.8, 1.26);
    } else if (!wasGrounded && this.player.grounded) {
      this.audio.land();
      this.heroRenderer.triggerSquash(1.24, 0.78);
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

    // 2. Step Equality Pair Mechanisms (=) — 5A immediate silent feedback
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
        const dirSign = aimDir === 'right' ? 1 : aimDir === 'left' ? -1 : 0;
        const hx = this.player.x + dirSign * 26;
        const hy = aimDir === 'up' ? this.player.y - 24 : aimDir === 'down' ? this.player.y + 22 : this.player.y - 4;
        this.minimalRenderer.pushImpact(hx, hy, 118);
        this.heroRenderer.emitVectorSparks(hx, hy, CHALK_WHITE_HEX, 14);

        if (slashRes.equilibriumBreak) {
          this.hitstopTimer = COMBAT_CONSTANTS.hitstopBreakMs / 1000;
          this.invertFlashTimer = 0.032;
          this.kickCamera(dirSign * 9, -4);
        } else {
          this.hitstopTimer = combo.hitstopMs / 1000;
          this.kickCamera(dirSign * 5.5, aimDir === 'down' ? -5 : 0);
        }

        if (slashRes.absorbedFromBreak && !this.combat.absorbedProperty) {
          const abs = resolveParryAbsorption(this.combat, slashRes.absorbedFromBreak, false);
          this.combat = abs.state;
          this.heroRenderer.triggerAbsorptionTether(hx, hy, slashRes.absorbedFromBreak);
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
          this.minimalRenderer.pushImpact(cx, cy, 86);
          this.combat = recordNotebookEntry(this.combat, 'alg_balance_pair');
          if (aimDir === 'down' && !this.player.grounded) pogoHit = true;
          return interactWithMechanism(m, 'strike');
        }
        return m;
      });

      // Downward pogo off active 3B '=' Constructions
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
        const dist = Math.hypot(p.x - this.player.x, p.y - (this.player.y - 6));
        if (dist <= 38) {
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
          if (dist <= 62 && (r.aiState === 'attack' || r.aiState === 'telegraph')) {
            absorbedProp = r.absorbableProperty;
            tetherSrc = { x: r.x, y: r.y };
            return { ...r, aiState: 'staggered', aiTimer: 1.2, telegraph: null, flashTimer: 0.04 };
          }
          return r;
        });
      }

      if (absorbedProp) {
        const abs = resolveParryAbsorption(this.combat, absorbedProp);
        this.combat = abs.state;
        this.hitstopTimer = abs.hitstopMs / 1000;
        this.kickCamera(-this.player.facing * 6, -3);
        this.audio.parryAbsorb();
        this.minimalRenderer.pushImpact(this.player.x, this.player.y, 140);
        this.heroRenderer.triggerAbsorptionTether(tetherSrc.x, tetherSrc.y, absorbedProp);
        this.heroRenderer.emitVectorSparks(this.player.x, this.player.y - 8, 0xe6c67a, 20);
        this.persistSave();
      }
    }

    // 6. Verb 3 — 3C Dedicated Physical ImpulseWave (0 ms latency vs Construction!)
    if (input.impulseJustPressed) {
      if (!this.combat.absorbedProperty) {
        this.emptyCorePulseTimer = 0.25;
        this.audio.uiTick();
      } else if (this.combat.impulseCooldownTimer <= 0) {
        const dirX = aimDir === 'right' ? 1 : aimDir === 'left' ? -1 : 0;
        const dirY = aimDir === 'up' ? -1 : aimDir === 'down' ? 1 : 0;
        const fired = spawnImpulseWave(
          this.combat,
          this.player.x,
          this.player.y - 8,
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

    // Step & collide travelling ImpulseWaves against projectiles, GlyphRigs & '=' Mechanisms!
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
          this.minimalRenderer.pushImpact(p.x, p.y, 115);
          this.heroRenderer.emitVectorSparks(p.x, p.y, 0xe6c67a, 14);
          this.audio.impact(1);
          break;
        }
      }
      if (wave.consumed) continue;

      // B) Strike GlyphRigs (mobs & boss!)
      for (let ri = 0; ri < this.rigs.length; ri++) {
        const r = this.rigs[ri];
        if (!r.alive) continue;
        const hitPart = r.parts.some(
          (pt) => Math.hypot(r.x + pt.x - wave.x, r.y + pt.y - wave.y) <= wave.radius + pt.radius + 6
        );
        if (hitPart) {
          wave.consumed = true;
          this.combat = addResonance(this.combat, 24);
          const dmg = damageGlyphRig(
            { ...r, invulnTimer: 0 },
            2,
            wave.x,
            0.85,
            wave.property === 'invert',
            wave.property === 'balance'
          );
          this.rigs[ri] = dmg.rig;
          this.hitstopTimer = COMBAT_CONSTANTS.hitstopParryOrImpulseMs / 1000;
          this.kickCamera(wave.vx >= 0 ? 7 : -7, -2);
          this.minimalRenderer.pushImpact(wave.x, wave.y, 130);
          this.heroRenderer.emitVectorSparks(wave.x, wave.y, 0xe6c67a, 18);
          this.audio.impact(2);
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
          this.minimalRenderer.pushImpact(midX, midY, 130);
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
        this.minimalRenderer.pushImpact(built.construction.x, built.construction.y, 140);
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
      if (step.rig.justEmittedAudioPulse) {
        this.audio.enemyPulse(isRigBoss(step.rig.archetype));
      }
      if (step.rig.justBrokePhase) {
        this.hitstopTimer = COMBAT_CONSTANTS.hitstopBreakMs / 1000;
        this.invertFlashTimer = 0.04;
        this.kickCamera(0, -8);
        this.minimalRenderer.pushImpact(step.rig.x, step.rig.y, 180);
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
          this.minimalRenderer.pushImpact(p.x, p.y, 90);
          return { ...p, friendly: true, vx: -p.vx * 1.45, vy: -p.vy * 1.1, life: 2.8 };
        }
      }
      return p;
    });

    // Friendly projectiles strike enemies / boss
    for (let pi = this.projectiles.length - 1; pi >= 0; pi--) {
      const p = this.projectiles[pi];
      if (!p.friendly) continue;
      let consumed = false;
      this.rigs = this.rigs.map((r) => {
        if (consumed || !r.alive) return r;
        for (const part of r.parts) {
          const d = Math.hypot(r.x + part.x - p.x, r.y + part.y - p.y);
          if (d <= part.radius + p.radius + 5) {
            consumed = true;
            const dmg = damageGlyphRig({ ...r, invulnTimer: 0 }, 3, p.x, 0.8, p.property === 'invert');
            this.audio.impact(2);
            this.hitstopTimer = COMBAT_CONSTANTS.hitstopParryOrImpulseMs / 1000;
            this.kickCamera(p.vx >= 0 ? 6 : -6, -2);
            this.minimalRenderer.pushImpact(p.x, p.y, 130);
            this.heroRenderer.emitVectorSparks(p.x, p.y, 0xe6c67a, 18);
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
        this.invertFlashTimer = 0.05;
        this.kickCamera(0, -10);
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

    this.cameraTarget.x = this.player.x + this.player.facing * 22 + this.camKick.x;
    this.cameraTarget.y = this.player.y - 8 + this.camKick.y;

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
      linkedAnchors,
      this.impulseWaves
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

    // 1. Top-Left Luminous Hollow Diamond Core Emblem + Resonance Ring
    const cx = 38;
    const cy = 36;
    const resRatio = this.combat.resonance / COMBAT_CONSTANTS.maxResonance;
    const resFull = canConstruct(this.combat);
    const emptyKick = this.emptyCorePulseTimer > 0 ? Math.sin(this.elapsed * 40) * 2.5 : 0;

    if (resFull) {
      const pulseR = 23 + Math.sin(this.elapsed * 6) * 2.5;
      g.lineStyle(4.5, 0xe6c67a, 0.2);
      g.strokeCircle(cx, cy, pulseR);
    }

    g.lineStyle(1.4, 0x334155, 0.75);
    g.strokeCircle(cx, cy, 21);
    if (resRatio > 0) {
      g.lineStyle(resFull ? 2.8 : 2.1, resFull ? 0xe6c67a : CHALK_WHITE_HEX, 1);
      g.beginPath();
      g.arc(cx, cy, 21, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * resRatio, false);
      g.strokePath();
    }

    const dx = cx + emptyKick;
    g.lineStyle(5, coreAccent, 0.16);
    g.beginPath();
    g.moveTo(dx, cy - 13);
    g.lineTo(dx + 10.5, cy);
    g.lineTo(dx, cy + 13);
    g.lineTo(dx - 10.5, cy);
    g.closePath();
    g.strokePath();

    g.fillStyle(INK_BG_HEX, 0.98);
    g.fillPath();
    g.lineStyle(2.1, CHALK_WHITE_HEX, 1);
    g.strokePath();

    if (this.combat.absorbedProperty) {
      const sym = PROPERTY_METADATA[this.combat.absorbedProperty].symbol;
      g.lineStyle(2.2, coreAccent, 1);
      if (sym === '−') {
        g.lineBetween(dx - 4.5, cy, dx + 4.5, cy);
      } else if (sym === '=') {
        g.lineBetween(dx - 4.5, cy - 2, dx + 4.5, cy - 2);
        g.lineBetween(dx - 4.5, cy + 2, dx + 4.5, cy + 2);
      }
    }

    // 2. 5 Sculpted Chalk Vitality Diamonds
    for (let i = 0; i < this.player.maxHp; i++) {
      const hx = 78 + i * 23;
      const hy = 36;
      g.beginPath();
      g.moveTo(hx, hy - 8.5);
      g.lineTo(hx + 6.2, hy);
      g.lineTo(hx, hy + 8.5);
      g.lineTo(hx - 6.2, hy);
      g.closePath();
      if (i < this.player.hp) {
        g.lineStyle(4, CHALK_WHITE_HEX, 0.14);
        g.strokePath();
        g.fillStyle(CHALK_WHITE_HEX, 0.96);
        g.fillPath();
      } else {
        g.lineStyle(1.3, 0x475569, 0.85);
        g.strokePath();
      }
    }

    // 3. Minimalist Boss Equation Line + Balance Needle (ONLY during L'Équation Souveraine)
    const boss = this.rigs.find((r) => isRigBoss(r.archetype) && r.alive);
    if (boss) {
      const barW = 440;
      const barX = 480 - barW / 2;
      const barY = 502;
      g.lineStyle(1, 0x475569, 0.8);
      g.lineBetween(barX, barY, barX + barW, barY);

      const hpW = barW * (boss.hp / boss.maxHp);
      g.lineStyle(5, 0xe6c67a, 0.16);
      g.lineBetween(barX, barY, barX + hpW, barY);
      g.lineStyle(3, boss.phase === 2 ? 0xe6c67a : CHALK_WHITE_HEX, 0.98);
      g.lineBetween(barX, barY, barX + hpW, barY);

      // Live Equilibrium Tilt Indicator along center of bar!
      const needleX = 480 + boss.balanceTilt * 75;
      g.lineStyle(1.6, 0xe6c67a, 0.95);
      g.lineBetween(needleX, barY - 6, needleX, barY + 6);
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
