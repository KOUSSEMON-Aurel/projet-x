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
  r: number;
  life: number;
  maxLife: number;
}

interface AbsorptionTether {
  startX: number;
  startY: number;
  property: MathProperty;
  timer: number;
  maxDuration: number;
}

/**
 * 2B + 2C Hero Renderer — "L'Inconnu qui se Résout"
 * High-craft procedural vector silhouette faithful to reference sheet illustrations 2 (2B) & 3 (2C):
 * - Articulated 2-bone IK limbs, sculpted ink torso, rising shoulder wisps & floating ink droplets
 * - Multi-pass luminous Hollow Diamond Core (◇) head + orbiting calligraphic marks ( − [ ] > )
 * - Virgin state: sweeping white calligraphy ink crescents (zero math symbols)
 * - Active domain: explosive Vitruvian compass arcs, arrowhead secants & joint rings (0.30s fade)
 */
export class HeroEpureRenderer {
  private readonly gfx: Phaser.GameObjects.Graphics;
  private readonly epureGfx: Phaser.GameObjects.Graphics;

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
    this.gfx = scene.add.graphics().setDepth(16);
    this.epureGfx = scene.add.graphics().setDepth(21);
    hudCam.ignore([this.gfx, this.epureGfx]);
  }

  reset(x: number, y: number): void {
    this.wisps = Array.from({ length: 10 }, (_, i) => ({ x: x - i * 2.8, y: y - 10 }));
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
      y: y - 6,
      aim,
      kind,
      domain,
      comboStep,
      timer: 0.3,
      maxDuration: 0.3
    });
  }

  triggerAbsorptionTether(startX: number, startY: number, property: MathProperty): void {
    this.tethers.push({
      startX,
      startY,
      property,
      timer: 0.28,
      maxDuration: 0.28
    });
  }

  spawnDashGhost(x: number, y: number, facing: 1 | -1, accentHex: number): void {
    this.ghosts.push({ x, y, facing, alpha: 0.62, accentHex });
  }

  emitVectorSparks(x: number, y: number, colorHex: number, count = 12): void {
    for (let i = 0; i < count; i++) {
      const a = (i / count) * Math.PI * 2 + (Math.random() - 0.5) * 0.45;
      const spd = 65 + Math.random() * 155;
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

    // Anchor Verlet calligraphic ink cloak to upper back
    this.wisps[0].x = player.x - player.facing * 3;
    this.wisps[0].y = player.y - 10;
    const windX = -player.facing * 30 - player.vx * 0.32;
    for (let i = 1; i < this.wisps.length; i++) {
      const prev = this.wisps[i - 1];
      const cur = this.wisps[i];
      cur.x += windX * safeDt;
      cur.y += (-16 + Math.sin(elapsed * 8.5 + i * 0.75) * 22) * safeDt;
      const dx = cur.x - prev.x;
      const dy = cur.y - prev.y;
      const d = Math.hypot(dx, dy) || 0.001;
      cur.x = prev.x + (dx / d) * 3.4;
      cur.y = prev.y + (dy / d) * 3.4;
    }

    // Spawn rising detached ink droplets around shoulders & legs (Illustration 2 signature!)
    this.dropletSpawnTimer -= safeDt;
    if (this.dropletSpawnTimer <= 0) {
      this.dropletSpawnTimer = Math.abs(player.vx) > 30 ? 0.055 : 0.11;
      this.droplets.push({
        x: player.x + (Math.random() - 0.5) * 16,
        y: player.y - 4 + (Math.random() - 0.5) * 18,
        vy: -18 - Math.random() * 24,
        r: 1.2 + Math.random() * 1.5,
        life: 0.55,
        maxLife: 0.55
      });
    }

    for (let i = this.droplets.length - 1; i >= 0; i--) {
      const dr = this.droplets[i];
      dr.y += dr.vy * safeDt;
      dr.life -= safeDt;
      if (dr.life <= 0) this.droplets.splice(i, 1);
    }

    for (let i = this.bursts.length - 1; i >= 0; i--) {
      this.bursts[i].timer -= safeDt;
      if (this.bursts[i].timer <= 0) this.bursts.splice(i, 1);
    }

    for (let i = this.ghosts.length - 1; i >= 0; i--) {
      this.ghosts[i].alpha -= safeDt * 3.1;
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

  private drawTaperedLimb(
    g: Phaser.GameObjects.Graphics,
    x0: number,
    y0: number,
    w0: number,
    x1: number,
    y1: number,
    w1: number,
    rimAlpha = 0.85
  ): void {
    const dx = x1 - x0;
    const dy = y1 - y0;
    const len = Math.hypot(dx, dy) || 1;
    const nx = -dy / len;
    const ny = dx / len;

    g.fillStyle(0x020308, 1);
    g.beginPath();
    g.moveTo(x0 + nx * w0, y0 + ny * w0);
    g.lineTo(x1 + nx * w1, y1 + ny * w1);
    g.lineTo(x1 - nx * w1, y1 - ny * w1);
    g.lineTo(x0 - nx * w0, y0 - ny * w0);
    g.closePath();
    g.fillPath();

    // Crisp calligraphic rim highlight along leading contour
    g.lineStyle(1.15, CHALK_WHITE_HEX, rimAlpha);
    g.lineBetween(x0 + nx * w0, y0 + ny * w0, x1 + nx * w1, y1 + ny * w1);
    g.lineStyle(0.8, CHALK_WHITE_HEX, rimAlpha * 0.45);
    g.lineBetween(x0 - nx * w0, y0 - ny * w0, x1 - nx * w1, y1 - ny * w1);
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

  render(player: PlayerState, combat: CoreCombatState, elapsed: number): void {
    const g = this.gfx;
    const eg = this.epureGfx;
    g.clear();
    eg.clear();

    const activeAccent = combat.activeDomain
      ? getDomainMeta(combat.activeDomain).accentHex
      : CHALK_WHITE_HEX;

    const footBaseY = player.y + player.height / 2; // Exact ground contact point

    // 1. Vector Dash Afterimages
    for (const gh of this.ghosts) {
      const gy = gh.y + player.height / 2;
      g.lineStyle(1.4, gh.accentHex, gh.alpha * 0.85);
      // Diamond head echo
      g.beginPath();
      g.moveTo(gh.x, gy - 37);
      g.lineTo(gh.x + 6, gy - 29);
      g.lineTo(gh.x, gy - 21);
      g.lineTo(gh.x - 6, gy - 29);
      g.closePath();
      g.strokePath();
      // Swept body & leg echo
      g.lineBetween(gh.x, gy - 21, gh.x - gh.facing * 4, gy - 10);
      g.lineBetween(gh.x - gh.facing * 4, gy - 10, gh.x - gh.facing * 10, gy - 1);
      g.lineBetween(gh.x - gh.facing * 4, gy - 10, gh.x + gh.facing * 5, gy - 3);
    }

    // 2. Floating Detached Ink Droplets (Illustration 2 signature!)
    for (const dr of this.droplets) {
      const a = Math.max(0, dr.life / dr.maxLife);
      g.fillStyle(0x020308, a * 0.95);
      g.fillCircle(dr.x, dr.y, dr.r + 0.8);
      g.lineStyle(0.9, CHALK_WHITE_HEX, a * 0.55);
      g.strokeCircle(dr.x, dr.y, dr.r);
    }

    // 3. Articulated 2B Calligraphic Ink Hero Silhouette
    const blinkHide = player.invulnTimer > 0 && Math.floor(elapsed * 20) % 2 === 0;
    const headDiamondPos = { x: player.x, y: footBaseY - 29 };

    if (!blinkHide) {
      const f = player.facing;
      const sx = this.squashX;
      const sy = this.squashY;
      const speedRatio = Math.min(1, Math.abs(player.vx) / 160);
      const lunge = this.lungeTimer > 0 ? f * 3.5 : 0;
      const lean = (player.vx / 190) * 5.5 + lunge;
      const breathe = player.grounded && speedRatio < 0.1 ? Math.sin(elapsed * 4.2) * 1.1 : 0;

      const hipX = player.x - lean * 0.25;
      const hipY = footBaseY - 12 * sy + breathe * 0.5;
      const shoulderX = player.x + lean * 0.65;
      const shoulderY = footBaseY - 22 * sy + breathe;
      const headX = shoulderX + lean * 0.35;
      const headY = footBaseY - 30 * sy + breathe;
      headDiamondPos.x = headX;
      headDiamondPos.y = headY;

      // 3a. Flowing Verlet Ink Tendrils / Rising Shoulder Flames
      for (let i = 0; i < this.wisps.length - 1; i++) {
        const a = this.wisps[i];
        const b = this.wisps[i + 1];
        const ratio = 1 - i / this.wisps.length;
        g.lineStyle(1.4 + ratio * 4.2, 0x020308, 0.95);
        g.lineBetween(a.x, a.y, b.x, b.y);
        g.lineStyle(0.8 + ratio * 0.9, CHALK_WHITE_HEX, 0.48 * ratio);
        g.lineBetween(a.x, a.y, b.x, b.y);
      }

      // Three upward-licking shoulder ink flames (Illustration 2!)
      for (let k = -1; k <= 1; k++) {
        const fx0 = shoulderX + k * 4.5 * sx;
        const fy0 = shoulderY + 1;
        const wave = Math.sin(elapsed * 9 + k * 2.1) * 3.5;
        g.lineStyle(1.6, CHALK_WHITE_HEX, 0.42);
        g.lineBetween(fx0, fy0, fx0 - f * 3 + wave * 0.5, fy0 - 7 - Math.abs(k) * 2);
      }

      // 3b. Articulated 2-Bone Legs (Back leg first, then torso, then front leg)
      let backKnee: Vec2;
      let backFoot: Vec2;
      let frontKnee: Vec2;
      let frontFoot: Vec2;

      if (!player.grounded) {
        if (player.wallSlide) {
          backKnee = { x: hipX - f * 5, y: hipY + 5 };
          backFoot = { x: hipX - f * 3, y: hipY + 12 };
          frontKnee = { x: hipX + f * 6, y: hipY + 2 };
          frontFoot = { x: hipX + f * 7, y: hipY + 9 };
        } else if (player.vy < 0) {
          // Illustration 2 iconic airborne poise: one knee tucked high, other gracefully extended!
          backKnee = { x: hipX - f * 4, y: hipY + 6 };
          backFoot = { x: hipX - f * 7, y: hipY + 13 };
          frontKnee = { x: hipX + f * 7, y: hipY + 2 };
          frontFoot = { x: hipX + f * 3, y: hipY + 9 };
        } else {
          backKnee = { x: hipX - f * 5, y: hipY + 4 };
          backFoot = { x: hipX - f * 8, y: hipY + 11 };
          frontKnee = { x: hipX + f * 6, y: hipY + 5 };
          frontFoot = { x: hipX + f * 8, y: hipY + 12 };
        }
      } else if (speedRatio > 0.12) {
        const cycle = elapsed * 16;
        const s1 = Math.sin(cycle);
        const s2 = Math.sin(cycle + Math.PI);
        backKnee = { x: hipX + s2 * 6 * f + f * 2, y: hipY + 5 - Math.max(0, s2) * 3 };
        backFoot = { x: hipX + s2 * 9 * f, y: footBaseY - Math.max(0, s2) * 3.5 };
        frontKnee = { x: hipX + s1 * 6 * f + f * 2, y: hipY + 5 - Math.max(0, s1) * 3 };
        frontFoot = { x: hipX + s1 * 9 * f, y: footBaseY - Math.max(0, s1) * 3.5 };
      } else {
        // Poised martial idle stance
        backKnee = { x: hipX - f * 3.5, y: hipY + 6 };
        backFoot = { x: hipX - f * 5, y: footBaseY };
        frontKnee = { x: hipX + f * 4, y: hipY + 6 };
        frontFoot = { x: hipX + f * 5.5, y: footBaseY };
      }

      // Back Leg + Back Arm
      this.drawTaperedLimb(g, hipX - f * 1.5, hipY, 2.8, backKnee.x, backKnee.y, 2.0, 0.5);
      this.drawTaperedLimb(g, backKnee.x, backKnee.y, 2.0, backFoot.x, backFoot.y, 0.9, 0.55);

      const armSwing = speedRatio > 0.12 && player.grounded ? Math.sin(elapsed * 16) * 5 : 0;
      const backElbowX = shoulderX - f * 5 - armSwing * 0.5;
      const backElbowY = shoulderY + 5;
      const backHandX = backElbowX - f * 3 - armSwing * 0.6;
      const backHandY = backElbowY + 5;
      this.drawTaperedLimb(g, shoulderX - f * 3, shoulderY + 1, 2.2, backElbowX, backElbowY, 1.5, 0.5);
      this.drawTaperedLimb(g, backElbowX, backElbowY, 1.5, backHandX, backHandY, 0.8, 0.55);

      // Sculpted V-Taper Calligraphic Torso
      g.fillStyle(0x020308, 1);
      g.beginPath();
      g.moveTo(shoulderX - 6.2 * sx, shoulderY);
      g.lineTo(shoulderX + 6.2 * sx, shoulderY);
      g.lineTo(hipX + 3.4 * sx, hipY);
      g.lineTo(hipX - 3.4 * sx, hipY);
      g.closePath();
      g.fillPath();
      g.lineStyle(1.35, CHALK_WHITE_HEX, 0.9);
      g.strokePath();

      // Front Leg
      this.drawTaperedLimb(g, hipX + f * 1.5, hipY, 3.0, frontKnee.x, frontKnee.y, 2.1, 0.92);
      this.drawTaperedLimb(g, frontKnee.x, frontKnee.y, 2.1, frontFoot.x, frontFoot.y, 0.9, 0.95);

      // Front Arm (extends sharply during attack/impulse lunge!)
      const frontReach = this.lungeTimer > 0 ? 8 : 0;
      const frontElbowX = shoulderX + f * (4.5 + frontReach * 0.5) + armSwing * 0.5;
      const frontElbowY = shoulderY + (this.lungeTimer > 0 ? 2 : 5);
      const frontHandX = frontElbowX + f * (4 + frontReach * 0.7) + armSwing * 0.5;
      const frontHandY = frontElbowY + (this.lungeTimer > 0 ? 0 : 4.5);
      this.drawTaperedLimb(g, shoulderX + f * 3, shoulderY + 1, 2.3, frontElbowX, frontElbowY, 1.6, 0.92);
      this.drawTaperedLimb(g, frontElbowX, frontElbowY, 1.6, frontHandX, frontHandY, 0.9, 0.95);

      // 3c. Orbiting Calligraphic Brackets & Marks when Property Stored (Illustration 2!)
      if (combat.absorbedProperty) {
        const bSpread = 13.5 + Math.sin(elapsed * 5) * 1.2;
        const midTorsoY = (shoulderY + hipY) * 0.5;
        // Soft glow pass + sharp core pass for [ ] torso brackets
        for (const [w, al] of [
          [4.2, 0.18],
          [1.6, 0.95]
        ] as const) {
          g.lineStyle(w, w > 2 ? activeAccent : CHALK_WHITE_HEX, al);
          // Left '['
          g.lineBetween(hipX - bSpread, midTorsoY - 6, hipX - bSpread - 3.5, midTorsoY - 6);
          g.lineBetween(hipX - bSpread - 3.5, midTorsoY - 6, hipX - bSpread - 3.5, midTorsoY + 6);
          g.lineBetween(hipX - bSpread - 3.5, midTorsoY + 6, hipX - bSpread, midTorsoY + 6);
          // Right ']'
          g.lineBetween(hipX + bSpread, midTorsoY - 6, hipX + bSpread + 3.5, midTorsoY - 6);
          g.lineBetween(hipX + bSpread + 3.5, midTorsoY - 6, hipX + bSpread + 3.5, midTorsoY + 6);
          g.lineBetween(hipX + bSpread + 3.5, midTorsoY + 6, hipX + bSpread, midTorsoY + 6);
        }

        // Orbiting tiny calligraphic ticks around shoulders (Illustration 2 halo!)
        for (let m = 0; m < 4; m++) {
          const ang = elapsed * 1.9 + (m * Math.PI) / 2;
          const ox = shoulderX + Math.cos(ang) * 20;
          const oy = shoulderY - 2 + Math.sin(ang) * 6.5;
          g.lineStyle(1.2, activeAccent, 0.72);
          g.lineBetween(ox - 2, oy - 2, ox + 1.5, oy);
          g.lineBetween(ox + 1.5, oy, ox - 2, oy + 2);
        }
      }

      // 3d. Iconic Radiant Hollow Diamond Head (◇) — Multi-pass luminous chalk!
      const dw = 6.8 * sx;
      const dh = 9.4 * sy;

      // Outer luminous aura passes
      g.lineStyle(6.5, activeAccent, 0.14);
      g.beginPath();
      g.moveTo(headX, headY - dh);
      g.lineTo(headX + dw, headY);
      g.lineTo(headX, headY + dh);
      g.lineTo(headX - dw, headY);
      g.closePath();
      g.strokePath();

      g.lineStyle(3.4, activeAccent, 0.34);
      g.strokePath();

      // Matte obsidian inner void + razor-sharp chalk diamond border
      g.fillStyle(INK_BG_HEX, 1);
      g.fillPath();
      g.lineStyle(2.2, CHALK_WHITE_HEX, 1);
      g.strokePath();

      // Inner bevel diamond or stored operator glyph
      if (combat.absorbedProperty) {
        const sym = PROPERTY_METADATA[combat.absorbedProperty].symbol;
        g.lineStyle(2, activeAccent, 1);
        if (sym === '−') {
          g.lineBetween(headX - 3.4, headY, headX + 3.4, headY);
        } else if (sym === '=') {
          g.lineBetween(headX - 3.4, headY - 1.8, headX + 3.4, headY - 1.8);
          g.lineBetween(headX - 3.4, headY + 1.8, headX + 3.4, headY + 1.8);
        } else {
          g.fillStyle(activeAccent, 1);
          g.fillCircle(headX, headY, 2.2);
        }
      } else {
        g.lineStyle(1, CHALK_WHITE_HEX, 0.55);
        g.beginPath();
        g.moveTo(headX, headY - dh * 0.54);
        g.lineTo(headX + dw * 0.54, headY);
        g.lineTo(headX, headY + dh * 0.54);
        g.lineTo(headX - dw * 0.54, headY);
        g.closePath();
        g.strokePath();
      }
    }

    // 4. 3A Active Parry Compass Aperture + Absorption Tethers
    if (combat.parryActiveTimer > 0) {
      const t = combat.parryActiveTimer / 0.26;
      const cx = player.x;
      const cy = footBaseY - 18;
      const rad = 24 + (1 - t) * 8;

      eg.lineStyle(5, activeAccent, 0.16 * t);
      eg.strokeCircle(cx, cy, rad);
      eg.lineStyle(1.8, CHALK_WHITE_HEX, 0.95 * t);
      eg.beginPath();
      eg.moveTo(cx, cy - rad);
      eg.lineTo(cx + rad, cy);
      eg.lineTo(cx, cy + rad);
      eg.lineTo(cx - rad, cy);
      g.closePath();
      eg.lineTo(cx, cy - rad);
      eg.strokePath();

      // 4 crisp compass crosshairs
      for (let i = 0; i < 4; i++) {
        const a = (i * Math.PI) / 2 + (1 - t) * 0.6;
        eg.lineStyle(1.3, activeAccent, 0.85 * t);
        eg.lineBetween(
          cx + Math.cos(a) * (rad * 0.65),
          cy + Math.sin(a) * (rad * 0.65),
          cx + Math.cos(a) * (rad * 1.15),
          cy + Math.sin(a) * (rad * 1.15)
        );
      }
    }

    // Absorption Tethers pulling stolen property straight into X's Hollow Diamond Core!
    for (const th of this.tethers) {
      const prog = 1 - th.timer / th.maxDuration;
      const ctrlX = (th.startX + headDiamondPos.x) * 0.5;
      const ctrlY = Math.min(th.startY, headDiamondPos.y) - 34;

      const curX =
        (1 - prog) * (1 - prog) * th.startX +
        2 * (1 - prog) * prog * ctrlX +
        prog * prog * headDiamondPos.x;
      const curY =
        (1 - prog) * (1 - prog) * th.startY +
        2 * (1 - prog) * prog * ctrlY +
        prog * prog * headDiamondPos.y;

      eg.lineStyle(3.5, activeAccent, 0.28);
      eg.lineBetween(curX, curY, headDiamondPos.x, headDiamondPos.y);
      eg.lineStyle(1.6, CHALK_WHITE_HEX, 0.95);
      eg.strokeCircle(curX, curY, 5 * (1 - prog * 0.5));
    }

    // 5. 2C Dynamic Vitruvian Compass & Rule Epures (0.30s fade — Illustration 3!)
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
        const rInner = b.comboStep === 2 ? 22 : 19;
        const span = b.comboStep === 2 ? 1.52 : 1.24;
        const steps = 14;

        // Soft luminous outer halo + razor-sharp white calligraphy ink crescent
        if (b.domain) {
          eg.lineStyle(5, getDomainMeta(b.domain).accentHex, t * 0.22);
          eg.beginPath();
          eg.arc(b.x, b.y, rOuter, baseAngle - span, baseAngle + span, false);
          eg.strokePath();
        }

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

      // Vitruvian Blueprint Overlay (2C — Illustration 3!) ONLY when domain/property active
      if (b.domain === 'algebra') {
        const col = getDomainMeta('algebra').accentHex;
        const dirX = Math.cos(baseAngle);
        const dirY = Math.sin(baseAngle);
        const perpX = -dirY;
        const perpY = dirX;

        // 1) Wide sweeping Vitruvian compass arc behind the body
        const arcR = 32 + (1 - t) * 14;
        eg.lineStyle(1.3, CHALK_WHITE_HEX, t * 0.78);
        eg.beginPath();
        eg.arc(b.x, b.y, arcR, baseAngle - 1.9, baseAngle + 1.9, false);
        eg.strokePath();

        // 2) Extended intersecting secant lines with precision arrowheads!
        const secLen = 54;
        eg.lineStyle(1.35, CHALK_WHITE_HEX, t * 0.92);
        eg.lineBetween(
          b.x - dirX * 26,
          b.y - dirY * 26,
          b.x + dirX * secLen,
          b.y + dirY * secLen
        );
        this.drawArrowhead(eg, b.x + dirX * secLen, b.y + dirY * secLen, baseAngle, 5);

        // Diagonal cross-secant (Vitruvian drafting axis)
        const diagA = baseAngle - 0.55;
        eg.lineStyle(1, col, t * 0.75);
        eg.lineBetween(
          b.x - Math.cos(diagA) * 32,
          b.y - Math.sin(diagA) * 32,
          b.x + Math.cos(diagA) * 44,
          b.y + Math.sin(diagA) * 44
        );
        this.drawArrowhead(
          eg,
          b.x + Math.cos(diagA) * 44,
          b.y + Math.sin(diagA) * 44,
          diagA,
          4
        );

        // 3) Joint construction rings (shoulder / strike focus)
        eg.lineStyle(1, CHALK_WHITE_HEX, t * 0.7);
        eg.strokeCircle(b.x, b.y, 6);
        eg.strokeCircle(b.x + dirX * 26, b.y + dirY * 26, 4.5);

        // 4) Crisp Algebra equilibrium brackets [ ] at action focus
        const ex = b.x + dirX * 36;
        const ey = b.y + dirY * 36;
        eg.lineStyle(1.8, col, t * 0.96);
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
      } else if (b.kind === 'dash' || b.kind === 'parry') {
        // Virgin state: pure raw calligraphic ink speed lines (zero math notation!)
        const dir = b.aim === 'left' ? -1 : 1;
        eg.lineStyle(2, CHALK_WHITE_HEX, t * 0.85);
        eg.lineBetween(b.x, b.y - 10, b.x - dir * 32, b.y - 10);
        eg.lineStyle(1.3, CHALK_WHITE_HEX, t * 0.65);
        eg.lineBetween(b.x - dir * 4, b.y, b.x - dir * 26, b.y);
        eg.lineBetween(b.x, b.y + 9, b.x - dir * 20, b.y + 9);
      }
    }

    // 6. Sharp Geometric Vector Sparks
    for (const s of this.sparks) {
      const a = Math.max(0, s.life / s.maxLife);
      const speed = Math.hypot(s.vx, s.vy) || 1;
      const ux = s.vx / speed;
      const uy = s.vy / speed;
      eg.lineStyle(1.8, s.colorHex, a);
      eg.lineBetween(s.x, s.y, s.x - ux * s.len, s.y - uy * s.len);
    }
  }
}
