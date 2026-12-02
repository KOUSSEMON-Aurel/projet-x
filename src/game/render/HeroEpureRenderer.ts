import Phaser from 'phaser';
import {
  PROPERTY_METADATA,
  type CoreCombatState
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

/**
 * 2B + 2C Hero Renderer — "L'Inconnu qui se Résout"
 * Faithfully matches visual reference illustrations 2 (2B) & 3 (2C):
 * - Supple calligraphic ink body with trailing Verlet ink wisps
 * - Iconic hollow diamond core (◇) at the head
 * - Virgin state: raw crisp white ink slashes (zero math symbols)
 * - Active property/domain: razor-sharp compass-and-rule blueprints ([ ], ticks, arcs) fading over 0.30s
 */
export class HeroEpureRenderer {
  private readonly gfx: Phaser.GameObjects.Graphics;
  private readonly epureGfx: Phaser.GameObjects.Graphics;

  private wisps: Vec2[] = [];
  private bursts: EpureBurst[] = [];
  private ghosts: VectorGhost[] = [];
  private sparks: VectorSpark[] = [];
  private squashX = 1;
  private squashY = 1;

  constructor(scene: Phaser.Scene, hudCam: Phaser.Cameras.Scene2D.Camera) {
    this.gfx = scene.add.graphics().setDepth(16);
    this.epureGfx = scene.add.graphics().setDepth(20);
    hudCam.ignore([this.gfx, this.epureGfx]);
  }

  reset(x: number, y: number): void {
    this.wisps = Array.from({ length: 8 }, (_, i) => ({ x: x - i * 2.5, y }));
    this.bursts = [];
    this.ghosts = [];
    this.sparks = [];
    this.squashX = 1;
    this.squashY = 1;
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
    // 2C spec: blueprints flash on action frame and fade cleanly over 0.30s
    this.bursts.push({
      x,
      y,
      aim,
      kind,
      domain,
      comboStep,
      timer: 0.3,
      maxDuration: 0.3
    });
  }

  spawnDashGhost(x: number, y: number, facing: 1 | -1, accentHex: number): void {
    this.ghosts.push({ x, y, facing, alpha: 0.55, accentHex });
  }

  emitVectorSparks(x: number, y: number, colorHex: number, count = 10): void {
    for (let i = 0; i < count; i++) {
      const a = (i / count) * Math.PI * 2 + (Math.random() - 0.5) * 0.4;
      const spd = 55 + Math.random() * 125;
      this.sparks.push({
        x,
        y,
        vx: Math.cos(a) * spd,
        vy: Math.sin(a) * spd,
        len: 4 + Math.random() * 5,
        life: 0.24 + Math.random() * 0.14,
        maxLife: 0.38,
        colorHex
      });
    }
  }

  step(player: PlayerState, dt: number, elapsed: number): void {
    const safeDt = Math.min(Math.max(dt, 0), 0.05);
    this.squashX += (1 - this.squashX) * Math.min(1, safeDt * 14);
    this.squashY += (1 - this.squashY) * Math.min(1, safeDt * 14);

    // Update Verlet ink tendrils behind the calligraphic torso
    if (this.wisps.length === 0) {
      this.reset(player.x, player.y);
    }
    this.wisps[0].x = player.x - player.facing * 3;
    this.wisps[0].y = player.y - 2;
    const windX = -player.facing * 24 - player.vx * 0.28;
    for (let i = 1; i < this.wisps.length; i++) {
      const prev = this.wisps[i - 1];
      const cur = this.wisps[i];
      cur.x += windX * safeDt;
      cur.y += (12 + Math.sin(elapsed * 8 + i * 0.8) * 14) * safeDt;
      const dx = cur.x - prev.x;
      const dy = cur.y - prev.y;
      const d = Math.hypot(dx, dy) || 0.001;
      cur.x = prev.x + (dx / d) * 3.1;
      cur.y = prev.y + (dy / d) * 3.1;
    }

    for (let i = this.bursts.length - 1; i >= 0; i--) {
      this.bursts[i].timer -= safeDt;
      if (this.bursts[i].timer <= 0) this.bursts.splice(i, 1);
    }

    for (let i = this.ghosts.length - 1; i >= 0; i--) {
      this.ghosts[i].alpha -= safeDt * 2.8;
      if (this.ghosts[i].alpha <= 0) this.ghosts.splice(i, 1);
    }

    for (let i = this.sparks.length - 1; i >= 0; i--) {
      const s = this.sparks[i];
      s.x += s.vx * safeDt;
      s.y += s.vy * safeDt;
      s.vx *= 0.92;
      s.vy *= 0.92;
      s.life -= safeDt;
      if (s.life <= 0) this.sparks.splice(i, 1);
    }
  }

  render(player: PlayerState, combat: CoreCombatState, elapsed: number): void {
    const g = this.gfx;
    const eg = this.epureGfx;
    g.clear();
    eg.clear();

    const activeAccent = combat.activeDomain
      ? getDomainMeta(combat.activeDomain).accentHex
      : CHALK_WHITE_HEX;

    // 1. Vector dash ghosts
    for (const gh of this.ghosts) {
      g.lineStyle(1.3, gh.accentHex, gh.alpha);
      g.beginPath();
      g.moveTo(gh.x, gh.y - 16);
      g.lineTo(gh.x + 5, gh.y - 9);
      g.lineTo(gh.x, gh.y - 2);
      g.lineTo(gh.x - 5, gh.y - 9);
      g.closePath();
      g.strokePath();
      g.lineBetween(gh.x, gh.y - 2, gh.x - gh.facing * 4, gh.y + 10);
    }

    // 2. Hero 2B Silhouette (invulnerability blink)
    const blinkHide = player.invulnTimer > 0 && Math.floor(elapsed * 20) % 2 === 0;
    if (!blinkHide) {
      const lean = Math.max(-0.22, Math.min(0.22, player.vx / 260));
      const hover = player.grounded ? Math.sin(elapsed * 6) * 0.9 : 0;
      const sx = this.squashX;
      const sy = this.squashY;
      const px = player.x;
      const py = player.y + hover;
      const f = player.facing;

      // Flowing calligraphy ink tendrils (Verlet wisps)
      for (let i = 0; i < this.wisps.length - 1; i++) {
        const a = this.wisps[i];
        const b = this.wisps[i + 1];
        const ratio = 1 - i / this.wisps.length;
        g.lineStyle(1 + ratio * 3.2, INK_BG_HEX, 0.9);
        g.lineBetween(a.x, a.y, b.x, b.y);
        g.lineStyle(0.9 + ratio * 0.8, CHALK_WHITE_HEX, 0.55 * ratio);
        g.lineBetween(a.x, a.y, b.x, b.y);
      }

      // Supple fluid ink torso & legs (2B reference silhouette)
      const headX = px + lean * 8;
      const headY = py - 9 * sy;
      const shoulderY = py - 1 * sy;
      const hipX = px - lean * 4;
      const hipY = py + 5 * sy;
      const stride = Math.abs(player.vx) > 20 && player.grounded ? Math.sin(elapsed * 18) * 5 : 0;

      // Dark calligraphic body fill with crisp chalk rim
      g.fillStyle(0x03050a, 1);
      g.beginPath();
      g.moveTo(headX - 5 * sx, shoulderY);
      g.lineTo(headX + 5 * sx, shoulderY);
      g.lineTo(hipX + 4 * sx, hipY);
      g.lineTo(hipX + f * 3 + stride, py + 11);
      g.lineTo(hipX, hipY + 2);
      g.lineTo(hipX - f * 3 - stride, py + 11);
      g.lineTo(hipX - 4 * sx, hipY);
      g.closePath();
      g.fillPath();

      // Crisp chalk rim around the ink silhouette
      g.lineStyle(1.4, CHALK_WHITE_HEX, 0.88);
      g.strokePath();

      // Subtle animated calligraphic arm stroke
      g.lineStyle(1.5, CHALK_WHITE_HEX, 0.72);
      g.lineBetween(headX + f * 4 * sx, shoulderY + 1, headX + f * 9 * sx, shoulderY + 5);

      // Subtle floating brackets [ ] when an Algebra property is stored in core (reference illustration 2!)
      if (combat.absorbedProperty) {
        const bSpread = 12 + Math.sin(elapsed * 5) * 1.2;
        g.lineStyle(1.4, activeAccent, 0.8);
        // Left '['
        g.lineBetween(px - bSpread, py - 5, px - bSpread - 3, py - 5);
        g.lineBetween(px - bSpread - 3, py - 5, px - bSpread - 3, py + 5);
        g.lineBetween(px - bSpread - 3, py + 5, px - bSpread, py + 5);
        // Right ']'
        g.lineBetween(px + bSpread, py - 5, px + bSpread + 3, py - 5);
        g.lineBetween(px + bSpread + 3, py - 5, px + bSpread + 3, py + 5);
        g.lineBetween(px + bSpread + 3, py + 5, px + bSpread, py + 5);
      }

      // Iconic Hollow Diamond Core (◇) as head/face
      const dw = 6.2 * sx;
      const dh = 8.4 * sy;
      g.fillStyle(INK_BG_HEX, 1);
      g.beginPath();
      g.moveTo(headX, headY - dh);
      g.lineTo(headX + dw, headY);
      g.lineTo(headX, headY + dh);
      g.lineTo(headX - dw, headY);
      g.closePath();
      g.fillPath();
      g.lineStyle(2.1, activeAccent, 1);
      g.strokePath();

      // Inner hollow diamond rim or absorbed property symbol
      if (combat.absorbedProperty) {
        const sym = PROPERTY_METADATA[combat.absorbedProperty].symbol;
        g.lineStyle(1.6, CHALK_WHITE_HEX, 0.98);
        if (sym === '−') {
          g.lineBetween(headX - 3, headY, headX + 3, headY);
        } else if (sym === '=') {
          g.lineBetween(headX - 3, headY - 1.6, headX + 3, headY - 1.6);
          g.lineBetween(headX - 3, headY + 1.6, headX + 3, headY + 1.6);
        } else {
          g.fillStyle(CHALK_WHITE_HEX, 0.95);
          g.fillCircle(headX, headY, 2);
        }
      } else {
        // Pure virgin hollow diamond inner line
        g.lineStyle(0.9, CHALK_WHITE_HEX, 0.45);
        g.beginPath();
        g.moveTo(headX, headY - dh * 0.55);
        g.lineTo(headX + dw * 0.55, headY);
        g.lineTo(headX, headY + dh * 0.55);
        g.lineTo(headX - dw * 0.55, headY);
        g.closePath();
        g.strokePath();
      }
    }

    // 3. 3A Active Parry Aperture Shield
    if (combat.parryActiveTimer > 0) {
      const t = combat.parryActiveTimer / 0.24;
      const rad = 20 + (1 - t) * 7;
      eg.lineStyle(2.2, CHALK_WHITE_HEX, 0.95 * t + 0.15);
      eg.beginPath();
      eg.moveTo(player.x, player.y - rad);
      eg.lineTo(player.x + rad, player.y);
      eg.lineTo(player.x, player.y + rad);
      eg.lineTo(player.x - rad, player.y);
      eg.closePath();
      eg.strokePath();

      eg.lineStyle(1.2, activeAccent, 0.85);
      eg.strokeCircle(player.x, player.y, rad * 0.72);
    }

    // 4. 2C Dynamic Action Epures (0.30s fade)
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
        const rOuter = b.comboStep === 2 ? 34 : 28;
        const rInner = b.comboStep === 2 ? 16 : 14;
        const span = b.comboStep === 2 ? 1.48 : 1.18;
        const steps = 10;

        // Raw white calligraphy ink slash crescent (always crisp and immediate!)
        eg.fillStyle(CHALK_WHITE_HEX, t * 0.75);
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

      // 2C Blueprint Overlay ONLY when a property/domain is active (virgin state = zero math symbols!)
      if (b.domain === 'algebra') {
        const col = getDomainMeta('algebra').accentHex;
        const dirX = Math.cos(baseAngle);
        const dirY = Math.sin(baseAngle);
        const perpX = -dirY;
        const perpY = dirX;

        // Sharp architectural ruler axis & perpendicular ticks (illustration 3!)
        eg.lineStyle(1.3, CHALK_WHITE_HEX, t * 0.9);
        eg.lineBetween(
          b.x - dirX * 14,
          b.y - dirY * 14,
          b.x + dirX * 42,
          b.y + dirY * 42
        );
        // Equilibrium brackets [ ] at action edge
        const ex = b.x + dirX * 30;
        const ey = b.y + dirY * 30;
        eg.lineStyle(1.6, col, t * 0.95);
        eg.lineBetween(ex - perpX * 16, ey - perpY * 16, ex + perpX * 16, ey + perpY * 16);
        // Bracket corner tips
        eg.lineBetween(
          ex - perpX * 16,
          ey - perpY * 16,
          ex - perpX * 16 - dirX * 5,
          ey - perpY * 16 - dirY * 5
        );
        eg.lineBetween(
          ex + perpX * 16,
          ey + perpY * 16,
          ex + perpX * 16 - dirX * 5,
          ey + perpY * 16 - dirY * 5
        );
        // Fine compass arc
        eg.lineStyle(1, CHALK_WHITE_HEX, t * 0.55);
        eg.strokeCircle(b.x, b.y, 18 + (1 - t) * 14);
      } else if (b.kind === 'dash' || b.kind === 'parry') {
        // Virgin state dash / parry: raw white ink geometric speed strokes (zero math notation)
        eg.lineStyle(1.6, CHALK_WHITE_HEX, t * 0.8);
        const dir = b.aim === 'left' ? -1 : 1;
        eg.lineBetween(b.x, b.y - 6, b.x - dir * 26, b.y - 6);
        eg.lineBetween(b.x, b.y + 4, b.x - dir * 20, b.y + 4);
      }
    }

    // 5. Fine vector spark segments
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
