import Phaser from 'phaser';
import {
  PROPERTY_METADATA,
  type ActiveConstruction,
  type ImpulseWave
} from '../../core/combat/PropertySystem';
import {
  CHALK_WHITE_HEX,
  FOUNDER_DOMAINS,
  getDomainMeta,
  INK_BG_HEX,
  type CoreDomainId
} from '../../core/domains/DomainTypes';
import type { Vec2 } from '../../core/math/symmetry';
import { buildCurveSegments } from '../../core/physics/geometry';
import {
  mechanismToRects,
  type ContinuumScreenDefinition,
  type EqualityMechanismState
} from '../../core/world/ContinuumSchema';

export interface ImpactPulse {
  x: number;
  y: number;
  timer: number;
  maxDuration: number;
  radius: number;
}

export interface AxiomWaveEffect {
  x: number;
  y: number;
  radius: number;
  maxRadius: number;
  alpha: number;
  colorHex: number;
}

interface ChalkMote {
  x: number;
  y: number;
  speedY: number;
  driftPhase: number;
  size: number;
}

/**
 * 1C Renderer — "Encre, Craie & Focus"
 * High-craft architectural chalk & ink world renderer:
 * - 3-Plane Monumental Parallax (far astrolabes 8%, mid domain monuments 15%, foreground drafting frames)
 * - Smooth -50% Combat Focus transition + illuminated reactive local Cartesian grid
 * - Multi-pass luminous chalk platforms, structural support ribs, surfable curve bridges & ImpulseWaves
 */
export class MinimalRenderer {
  private readonly farParallaxGfx: Phaser.GameObjects.Graphics;
  private readonly midParallaxGfx: Phaser.GameObjects.Graphics;
  private readonly gridGfx: Phaser.GameObjects.Graphics;
  private readonly worldGfx: Phaser.GameObjects.Graphics;
  private readonly fxGfx: Phaser.GameObjects.Graphics;
  private readonly fgFrameGfx: Phaser.GameObjects.Graphics;

  private combatFocus = 0;
  private impacts: ImpactPulse[] = [];
  private axiomWaves: AxiomWaveEffect[] = [];
  private readonly motes: ChalkMote[];

  constructor(scene: Phaser.Scene, hudCam: Phaser.Cameras.Scene2D.Camera) {
    this.farParallaxGfx = scene.add.graphics().setDepth(-14);
    this.midParallaxGfx = scene.add.graphics().setDepth(-10);
    this.gridGfx = scene.add.graphics().setDepth(-4);
    this.worldGfx = scene.add.graphics().setDepth(4);
    this.fxGfx = scene.add.graphics().setDepth(22);
    this.fgFrameGfx = scene.add.graphics().setDepth(30);

    this.motes = Array.from({ length: 34 }, (_, i) => ({
      x: (i * 97) % 900,
      y: (i * 53) % 360,
      speedY: 4 + (i % 4) * 2.2,
      driftPhase: i * 1.3,
      size: i % 3 === 0 ? 1.6 : 1.0
    }));

    hudCam.ignore([
      this.farParallaxGfx,
      this.midParallaxGfx,
      this.gridGfx,
      this.worldGfx,
      this.fxGfx,
      this.fgFrameGfx
    ]);
  }

  getCombatFocus(): number {
    return this.combatFocus;
  }

  pushImpact(x: number, y: number, radius = 110): void {
    this.impacts.push({ x, y, timer: 0.48, maxDuration: 0.48, radius });
    if (this.impacts.length > 8) this.impacts.shift();
  }

  triggerAxiomWave(x: number, y: number, domain: CoreDomainId): void {
    this.axiomWaves.push({
      x,
      y,
      radius: 12,
      maxRadius: 780,
      alpha: 1,
      colorHex: getDomainMeta(domain).accentHex
    });
  }

  stepEffects(inCombat: boolean, dt: number): void {
    const safeDt = Math.min(Math.max(dt, 0), 0.05);
    const target = inCombat ? 1 : 0;
    const rate = inCombat ? 3.2 : 1.0;
    if (this.combatFocus < target) {
      this.combatFocus = Math.min(target, this.combatFocus + rate * safeDt);
    } else if (this.combatFocus > target) {
      this.combatFocus = Math.max(target, this.combatFocus - rate * safeDt);
    }

    for (const m of this.motes) {
      m.y -= m.speedY * safeDt;
      if (m.y < -10) m.y = 365;
    }

    for (let i = this.impacts.length - 1; i >= 0; i--) {
      this.impacts[i].timer -= safeDt;
      if (this.impacts[i].timer <= 0) this.impacts.splice(i, 1);
    }

    for (let i = this.axiomWaves.length - 1; i >= 0; i--) {
      const w = this.axiomWaves[i];
      w.radius += 460 * safeDt;
      w.alpha = Math.max(0, 1 - w.radius / w.maxRadius);
      if (w.alpha <= 0) this.axiomWaves.splice(i, 1);
    }
  }

  private strokeChalkTop(
    g: Phaser.GameObjects.Graphics,
    x0: number,
    y0: number,
    x1: number,
    y1: number,
    glowHex = CHALK_WHITE_HEX
  ): void {
    g.lineStyle(5, glowHex, 0.11);
    g.lineBetween(x0, y0, x1, y1);
    g.lineStyle(2.2, CHALK_WHITE_HEX, 0.98);
    g.lineBetween(x0, y0, x1, y1);
  }

  private drawDashedLine(
    g: Phaser.GameObjects.Graphics,
    x0: number,
    y0: number,
    x1: number,
    y1: number,
    dash = 6,
    gap = 5
  ): void {
    const dx = x1 - x0;
    const dy = y1 - y0;
    const dist = Math.hypot(dx, dy);
    if (dist < 1) return;
    const ux = dx / dist;
    const uy = dy / dist;
    for (let d = 0; d < dist; d += dash + gap) {
      const end = Math.min(dist, d + dash);
      g.lineBetween(x0 + ux * d, y0 + uy * d, x0 + ux * end, y0 + uy * end);
    }
  }

  private drawDashedRect(
    g: Phaser.GameObjects.Graphics,
    x: number,
    y: number,
    w: number,
    h: number
  ): void {
    this.drawDashedLine(g, x, y, x + w, y);
    this.drawDashedLine(g, x + w, y, x + w, y + h);
    this.drawDashedLine(g, x + w, y + h, x, y + h);
    this.drawDashedLine(g, x, y + h, x, y);
  }

  render(
    screen: ContinuumScreenDefinition,
    playerPos: Vec2,
    cameraScrollX: number,
    awakenedDomains: ReadonlySet<string>,
    mechanisms: EqualityMechanismState[],
    constructions: ActiveConstruction[],
    elapsed: number,
    reachedBelvedere: boolean,
    linkedAnchors: ReadonlyMap<string, Vec2> = new Map(),
    impulseWaves: ImpulseWave[] = []
  ): void {
    const meta = getDomainMeta(screen.domain);
    const accent = meta.accentHex;
    const focusDim = 1 - 0.5 * this.combatFocus; // -50% background dim in combat (1C)

    // =========================================================
    // PLANE 1A — Far Celestial Astrolabe & Chalk Motes (8% alpha)
    // =========================================================
    const fg0 = this.farParallaxGfx;
    fg0.clear();

    const farAlpha = 0.085 * focusDim;
    const farCenterX = screen.width * 0.5 + cameraScrollX * 0.65;
    const farCenterY = screen.height * 0.42;

    fg0.lineStyle(1, CHALK_WHITE_HEX, farAlpha);
    fg0.strokeCircle(farCenterX, farCenterY, 215);
    fg0.strokeCircle(farCenterX, farCenterY, 290);
    // Grand diagonal drafting secants spanning sky
    fg0.lineBetween(0, 30, screen.width, screen.height - 40);
    fg0.lineBetween(0, screen.height - 50, screen.width, 24);

    // Drifting ambient chalk dust motes
    for (const m of this.motes) {
      const mx = (m.x + Math.sin(elapsed * 0.8 + m.driftPhase) * 8) % screen.width;
      fg0.fillStyle(m.size > 1.3 ? accent : CHALK_WHITE_HEX, 0.22 * focusDim);
      fg0.fillCircle(mx, m.y, m.size);
    }

    // =========================================================
    // PLANE 1B — Mid Monumental Domain Silhouettes (14-18% alpha)
    // =========================================================
    const pg = this.midParallaxGfx;
    pg.clear();

    const midAlpha = 0.165 * focusDim;
    const cx = screen.width * 0.48 + cameraScrollX * 0.28;
    const cy = screen.height * 0.44;

    if (screen.hasOriginSealCore) {
      // Monumental Sanctuary of Zero — Sealed Final Boss Core
      pg.lineStyle(1.6, CHALK_WHITE_HEX, midAlpha * 1.1);
      pg.strokeCircle(cx, cy, 126);
      pg.lineStyle(1.1, CHALK_WHITE_HEX, midAlpha * 0.85);
      pg.strokeCircle(cx, cy, 94);
      pg.strokeCircle(cx, cy, 48);
      // Inscribed monumental diamond around core
      pg.beginPath();
      pg.moveTo(cx, cy - 126);
      pg.lineTo(cx + 126, cy);
      pg.lineTo(cx, cy + 126);
      pg.lineTo(cx - 126, cy);
      pg.closePath();
      pg.strokePath();

      // Cardinal domain conduits radiating from Origin
      pg.lineBetween(0, cy, screen.width, cy);
      pg.lineBetween(cx, 12, cx, screen.height - 50);

      // If Algebra is awakened, illuminate the West Conduit toward Algebra!
      if (awakenedDomains.has('algebra')) {
        pg.lineStyle(2.4, getDomainMeta('algebra').accentHex, 0.42);
        pg.lineBetween(0, cy, cx - 94, cy);
      }

      const rot = elapsed * 0.14;
      pg.lineStyle(1, CHALK_WHITE_HEX, midAlpha * 0.9);
      for (let i = 0; i < 12; i++) {
        const a = rot + (i * Math.PI) / 6;
        pg.lineBetween(
          cx + Math.cos(a) * 94,
          cy + Math.sin(a) * 94,
          cx + Math.cos(a) * (i % 3 === 0 ? 114 : 104),
          cy + Math.sin(a) * (i % 3 === 0 ? 114 : 104)
        );
      }

      // 4 Founder Seals (West=Algebra, East=Geometry, South=Sequences, North=Analysis)
      const sealCoords: Array<{ domain: CoreDomainId; sx: number; sy: number }> = [
        { domain: FOUNDER_DOMAINS[0], sx: cx - 94, sy: cy },
        { domain: FOUNDER_DOMAINS[1], sx: cx + 94, sy: cy },
        { domain: FOUNDER_DOMAINS[2], sx: cx, sy: cy + 94 },
        { domain: FOUNDER_DOMAINS[3], sx: cx, sy: cy - 94 }
      ];
      for (const s of sealCoords) {
        const lit = awakenedDomains.has(s.domain);
        const sColor = lit ? getDomainMeta(s.domain).accentHex : CHALK_WHITE_HEX;
        if (lit) {
          pg.lineStyle(5, sColor, 0.22);
          pg.strokeCircle(s.sx, s.sy, 14);
        }
        pg.beginPath();
        pg.moveTo(s.sx, s.sy - 13);
        pg.lineTo(s.sx + 10, s.sy);
        pg.lineTo(s.sx, s.sy + 13);
        pg.lineTo(s.sx - 10, s.sy);
        pg.closePath();
        if (lit) {
          pg.fillStyle(sColor, 0.32);
          pg.fillPath();
        }
        pg.lineStyle(lit ? 2.2 : 1.2, sColor, lit ? 0.98 : midAlpha * 1.5);
        pg.strokePath();
      }
    } else if (screen.domain === 'algebra') {
      // Monumental Algebra Scales & Receding '[  =  ]' Monolith Arches
      for (const archX of [cx - 230, cx + 230]) {
        pg.lineStyle(1.2, CHALK_WHITE_HEX, midAlpha * 0.65);
        pg.lineBetween(archX - 38, 48, archX - 52, 48);
        pg.lineBetween(archX - 52, 48, archX - 52, 260);
        pg.lineBetween(archX - 52, 260, archX - 38, 260);

        pg.lineBetween(archX + 38, 48, archX + 52, 48);
        pg.lineBetween(archX + 52, 48, archX + 52, 260);
        pg.lineBetween(archX + 52, 260, archX + 38, 260);
      }

      // Grand Central Celestial Scale
      const sway = Math.sin(elapsed * 0.5) * 0.045;
      pg.lineStyle(1.5, accent, midAlpha * 1.15);
      pg.lineBetween(cx, 14, cx, screen.height - 54);
      pg.strokeCircle(cx, 96, 46);

      const beamHalf = 210;
      const bx0 = cx - Math.cos(sway) * beamHalf;
      const by0 = 96 - Math.sin(sway) * beamHalf;
      const bx1 = cx + Math.cos(sway) * beamHalf;
      const by1 = 96 + Math.sin(sway) * beamHalf;
      pg.lineBetween(bx0, by0, bx1, by1);

      // Suspended equilibrium pans
      pg.lineStyle(1.1, accent, midAlpha * 0.92);
      for (const [px, py] of [
        [bx0, by0],
        [bx1, by1]
      ]) {
        pg.lineBetween(px, py, px - 34, py + 82);
        pg.lineBetween(px, py, px + 34, py + 82);
        pg.lineBetween(px - 40, py + 82, px + 40, py + 82);
        pg.strokeCircle(px, py, 4);
      }
    }

    // =========================================================
    // LAYER 2 — Reactive Local Cartesian Grid (1C Combat Focus)
    // =========================================================
    const gg = this.gridGfx;
    gg.clear();
    const gridStrength = Math.max(this.combatFocus, this.impacts.length > 0 ? 0.5 : 0);
    if (gridStrength > 0.02) {
      const spacing = 24;
      const sources: Array<{ x: number; y: number; r: number; a: number }> = [
        { x: playerPos.x, y: playerPos.y, r: 120, a: 0.25 * this.combatFocus }
      ];
      for (const imp of this.impacts) {
        const t = imp.timer / imp.maxDuration;
        sources.push({ x: imp.x, y: imp.y, r: imp.radius, a: 0.38 * t });
      }

      for (const src of sources) {
        if (src.a <= 0.01) continue;
        const xMin = Math.max(0, Math.floor((src.x - src.r) / spacing) * spacing);
        const xMax = Math.min(screen.width, Math.ceil((src.x + src.r) / spacing) * spacing);
        const yMin = Math.max(0, Math.floor((src.y - src.r) / spacing) * spacing);
        const yMax = Math.min(screen.height, Math.ceil((src.y + src.r) / spacing) * spacing);

        for (let x = xMin; x <= xMax; x += spacing) {
          const dx = Math.abs(x - src.x);
          const falloff = Math.max(0, 1 - dx / src.r);
          if (falloff <= 0.02) continue;
          const halfSpan = Math.sqrt(Math.max(0, src.r * src.r - dx * dx));
          gg.lineStyle(1, accent, src.a * falloff);
          gg.lineBetween(x, Math.max(0, src.y - halfSpan), x, Math.min(screen.height, src.y + halfSpan));
        }
        for (let y = yMin; y <= yMax; y += spacing) {
          const dy = Math.abs(y - src.y);
          const falloff = Math.max(0, 1 - dy / src.r);
          if (falloff <= 0.02) continue;
          const halfSpan = Math.sqrt(Math.max(0, src.r * src.r - dy * dy));
          gg.lineStyle(1, accent, src.a * falloff);
          gg.lineBetween(Math.max(0, src.x - halfSpan), y, Math.min(screen.width, src.x + halfSpan), y);
        }
      }
    }

    // =========================================================
    // LAYER 3 — Foreground 100% Crisp Architectural Chalk World
    // =========================================================
    const wg = this.worldGfx;
    wg.clear();

    for (const r of screen.platforms) {
      // Vertical structural support columns below floating ledges (grounds ledges visually!)
      if (r.height <= 24 && r.y < screen.height - 40) {
        wg.lineStyle(1, CHALK_WHITE_HEX, 0.11);
        wg.lineBetween(r.x + 8, r.y + r.height, r.x + 8, screen.height);
        wg.lineBetween(r.x + r.width - 8, r.y + r.height, r.x + r.width - 8, screen.height);
        // Subtle architectural X-truss right under ledge
        wg.lineBetween(r.x + 8, r.y + r.height, r.x + r.width - 8, r.y + r.height + 18);
        wg.lineBetween(r.x + r.width - 8, r.y + r.height, r.x + 8, r.y + r.height + 18);
      }

      // Matte obsidian monolith fill
      wg.fillStyle(0x04060c, 0.98);
      wg.fillRect(r.x, r.y, r.width, r.height);

      // Precision diagonal drafting hatching inside thick slabs
      if (r.height >= 20) {
        wg.lineStyle(1, CHALK_WHITE_HEX, 0.09);
        for (let hx = r.x + 14; hx < r.x + r.width + r.height; hx += 16) {
          const x0 = Math.min(r.x + r.width, hx);
          const y0 = r.y + Math.max(0, hx - (r.x + r.width));
          const x1 = Math.max(r.x, hx - r.height);
          const y1 = Math.min(r.y + r.height, r.y + (hx - x1));
          wg.lineBetween(x0, y0, x1, y1);
        }
      }

      // Side & bottom crisp hairline frame
      wg.lineStyle(1.2, CHALK_WHITE_HEX, 0.55);
      wg.strokeRect(r.x, r.y, r.width, r.height);

      // Luminous multi-pass chalk top edge + inner architectural bevel line
      this.strokeChalkTop(wg, r.x, r.y, r.x + r.width, r.y, accent);
      wg.lineStyle(0.9, CHALK_WHITE_HEX, 0.32);
      wg.lineBetween(r.x + 2, r.y + 4, r.x + r.width - 2, r.y + 4);

      // Precision ruler graduations (8px / 32px / 64px)
      wg.lineStyle(1, CHALK_WHITE_HEX, 0.48);
      for (let tx = r.x + 16; tx < r.x + r.width - 8; tx += 16) {
        const rel = tx - r.x;
        const tickLen = rel % 64 === 0 ? 7 : rel % 32 === 0 ? 4.5 : 2.5;
        wg.lineBetween(tx, r.y, tx, r.y + tickLen);
      }

      // Corner compass rivets
      wg.fillStyle(CHALK_WHITE_HEX, 0.75);
      wg.fillCircle(r.x + 4, r.y + 4, 1.3);
      wg.fillCircle(r.x + r.width - 4, r.y + 4, 1.3);
    }

    // Surfable Mathematical Curves (parabola / sine bridges with suspension filaments!)
    for (const cSpec of screen.curves ?? []) {
      const segs = buildCurveSegments(cSpec);
      // Vertical suspension filaments
      wg.lineStyle(1, CHALK_WHITE_HEX, 0.12);
      for (let i = 0; i < segs.length; i += 3) {
        const p = segs[i].p0;
        wg.lineBetween(p.x, p.y, p.x, p.y + 28);
      }
      // Luminous 3-pass chalk curve
      wg.lineStyle(5.5, accent, 0.14);
      for (const s of segs) wg.lineBetween(s.p0.x, s.p0.y, s.p1.x, s.p1.y);
      wg.lineStyle(2.2, CHALK_WHITE_HEX, 0.98);
      for (const s of segs) wg.lineBetween(s.p0.x, s.p0.y, s.p1.x, s.p1.y);
      // Normal graduation ticks along curve
      wg.lineStyle(1, accent, 0.55);
      for (let i = 1; i < segs.length; i += 2) {
        const p = segs[i].p0;
        wg.lineBetween(p.x, p.y - 2, p.x, p.y + 4);
      }
    }

    // Seamless Open Edge Horizon Chevrons (zero portals!)
    for (const edge of screen.edges) {
      const pulse = 0.32 + Math.sin(elapsed * 2.8) * 0.14;
      wg.lineStyle(1.4, accent, pulse);
      const midY = ((edge.minCoord ?? 180) + (edge.maxCoord ?? 290)) * 0.5;
      if (edge.edge === 'west') {
        wg.lineBetween(14, midY - 12, 5, midY);
        wg.lineBetween(5, midY, 14, midY + 12);
        wg.lineBetween(22, midY - 7, 16, midY);
        wg.lineBetween(16, midY, 22, midY + 7);
      } else if (edge.edge === 'east') {
        wg.lineBetween(screen.width - 14, midY - 12, screen.width - 5, midY);
        wg.lineBetween(screen.width - 5, midY, screen.width - 14, midY + 12);
        wg.lineBetween(screen.width - 22, midY - 7, screen.width - 16, midY);
        wg.lineBetween(screen.width - 16, midY, screen.width - 22, midY + 7);
      }
    }

    // 5A / 5C Equality Pair Mechanisms (=)
    for (const m of mechanisms) {
      const [rA, rB] = mechanismToRects(m);
      const ax = rA.x + rA.width / 2;
      const ay = rA.y + rA.height / 2;
      const bx = rB.x + rB.width / 2;
      const by = rB.y + rB.height / 2;
      const midX = (ax + bx) / 2;
      const midY = (ay + by) / 2;
      const glow = m.pulseTimer > 0 ? 1 : 0.84;
      const eqColor = m.mode === 'equal' ? accent : CHALK_WHITE_HEX;

      // Dashed tension rod + vertical guide rails for both platforms
      wg.lineStyle(1, CHALK_WHITE_HEX, 0.18);
      wg.lineBetween(ax, m.spec.platformA.baseY - m.spec.travelY - 8, ax, m.spec.platformA.baseY + m.spec.travelY + 18);
      wg.lineBetween(bx, m.spec.platformB.baseY - m.spec.travelY - 8, bx, m.spec.platformB.baseY + m.spec.travelY + 18);

      wg.lineStyle(1.2, accent, 0.42 * glow);
      this.drawDashedLine(wg, ax, ay, bx, by, 5, 4);

      // Luminous central '=' Fulcrum Medallion
      const barW = 16 + m.pulseTimer * 7;
      wg.lineStyle(5, accent, 0.18 * glow);
      wg.strokeCircle(midX, midY, 16);
      wg.fillStyle(INK_BG_HEX, 0.96);
      wg.fillCircle(midX, midY, 15);
      wg.lineStyle(1.4, accent, 0.85);
      wg.strokeCircle(midX, midY, 15);

      wg.lineStyle(2.5, eqColor, 1);
      wg.lineBetween(midX - barW / 2, midY - 3.8, midX + barW / 2, midY - 3.8);
      wg.lineBetween(midX - barW / 2, midY + 3.8, midX + barW / 2, midY + 3.8);

      if (m.mode === 'inverted') {
        wg.lineStyle(1.2, accent, 0.8);
        wg.lineBetween(midX - 21, midY + 6, midX - 21, midY - 6);
        wg.lineBetween(midX - 24, midY - 2, midX - 21, midY - 6);
        wg.lineBetween(midX - 18, midY - 2, midX - 21, midY - 6);
        wg.lineBetween(midX + 21, midY - 6, midX + 21, midY + 6);
        wg.lineBetween(midX + 18, midY + 2, midX + 21, midY + 6);
        wg.lineBetween(midX + 24, midY + 2, midX + 21, midY + 6);
      }

      for (const r of [rA, rB]) {
        wg.fillStyle(0x04060c, 0.98);
        wg.fillRect(r.x, r.y, r.width, r.height);
        this.strokeChalkTop(wg, r.x, r.y, r.x + r.width, r.y, accent);
        wg.lineStyle(1.5, accent, 0.88);
        wg.strokeRect(r.x, r.y, r.width, r.height);
      }
    }

    // Calm Property Emitters (alg-03)
    for (const em of screen.emitters ?? []) {
      const pulse = 0.72 + Math.sin(elapsed * 4) * 0.25;
      wg.lineStyle(4.5, accent, 0.16 * pulse);
      wg.strokeCircle(em.x, em.y, 13);
      wg.lineStyle(1.6, accent, pulse);
      wg.beginPath();
      wg.moveTo(em.x, em.y - 12);
      wg.lineTo(em.x + 11, em.y);
      wg.lineTo(em.x, em.y + 12);
      wg.lineTo(em.x - 11, em.y);
      wg.closePath();
      wg.strokePath();
      wg.lineStyle(2.2, CHALK_WHITE_HEX, 1);
      wg.lineBetween(em.x - 4.5, em.y, em.x + 4.5, em.y);
    }

    // 6B Superposition Nodes: dashed gray when dormant -> luminous solid accent when awakened!
    for (const node of screen.superpositionNodes ?? []) {
      if (!node.rect) continue;
      const r = node.rect;
      const awake = awakenedDomains.has(node.requiredDomain);
      const nodeAccent = getDomainMeta(node.requiredDomain).accentHex;

      if (!awake) {
        wg.lineStyle(1.4, 0x64748b, 0.58);
        this.drawDashedRect(wg, r.x, r.y, r.width, r.height);
        const mx = r.x + r.width / 2;
        const my = r.y + r.height / 2;
        wg.beginPath();
        wg.moveTo(mx, my - 4.5);
        wg.lineTo(mx + 4.5, my);
        wg.lineTo(mx, my + 4.5);
        wg.lineTo(mx - 4.5, my);
        wg.closePath();
        wg.strokePath();
      } else {
        wg.fillStyle(INK_BG_HEX, 0.96);
        wg.fillRect(r.x, r.y, r.width, r.height);
        this.strokeChalkTop(wg, r.x, r.y, r.x + r.width, r.y, nodeAccent);
        wg.lineStyle(2, nodeAccent, 0.96);
        wg.strokeRect(r.x, r.y, r.width, r.height);
      }
    }

    // Secret Belvedere Observatory Crest in origin-core
    if (screen.belvedereZone) {
      const bz = screen.belvedereZone;
      const bx = bz.x + bz.width / 2;
      const by = bz.y + bz.height / 2;
      const awake = awakenedDomains.has(bz.requiredDomain);
      const bCol = awake ? getDomainMeta(bz.requiredDomain).accentHex : 0x64748b;
      const bAlpha = reachedBelvedere ? 1 : awake ? 0.88 : 0.34;
      const spin = elapsed * (reachedBelvedere ? 1.8 : 0.65);

      if (awake) {
        wg.lineStyle(5, bCol, 0.18);
        wg.strokeCircle(bx, by, 17);
      }
      wg.lineStyle(1.6, bCol, bAlpha);
      wg.strokeCircle(bx, by, 15);
      for (let i = 0; i < 4; i++) {
        const a = spin + (i * Math.PI) / 2;
        wg.lineBetween(
          bx + Math.cos(a) * 7,
          by + Math.sin(a) * 7,
          bx + Math.cos(a) * 21,
          by + Math.sin(a) * 21
        );
      }
    }

    // =========================================================
    // Active 3B Constructions, 3C ImpulseWaves & Axiom Waves
    // =========================================================
    const fg = this.fxGfx;
    fg.clear();

    for (const c of constructions) {
      const lifeRatio = Math.min(1, c.timer / 1.0);
      const col = getDomainMeta(c.domain).accentHex;
      const curW = c.width * c.spawnProgress;
      const rx = c.x - curW / 2;
      const ry = c.y - c.height / 2;

      fg.lineStyle(5.5, col, 0.18 * lifeRatio);
      fg.strokeRect(rx, ry, curW, c.height);

      fg.fillStyle(INK_BG_HEX, 0.95);
      fg.fillRect(rx, ry, curW, c.height);
      fg.lineStyle(2, col, 0.98 * lifeRatio);
      fg.strokeRect(rx, ry, curW, c.height);

      // Bold chalk '=' inside the Equality Construction
      const eqSpan = Math.min(18, curW * 0.35);
      fg.lineStyle(2.2, CHALK_WHITE_HEX, 0.98 * lifeRatio);
      fg.lineBetween(c.x - eqSpan, c.y - 3, c.x + eqSpan, c.y - 3);
      fg.lineBetween(c.x - eqSpan, c.y + 3, c.x + eqSpan, c.y + 3);

      // Anchor diamonds at both ends
      fg.fillStyle(col, lifeRatio);
      fg.fillCircle(rx, c.y, 2.5);
      fg.fillCircle(rx + curW, c.y, 2.5);

      if (c.kind === 'equality-link' && c.linkedIds.length >= 2) {
        const p0 = linkedAnchors.get(c.linkedIds[0]);
        const p1 = linkedAnchors.get(c.linkedIds[1]);
        if (p0 && p1) {
          fg.lineStyle(4, col, 0.15 * lifeRatio);
          fg.lineBetween(p0.x, p0.y, p1.x, p1.y);
          fg.lineStyle(1.5, col, 0.78 * lifeRatio);
          this.drawDashedLine(fg, p0.x, p0.y, p1.x, p1.y, 6, 4);
        }
      }
    }

    // Render Physical 3C Impulse Waves ([ − ] / [ = ] travelling shock-brackets!)
    for (const w of impulseWaves) {
      const t = Math.max(0, w.life / w.maxLife);
      const col = getDomainMeta(w.domain).accentHex;
      const ang = Math.atan2(w.vy, w.vx);
      const cos = Math.cos(ang);
      const sin = Math.sin(ang);
      const px = -sin;
      const py = cos;

      // Leading shock-arc + glowing operator inside
      fg.lineStyle(6, col, t * 0.22);
      fg.strokeCircle(w.x, w.y, w.radius);

      fg.lineStyle(2.2, CHALK_WHITE_HEX, t);
      fg.beginPath();
      fg.arc(w.x, w.y, w.radius, ang - 1.15, ang + 1.15, false);
      fg.strokePath();

      // Trailing speed hairlines
      fg.lineStyle(1.3, col, t * 0.85);
      fg.lineBetween(w.x - cos * 18 + px * 8, w.y - sin * 18 + py * 8, w.x + px * 8, w.y + py * 8);
      fg.lineBetween(w.x - cos * 18 - px * 8, w.y - sin * 18 - py * 8, w.x - px * 8, w.y - py * 8);

      const sym = PROPERTY_METADATA[w.property].symbol;
      fg.lineStyle(2.4, col, t);
      if (sym === '−') {
        fg.lineBetween(w.x - 5, w.y, w.x + 5, w.y);
      } else {
        fg.lineBetween(w.x - 5, w.y - 2.2, w.x + 5, w.y - 2.2);
        fg.lineBetween(w.x - 5, w.y + 2.2, w.x + 5, w.y + 2.2);
      }
    }

    for (const w of this.axiomWaves) {
      fg.lineStyle(6, w.colorHex, w.alpha * 0.2);
      fg.strokeCircle(w.x, w.y, w.radius);
      fg.lineStyle(2.8, w.colorHex, w.alpha * 0.95);
      fg.strokeCircle(w.x, w.y, w.radius);
      fg.lineStyle(1.4, CHALK_WHITE_HEX, w.alpha * 0.9);
      fg.strokeCircle(w.x, w.y, Math.max(2, w.radius - 14));
    }

    // =========================================================
    // Foreground Subtle Drafting Pillars (Hollow Knight Depth!)
    // =========================================================
    const fgg = this.fgFrameGfx;
    fgg.clear();
    const fgShift = -cameraScrollX * 0.16;
    for (const pillarX of [28 + fgShift, screen.width - 28 + fgShift]) {
      fgg.fillStyle(0x020307, 0.55);
      fgg.fillRect(pillarX - 6, 0, 12, screen.height);
      fgg.lineStyle(1, CHALK_WHITE_HEX, 0.08);
      fgg.lineBetween(pillarX, 0, pillarX, screen.height);
    }
  }
}
