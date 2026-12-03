import Phaser from 'phaser';
import {
  PROPERTY_METADATA,
  type CoreCombatState,
  type MathProperty
} from '../../core/combat/PropertySystem';
import {
  CHALK_WHITE_HEX,
  getDomainMeta,
  INK_BG_HEX,
  type CoreDomainId
} from '../../core/domains/DomainTypes';
import type { SlashAimDir } from '../../core/entities/Enemy';
import type { Vec2 } from '../../core/math/symmetry';
import type { PlayerState } from '../../core/physics/PlayerController';

export interface EpureBurst {
  x: number;
  y: number;
  aim: SlashAimDir;
  kind: 'slash' | 'parry' | 'dash' | 'impulse' | 'construct';
  domain: CoreDomainId | null;
  comboStep: 0 | 1 | 2;
  timer: number;
  maxDuration: number;
}

interface VectorGhost {
  x: number;
  y: number;
  facing: 1 | -1;
  alpha: number;
  accentHex: number;
}

interface VectorSpark {
  x: number;
  y: number;
  vx: number;
  vy: number;
  len: number;
  life: number;
  maxLife: number;
  colorHex: number;
}

interface InkDroplet {
  x: number;
  y: number;
  vy: number;
  scale: number;
  life: number;
  maxLife: number;
  sprite: Phaser.GameObjects.Image;
}

interface AbsorptionTether {
  startX: number;
  startY: number;
  property: MathProperty;
  timer: number;
  maxDuration: number;
}

function sampleQuad(p0: Vec2, ctrl: Vec2, p1: Vec2, steps: number): Vec2[] {
  const pts: Vec2[] = [];
  for (let i = 0; i <= steps; i++) {
    const t = i / steps;
    const inv = 1 - t;
    pts.push({
      x: inv * inv * p0.x + 2 * inv * t * ctrl.x + t * t * p1.x,
      y: inv * inv * p0.y + 2 * inv * t * ctrl.y + t * t * p1.y
    });
  }
  return pts;
}

/**
 * P1 + P0 + P3 — HeroEpureRenderer ("L'Inconnu qui se Résout")
 * - True organic quadratic-Bézier calligraphic ink body (~44px tall) with subtle pale backlight
 * - Smooth continuous tapered spline ribbon (zero jagged segments!)
 * - Organic teardrop ink droplets (particle-ink-drop, zero soap bubbles!)
 * - Properly proportioned crisp Hollow Diamond head (<= 25% height, razor 1.8px white edge,
 *   deep black center, separate smooth ADD radial-glow sprite behind — ZERO blown-out white blob!)
 * - P0 fix: eg.closePath() on parry shield
 * - All 4 domain 2C blueprint styles (algebra, geometry, sequences, analysis) ready
 */
export class HeroEpureRenderer {
  private readonly scene: Phaser.Scene;
  private readonly hudCam: Phaser.Cameras.Scene2D.Camera;
  private readonly gfx: Phaser.GameObjects.Graphics;
  private readonly epureGfx: Phaser.GameObjects.Graphics;

  private readonly backGlow: Phaser.GameObjects.Image;
  private readonly headGlow: Phaser.GameObjects.Image;
  private readonly tetherGlow: Phaser.GameObjects.Image;

  private wisps: Vec2[] = [];
  private droplets: InkDroplet[] = [];
  private bursts: EpureBurst[] = [];
  private ghosts: VectorGhost[] = [];
  private sparks: VectorSpark[] = [];
  private tethers: AbsorptionTether[] = [];

  private squashX = 1;
  private squashY = 1;
  private lungeTimer = 0;
  private dropletSpawnTimer = 0;

  constructor(scene: Phaser.Scene, hudCam: Phaser.Cameras.Scene2D.Camera) {
    this.scene = scene;
    this.hudCam = hudCam;

    // Subtle pale rim backlight behind ink torso so dark ink separates gracefully from obsidian void
    this.backGlow = scene.add
      .image(0, 0, 'radial-glow-white')
      .setBlendMode(Phaser.BlendModes.ADD)
      .setDisplaySize(54, 64)
      .setAlpha(0.14)
      .setDepth(14);

    // Smooth radial glow strictly behind the razor-sharp hollow diamond head!
    this.headGlow = scene.add
      .image(0, 0, 'radial-glow-white')
      .setBlendMode(Phaser.BlendModes.ADD)
      .setDisplaySize(32, 36)
      .setAlpha(0.38)
      .setDepth(15);

    this.tetherGlow = scene.add
      .image(0, 0, 'radial-glow-gold')
      .setBlendMode(Phaser.BlendModes.ADD)
      .setDisplaySize(28, 28)
      .setVisible(false)
      .setDepth(22);

    this.gfx = scene.add.graphics().setDepth(16);
    this.epureGfx = scene.add.graphics().setDepth(21);

    hudCam.ignore([this.backGlow, this.headGlow, this.tetherGlow, this.gfx, this.epureGfx]);
  }

  reset(x: number, y: number): void {
    this.wisps = Array.from({ length: 10 }, (_, i) => ({ x: x - i * 3.2, y: y - 16 }));
    for (const d of this.droplets) d.sprite.destroy();
    this.droplets = [];
    this.bursts = [];
    this.ghosts = [];
    this.sparks = [];
    this.tethers = [];
    this.squashX = 1;
    this.squashY = 1;
    this.lungeTimer = 0;
  }

  triggerSquash(sx: number, sy: number): void {
    this.squashX = sx;
    this.squashY = sy;
  }

  triggerActionEpure(
    x: number,
    y: number,
    aim: SlashAimDir,
    kind: EpureBurst['kind'],
    domain: CoreDomainId | null,
    comboStep: 0 | 1 | 2 = 0
  ): void {
    this.lungeTimer = 0.16;
    this.bursts.push({
      x,
      y: y - 10,
      aim,
      kind,
      domain,
      comboStep,
      timer: 0.3,
      maxDuration: 0.3
    });
  }

  /** P3 — Slightly slower luminous tether (+0.2s) on very first absorption so the player clearly sees core storage */
  triggerAbsorptionTether(
    startX: number,
    startY: number,
    property: MathProperty,
    isFirstAbsorption = false
  ): void {
    const dur = isFirstAbsorption ? 0.5 : 0.3;
    this.tethers.push({
      startX,
      startY,
      property,
      timer: dur,
      maxDuration: dur
    });
  }

  spawnDashGhost(x: number, y: number, facing: 1 | -1, accentHex: number): void {
    this.ghosts.push({ x, y, facing, alpha: 0.52, accentHex });
  }

  emitVectorSparks(x: number, y: number, colorHex: number, count = 12): void {
    for (let i = 0; i < count; i++) {
      const a = (i / count) * Math.PI * 2 + (Math.random() - 0.5) * 0.45;
      const spd = 65 + Math.random() * 150;
      this.sparks.push({
        x,
        y,
        vx: Math.cos(a) * spd,
        vy: Math.sin(a) * spd,
        len: 5 + Math.random() * 7,
        life: 0.22 + Math.random() * 0.14,
        maxLife: 0.36,
        colorHex
      });
    }
  }

  step(player: PlayerState, dt: number, elapsed: number): void {
    const safeDt = Math.min(Math.max(dt, 0), 0.05);
    this.squashX += (1 - this.squashX) * Math.min(1, safeDt * 15);
    this.squashY += (1 - this.squashY) * Math.min(1, safeDt * 15);
    this.lungeTimer = Math.max(0, this.lungeTimer - safeDt);

    if (this.wisps.length === 0) {
      this.reset(player.x, player.y);
    }

    const footY = player.y + player.height / 2;
    this.wisps[0].x = player.x - player.facing * 4;
    this.wisps[0].y = footY - 26;
    const windX = -player.facing * 32 - player.vx * 0.34;
    for (let i = 1; i < this.wisps.length; i++) {
      const prev = this.wisps[i - 1];
      const cur = this.wisps[i];
      cur.x += windX * safeDt;
      cur.y += (-12 + Math.sin(elapsed * 7.8 + i * 0.65) * 18) * safeDt;
      const dx = cur.x - prev.x;
      const dy = cur.y - prev.y;
      const d = Math.hypot(dx, dy) || 0.001;
      cur.x = prev.x + (dx / d) * 3.5;
      cur.y = prev.y + (dy / d) * 3.5;
    }

    // Spawn organic ink teardrops (particle-ink-drop) — never hollow soap-bubble circles!
    this.dropletSpawnTimer -= safeDt;
    if (this.dropletSpawnTimer <= 0 && this.droplets.length < 10) {
      this.dropletSpawnTimer = Math.abs(player.vx) > 30 ? 0.075 : 0.15;
      const dx = player.x + (Math.random() - 0.5) * 18;
      const dy = footY - 14 + (Math.random() - 0.5) * 20;
      const scale = 0.14 + Math.random() * 0.12;
      const sp = this.scene.add
        .image(dx, dy, 'particle-ink-drop')
        .setScale(scale)
        .setAlpha(0.75)
        .setDepth(15);
      this.hudCam.ignore(sp);
      this.droplets.push({
        x: dx,
        y: dy,
        vy: -16 - Math.random() * 20,
        scale,
        life: 0.55,
        maxLife: 0.55,
        sprite: sp
      });
    }

    for (let i = this.droplets.length - 1; i >= 0; i--) {
      const dr = this.droplets[i];
      dr.y += dr.vy * safeDt;
      dr.life -= safeDt;
      const t = Math.max(0, dr.life / dr.maxLife);
      dr.sprite.setPosition(dr.x, dr.y).setAlpha(t * 0.78).setScale(dr.scale * (0.5 + t * 0.5));
      if (dr.life <= 0) {
        dr.sprite.destroy();
        this.droplets.splice(i, 1);
      }
    }

    for (let i = this.bursts.length - 1; i >= 0; i--) {
      this.bursts[i].timer -= safeDt;
      if (this.bursts[i].timer <= 0) this.bursts.splice(i, 1);
    }

    for (let i = this.ghosts.length - 1; i >= 0; i--) {
      this.ghosts[i].alpha -= safeDt * 3.0;
      if (this.ghosts[i].alpha <= 0) this.ghosts.splice(i, 1);
    }

    for (let i = this.sparks.length - 1; i >= 0; i--) {
      const s = this.sparks[i];
      s.x += s.vx * safeDt;
      s.y += s.vy * safeDt;
      s.vx *= 0.9;
      s.vy *= 0.9;
      s.life -= safeDt;
      if (s.life <= 0) this.sparks.splice(i, 1);
    }

    for (let i = this.tethers.length - 1; i >= 0; i--) {
      this.tethers[i].timer -= safeDt;
      if (this.tethers[i].timer <= 0) this.tethers.splice(i, 1);
    }
  }

  /** Draws a smooth organic curved ribbon from a polyline, tapering to a needle point */
  private drawSmoothInkRibbon(
    g: Phaser.GameObjects.Graphics,
    pts: Vec2[],
    baseHalfW: number,
    rimAlpha: number
  ): void {
    if (pts.length < 3) return;
    const leftEdge: Vec2[] = [];
    const rightEdge: Vec2[] = [];

    for (let i = 0; i < pts.length; i++) {
      const prev = pts[Math.max(0, i - 1)];
      const next = pts[Math.min(pts.length - 1, i + 1)];
      const dx = next.x - prev.x;
      const dy = next.y - prev.y;
      const len = Math.hypot(dx, dy) || 1;
      const nx = -dy / len;
      const ny = dx / len;
      const ratio = 1 - i / (pts.length - 1);
      const w = baseHalfW * Math.pow(ratio, 0.85);
      leftEdge.push({ x: pts[i].x + nx * w, y: pts[i].y + ny * w });
      rightEdge.push({ x: pts[i].x - nx * w, y: pts[i].y - ny * w });
    }

    g.fillStyle(0x03050b, 0.98);
    g.beginPath();
    g.moveTo(leftEdge[0].x, leftEdge[0].y);
    for (let i = 1; i < leftEdge.length; i++) g.lineTo(leftEdge[i].x, leftEdge[i].y);
    for (let i = rightEdge.length - 1; i >= 0; i--) g.lineTo(rightEdge[i].x, rightEdge[i].y);
    g.closePath();
    g.fillPath();

    // Subtle crisp calligraphy highlight along upper contour
    g.lineStyle(1, CHALK_WHITE_HEX, rimAlpha);
    g.beginPath();
    g.moveTo(leftEdge[0].x, leftEdge[0].y);
    for (let i = 1; i < leftEdge.length; i++) g.lineTo(leftEdge[i].x, leftEdge[i].y);
    g.strokePath();
  }

  /** Draws an organic Bézier-curved calligraphic limb (no stiff robot elbows!) */
  private drawOrganicLimb(
    g: Phaser.GameObjects.Graphics,
    p0: Vec2,
    ctrl: Vec2,
    p1: Vec2,
    wStart: number,
    wEnd: number,
    rimAlpha: number
  ): void {
    const spine = sampleQuad(p0, ctrl, p1, 6);
    const leftEdge: Vec2[] = [];
    const rightEdge: Vec2[] = [];

    for (let i = 0; i < spine.length; i++) {
      const prev = spine[Math.max(0, i - 1)];
      const next = spine[Math.min(spine.length - 1, i + 1)];
      const dx = next.x - prev.x;
      const dy = next.y - prev.y;
      const len = Math.hypot(dx, dy) || 1;
      const nx = -dy / len;
      const ny = dx / len;
      const t = i / (spine.length - 1);
      const w = wStart + (wEnd - wStart) * t;
      leftEdge.push({ x: spine[i].x + nx * w, y: spine[i].y + ny * w });
      rightEdge.push({ x: spine[i].x - nx * w, y: spine[i].y - ny * w });
    }

    g.fillStyle(0x03050b, 1);
    g.beginPath();
    g.moveTo(leftEdge[0].x, leftEdge[0].y);
    for (let i = 1; i < leftEdge.length; i++) g.lineTo(leftEdge[i].x, leftEdge[i].y);
    for (let i = rightEdge.length - 1; i >= 0; i--) g.lineTo(rightEdge[i].x, rightEdge[i].y);
    g.closePath();
    g.fillPath();

    g.lineStyle(1, CHALK_WHITE_HEX, rimAlpha);
    g.beginPath();
    g.moveTo(leftEdge[0].x, leftEdge[0].y);
    for (let i = 1; i < leftEdge.length; i++) g.lineTo(leftEdge[i].x, leftEdge[i].y);
    g.strokePath();
  }

  private drawArrowhead(
    g: Phaser.GameObjects.Graphics,
    tipX: number,
    tipY: number,
    angle: number,
    size: number
  ): void {
    const a1 = angle + Math.PI * 0.82;
    const a2 = angle - Math.PI * 0.82;
    g.lineBetween(tipX, tipY, tipX + Math.cos(a1) * size, tipY + Math.sin(a1) * size);
    g.lineBetween(tipX, tipY, tipX + Math.cos(a2) * size, tipY + Math.sin(a2) * size);
  }

  render(
    player: PlayerState,
    combat: CoreCombatState,
    elapsed: number,
    unusedPropertyPulse = false
  ): void {
    const g = this.gfx;
    const eg = this.epureGfx;
    g.clear();
    eg.clear();

    const activeAccent = combat.activeDomain
      ? getDomainMeta(combat.activeDomain).accentHex
      : CHALK_WHITE_HEX;
    const isGold = combat.activeDomain === 'algebra';
    const footBaseY = player.y + player.height / 2;

    // 1. Vector Dash Afterimages (clean hollow diamond + calligraphic sweep)
    for (const gh of this.ghosts) {
      const gy = gh.y + player.height / 2;
      g.lineStyle(1.3, gh.accentHex, gh.alpha * 0.85);
      g.beginPath();
      g.moveTo(gh.x, gy - 43);
      g.lineTo(gh.x + 4, gy - 37.5);
      g.lineTo(gh.x, gy - 32);
      g.lineTo(gh.x - 4, gy - 37.5);
      g.closePath();
      g.strokePath();
      g.lineBetween(gh.x, gy - 31, gh.x - gh.facing * 5, gy - 14);
      g.lineBetween(gh.x - gh.facing * 5, gy - 14, gh.x - gh.facing * 12, gy - 1);
    }

    // 2. Organic Bézier 2B Hero (~44px tall, crisp proportional ◇ head <= 25% height!)
    const blinkHide = player.invulnTimer > 0 && Math.floor(elapsed * 20) % 2 === 0;
    const headDiamondPos = { x: player.x, y: footBaseY - 37 };

    if (!blinkHide) {
      const f = player.facing;
      const sx = this.squashX;
      const sy = this.squashY;
      const speedRatio = Math.min(1, Math.abs(player.vx) / 160);
      const lunge = this.lungeTimer > 0 ? f * 4 : 0;
      const lean = (player.vx / 185) * 6 + lunge;
      const breathe = player.grounded && speedRatio < 0.1 ? Math.sin(elapsed * 3.8) * 1.1 : 0;

      const hipX = player.x - lean * 0.2;
      const hipY = footBaseY - 15 * sy + breathe * 0.4;
      const shoulderX = player.x + lean * 0.65;
      const shoulderY = footBaseY - 29 * sy + breathe;
      const headX = shoulderX + lean * 0.25;
      const headY = footBaseY - 38.5 * sy + breathe;
      headDiamondPos.x = headX;
      headDiamondPos.y = headY;

      // Subtle pale backlight behind torso + separate soft ADD glow behind head diamond!
      this.backGlow.setVisible(true).setPosition(shoulderX, (shoulderY + hipY) * 0.5);
      const pulseBoost = unusedPropertyPulse ? 0.18 + Math.sin(elapsed * 7) * 0.14 : 0;
      this.headGlow
        .setVisible(true)
        .setTexture(isGold ? 'radial-glow-gold' : 'radial-glow-white')
        .setPosition(headX, headY)
        .setDisplaySize(28 + pulseBoost * 24, 32 + pulseBoost * 24)
        .setAlpha(0.36 + pulseBoost);

      // 2a. Smooth Continuous Tapered Verlet Ink Cloak Ribbon
      this.drawSmoothInkRibbon(g, this.wisps, 4.4, 0.42);

      // 2b. Organic Curved Legs
      let backCtrl: Vec2;
      let backFoot: Vec2;
      let frontCtrl: Vec2;
      let frontFoot: Vec2;

      if (!player.grounded) {
        if (player.wallSlide) {
          backCtrl = { x: hipX - f * 6, y: hipY + 7 };
          backFoot = { x: hipX - f * 3, y: hipY + 15 };
          frontCtrl = { x: hipX + f * 7, y: hipY + 3 };
          frontFoot = { x: hipX + f * 8, y: hipY + 12 };
        } else if (player.vy < 0) {
          // Graceful airborne poise (front knee tucked, back leg sweeping)
          backCtrl = { x: hipX - f * 4, y: hipY + 8 };
          backFoot = { x: hipX - f * 9, y: hipY + 16 };
          frontCtrl = { x: hipX + f * 9, y: hipY + 3 };
          frontFoot = { x: hipX + f * 4, y: hipY + 12 };
        } else {
          backCtrl = { x: hipX - f * 6, y: hipY + 6 };
          backFoot = { x: hipX - f * 9, y: hipY + 14 };
          frontCtrl = { x: hipX + f * 7, y: hipY + 6 };
          frontFoot = { x: hipX + f * 9, y: hipY + 15 };
        }
      } else if (speedRatio > 0.12) {
        const cycle = elapsed * 16;
        const s1 = Math.sin(cycle);
        const s2 = Math.sin(cycle + Math.PI);
        backCtrl = { x: hipX + s2 * 7 * f + f * 3, y: hipY + 7 - Math.max(0, s2) * 3.5 };
        backFoot = { x: hipX + s2 * 10 * f, y: footBaseY - Math.max(0, s2) * 4 };
        frontCtrl = { x: hipX + s1 * 7 * f + f * 3, y: hipY + 7 - Math.max(0, s1) * 3.5 };
        frontFoot = { x: hipX + s1 * 10 * f, y: footBaseY - Math.max(0, s1) * 4 };
      } else {
        backCtrl = { x: hipX - f * 4, y: hipY + 8 };
        backFoot = { x: hipX - f * 6, y: footBaseY };
        frontCtrl = { x: hipX + f * 5, y: hipY + 8 };
        frontFoot = { x: hipX + f * 6.5, y: footBaseY };
      }

      this.drawOrganicLimb(g, { x: hipX - f * 1.5, y: hipY }, backCtrl, backFoot, 3.0, 0.9, 0.45);

      const armSwing = speedRatio > 0.12 && player.grounded ? Math.sin(elapsed * 16) * 5.5 : 0;
      this.drawOrganicLimb(
        g,
        { x: shoulderX - f * 3.5, y: shoulderY + 2 },
        { x: shoulderX - f * 7 - armSwing * 0.4, y: shoulderY + 7 },
        { x: shoulderX - f * 8.5 - armSwing * 0.8, y: shoulderY + 13 },
        2.3,
        0.85,
        0.45
      );

      // 2c. Sculpted Organic Bézier Ink Torso (curved shoulders & graceful waist taper!)
      const shW = 6.8 * sx;
      const waW = 3.2 * sx;
      const rightSide = sampleQuad(
        { x: shoulderX + shW, y: shoulderY + 1 },
        { x: (shoulderX + hipX) * 0.5 + waW * 0.9, y: (shoulderY + hipY) * 0.5 + 1 },
        { x: hipX + waW, y: hipY + 1 },
        6
      );
      const leftSide = sampleQuad(
        { x: hipX - waW, y: hipY + 1 },
        { x: (shoulderX + hipX) * 0.5 - waW * 0.9, y: (shoulderY + hipY) * 0.5 + 1 },
        { x: shoulderX - shW, y: shoulderY + 1 },
        6
      );
      const neckCurve = sampleQuad(
        { x: shoulderX - shW, y: shoulderY + 1 },
        { x: shoulderX, y: shoulderY - 3 },
        { x: shoulderX + shW, y: shoulderY + 1 },
        5
      );

      g.fillStyle(0x03050b, 1);
      g.beginPath();
      g.moveTo(neckCurve[0].x, neckCurve[0].y);
      for (const p of neckCurve) g.lineTo(p.x, p.y);
      for (const p of rightSide) g.lineTo(p.x, p.y);
      for (const p of leftSide) g.lineTo(p.x, p.y);
      g.closePath();
      g.fillPath();

      // Delicate calligraphic highlight along leading shoulder/torso edge
      g.lineStyle(1.1, CHALK_WHITE_HEX, 0.72);
      g.beginPath();
      const highlightSide = f === 1 ? rightSide : leftSide;
      g.moveTo(highlightSide[0].x, highlightSide[0].y);
      for (let i = 1; i < highlightSide.length; i++) g.lineTo(highlightSide[i].x, highlightSide[i].y);
      g.strokePath();

      // Front Leg & Front Arm (organic Bézier curves!)
      this.drawOrganicLimb(g, { x: hipX + f * 1.5, y: hipY }, frontCtrl, frontFoot, 3.2, 0.95, 0.85);

      const frontReach = this.lungeTimer > 0 ? 10 : 0;
      this.drawOrganicLimb(
        g,
        { x: shoulderX + f * 3.5, y: shoulderY + 2 },
        { x: shoulderX + f * (6 + frontReach * 0.5) + armSwing * 0.4, y: shoulderY + (this.lungeTimer > 0 ? 3 : 7) },
        { x: shoulderX + f * (10 + frontReach) + armSwing * 0.8, y: shoulderY + (this.lungeTimer > 0 ? 2 : 12.5) },
        2.4,
        0.9,
        0.88
      );

      // 2d. Orbiting Calligraphic Brackets [ ] cleanly clear of arms when property stored
      if (combat.absorbedProperty) {
        const bSpread = 16.5 + Math.sin(elapsed * 4.5) * 1.2;
        const midTorsoY = (shoulderY + hipY) * 0.5;
        g.lineStyle(1.4, activeAccent, 0.88);
        // Left '['
        g.lineBetween(hipX - bSpread + 3, midTorsoY - 6, hipX - bSpread, midTorsoY - 6);
        g.lineBetween(hipX - bSpread, midTorsoY - 6, hipX - bSpread, midTorsoY + 6);
        g.lineBetween(hipX - bSpread, midTorsoY + 6, hipX - bSpread + 3, midTorsoY + 6);
        // Right ']'
        g.lineBetween(hipX + bSpread - 3, midTorsoY - 6, hipX + bSpread, midTorsoY - 6);
        g.lineBetween(hipX + bSpread, midTorsoY - 6, hipX + bSpread, midTorsoY + 6);
        g.lineBetween(hipX + bSpread, midTorsoY + 6, hipX + bSpread - 3, midTorsoY + 6);
      }

      // 2e. Properly Proportioned Razor-Sharp Hollow Diamond Head (◇ <= 25% of hero height!)
      // Crisp 1.7px stroke, deep matte black interior, smooth ADD headGlow sprite behind!
      const dw = 4.2 * sx;
      const dh = 5.8 * sy;
      g.fillStyle(INK_BG_HEX, 1);
      g.beginPath();
      g.moveTo(headX, headY - dh);
      g.lineTo(headX + dw, headY);
      g.lineTo(headX, headY + dh);
      g.lineTo(headX - dw, headY);
      g.closePath();
      g.fillPath();

      g.lineStyle(1.75, isGold ? activeAccent : CHALK_WHITE_HEX, 1);
      g.strokePath();

      // Tiny crisp stored operator inside hollow diamond
      if (combat.absorbedProperty) {
        const sym = PROPERTY_METADATA[combat.absorbedProperty].symbol;
        g.lineStyle(1.5, CHALK_WHITE_HEX, 1);
        if (sym === '−') {
          g.lineBetween(headX - 2.2, headY, headX + 2.2, headY);
        } else if (sym === '=') {
          g.lineBetween(headX - 2.2, headY - 1.3, headX + 2.2, headY - 1.3);
          g.lineBetween(headX - 2.2, headY + 1.3, headX + 2.2, headY + 1.3);
        }
      }
    } else {
      this.backGlow.setVisible(false);
      this.headGlow.setVisible(false);
    }

    // 3. 3A Active Parry Aperture (P0 BUG FIXED: eg.closePath() instead of g.closePath()!)
    if (combat.parryActiveTimer > 0) {
      const t = combat.parryActiveTimer / 0.26;
      const cx = player.x;
      const cy = footBaseY - 22;
      const rad = 24 + (1 - t) * 7;

      eg.lineStyle(1.8, CHALK_WHITE_HEX, 0.95 * t);
      eg.beginPath();
      eg.moveTo(cx, cy - rad);
      eg.lineTo(cx + rad, cy);
      eg.lineTo(cx, cy + rad);
      eg.lineTo(cx - rad, cy);
      eg.closePath();
      eg.strokePath();

      for (let i = 0; i < 4; i++) {
        const a = (i * Math.PI) / 2 + (1 - t) * 0.6;
        eg.lineStyle(1.2, activeAccent, 0.85 * t);
        eg.lineBetween(
          cx + Math.cos(a) * (rad * 0.68),
          cy + Math.sin(a) * (rad * 0.68),
          cx + Math.cos(a) * (rad * 1.12),
          cy + Math.sin(a) * (rad * 1.12)
        );
      }
    }

    // 4. Luminous Absorption Tether racing into X's Hollow Diamond Core!
    if (this.tethers.length > 0) {
      const th = this.tethers[this.tethers.length - 1];
      const prog = 1 - th.timer / th.maxDuration;
      const ctrl = {
        x: (th.startX + headDiamondPos.x) * 0.5,
        y: Math.min(th.startY, headDiamondPos.y) - 38
      };
      const pts = sampleQuad({ x: th.startX, y: th.startY }, ctrl, headDiamondPos, 10);
      const headIdx = Math.min(pts.length - 1, Math.floor(prog * (pts.length - 1)));
      const orb = pts[headIdx];

      eg.lineStyle(1.5, 0xe6c67a, (1 - prog * 0.5) * 0.85);
      eg.beginPath();
      eg.moveTo(orb.x, orb.y);
      for (let i = headIdx + 1; i < pts.length; i++) eg.lineTo(pts[i].x, pts[i].y);
      eg.strokePath();

      this.tetherGlow.setVisible(true).setPosition(orb.x, orb.y).setAlpha(0.85 * (1 - prog * 0.4));
    } else {
      this.tetherGlow.setVisible(false);
    }

    // 5. 2C Dynamic Action Epures (0.30s fade — all 4 domain styles ready!)
    for (const b of this.bursts) {
      const t = Math.max(0, b.timer / b.maxDuration);
      const baseAngle =
        b.aim === 'right'
          ? 0
          : b.aim === 'left'
            ? Math.PI
            : b.aim === 'up'
              ? -Math.PI / 2
              : Math.PI / 2;

      if (b.kind === 'slash') {
        const rOuter = b.comboStep === 2 ? 46 : 38;
        const rInner = b.comboStep === 2 ? 23 : 20;
        const span = b.comboStep === 2 ? 1.5 : 1.22;
        const steps = 14;

        eg.fillStyle(CHALK_WHITE_HEX, t * 0.88);
        eg.beginPath();
        for (let i = 0; i <= steps; i++) {
          const a = baseAngle - span + (i / steps) * (span * 2);
          const px = b.x + Math.cos(a) * rOuter;
          const py = b.y + Math.sin(a) * rOuter;
          if (i === 0) eg.moveTo(px, py);
          else eg.lineTo(px, py);
        }
        for (let i = steps; i >= 0; i--) {
          const a = baseAngle - span + (i / steps) * (span * 2);
          const pinch = Math.sin((i / steps) * Math.PI);
          const r = rOuter - (rOuter - rInner) * pinch;
          eg.lineTo(b.x + Math.cos(a) * r, b.y + Math.sin(a) * r);
        }
        eg.closePath();
        eg.fillPath();
      }

      // 2C Blueprint Overlays — ONLY when activeDomain != null (virgin state = zero math symbols!)
      if (b.domain === 'algebra') {
        const col = getDomainMeta('algebra').accentHex;
        const dirX = Math.cos(baseAngle);
        const dirY = Math.sin(baseAngle);
        const perpX = -dirY;
        const perpY = dirX;

        // Clean double compass arc outside the white slash so it reads with razor clarity
        const r1 = 44 + (1 - t) * 10;
        const r2 = 50 + (1 - t) * 12;
        eg.lineStyle(1.3, col, t * 0.85);
        eg.beginPath();
        eg.arc(b.x, b.y, r1, baseAngle - 1.35, baseAngle + 1.35, false);
        eg.strokePath();

        eg.lineStyle(0.9, CHALK_WHITE_HEX, t * 0.55);
        eg.beginPath();
        eg.arc(b.x, b.y, r2, baseAngle - 0.95, baseAngle + 0.95, false);
        eg.strokePath();

        // Crisp secant line with arrowhead & graduation ticks
        eg.lineStyle(1.2, CHALK_WHITE_HEX, t * 0.82);
        eg.lineBetween(b.x - dirX * 18, b.y - dirY * 18, b.x + dirX * 56, b.y + dirY * 56);
        this.drawArrowhead(eg, b.x + dirX * 56, b.y + dirY * 56, baseAngle, 5);

        // Clean Algebra [ ] equilibrium bracket at tip
        const ex = b.x + dirX * 42;
        const ey = b.y + dirY * 42;
        eg.lineStyle(1.7, col, t * 0.95);
        eg.lineBetween(ex - perpX * 16, ey - perpY * 16, ex + perpX * 16, ey + perpY * 16);
        eg.lineBetween(
          ex - perpX * 16,
          ey - perpY * 16,
          ex - perpX * 16 - dirX * 6,
          ey - perpY * 16 - dirY * 6
        );
        eg.lineBetween(
          ex + perpX * 16,
          ey + perpY * 16,
          ex + perpX * 16 - dirX * 6,
          ey + perpY * 16 - dirY * 6
        );
      } else if (b.domain === 'geometry') {
        const col = getDomainMeta('geometry').accentHex;
        eg.lineStyle(1.3, col, t * 0.85);
        eg.strokeCircle(b.x, b.y, 44);
        eg.lineBetween(b.x - 48, b.y, b.x + 48, b.y);
        eg.lineBetween(b.x, b.y - 48, b.x, b.y + 48);
        eg.strokeRect(b.x, b.y - 9, 9, 9);
      } else if (b.domain === 'sequences') {
        const col = getDomainMeta('sequences').accentHex;
        const dir = b.aim === 'left' ? -1 : 1;
        for (const step of [1, 2, 3, 5]) {
          eg.lineStyle(1.2, col, (t * 0.85) / (step * 0.45));
          eg.strokeCircle(b.x - dir * step * 9, b.y, 8 + step * 3);
        }
      } else if (b.domain === 'analysis') {
        const col = getDomainMeta('analysis').accentHex;
        eg.lineStyle(1.4, col, t * 0.88);
        eg.beginPath();
        for (let i = -24; i <= 24; i += 4) {
          const sx = b.x + i * 2;
          const sy = b.y + Math.sin(i * 0.25) * 14;
          if (i === -24) eg.moveTo(sx, sy);
          else eg.lineTo(sx, sy);
        }
        eg.strokePath();
      } else if (b.kind === 'dash' || b.kind === 'parry') {
        const dir = b.aim === 'left' ? -1 : 1;
        eg.lineStyle(1.8, CHALK_WHITE_HEX, t * 0.82);
        eg.lineBetween(b.x, b.y - 10, b.x - dir * 32, b.y - 10);
        eg.lineStyle(1.2, CHALK_WHITE_HEX, t * 0.6);
        eg.lineBetween(b.x - dir * 4, b.y, b.x - dir * 24, b.y);
      }
    }

    // 6. Sharp Geometric Vector Sparks
    for (const s of this.sparks) {
      const a = Math.max(0, s.life / s.maxLife);
      const speed = Math.hypot(s.vx, s.vy) || 1;
      const ux = s.vx / speed;
      const uy = s.vy / speed;
      eg.lineStyle(1.5, s.colorHex, a);
      eg.lineBetween(s.x, s.y, s.x - ux * s.len, s.y - uy * s.len);
    }
  }
}
