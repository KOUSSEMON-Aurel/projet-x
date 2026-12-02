import Phaser from 'phaser';
import type { ActiveConstruction } from '../../core/combat/PropertySystem';
import {
  CHALK_WHITE_HEX,
  FOUNDER_DOMAINS,
  getDomainMeta,
  INK_BG_HEX,
  type CoreDomainId
} from '../../core/domains/DomainTypes';
import type { Vec2 } from '../../core/math/symmetry';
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

/**
 * 1C Renderer — "Encre, Craie & Focus"
 * Strict 3-Layer, Max 2 Active Colors (Hero + Domain Accent).
 * Zero painted PNGs, zero normal maps, zero neon soup.
 */
export class MinimalRenderer {
  private readonly parallaxGfx: Phaser.GameObjects.Graphics;
  private readonly gridGfx: Phaser.GameObjects.Graphics;
  private readonly worldGfx: Phaser.GameObjects.Graphics;
  private readonly fxGfx: Phaser.GameObjects.Graphics;

  private combatFocus = 0;
  private impacts: ImpactPulse[] = [];
  private axiomWaves: AxiomWaveEffect[] = [];

  constructor(scene: Phaser.Scene, hudCam: Phaser.Cameras.Scene2D.Camera) {
    this.parallaxGfx = scene.add.graphics().setDepth(-10);
    this.gridGfx = scene.add.graphics().setDepth(-4);
    this.worldGfx = scene.add.graphics().setDepth(4);
    this.fxGfx = scene.add.graphics().setDepth(22);

    hudCam.ignore([this.parallaxGfx, this.gridGfx, this.worldGfx, this.fxGfx]);
  }

  getCombatFocus(): number {
    return this.combatFocus;
  }

  pushImpact(x: number, y: number, radius = 92): void {
    this.impacts.push({ x, y, timer: 0.45, maxDuration: 0.45, radius });
    if (this.impacts.length > 8) this.impacts.shift();
  }

  triggerAxiomWave(x: number, y: number, domain: CoreDomainId): void {
    this.axiomWaves.push({
      x,
      y,
      radius: 10,
      maxRadius: 680,
      alpha: 1,
      colorHex: getDomainMeta(domain).accentHex
    });
  }

  stepEffects(inCombat: boolean, dt: number): void {
    const safeDt = Math.min(Math.max(dt, 0), 0.05);
    // Smooth 1C Combat Focus transition (fast dim into combat, 1.0s smooth restore when calm)
    const target = inCombat ? 1 : 0;
    const rate = inCombat ? 3.5 : 1.0;
    if (this.combatFocus < target) {
      this.combatFocus = Math.min(target, this.combatFocus + rate * safeDt);
    } else if (this.combatFocus > target) {
      this.combatFocus = Math.max(target, this.combatFocus - rate * safeDt);
    }

    for (let i = this.impacts.length - 1; i >= 0; i--) {
      this.impacts[i].timer -= safeDt;
      if (this.impacts[i].timer <= 0) this.impacts.splice(i, 1);
    }

    for (let i = this.axiomWaves.length - 1; i >= 0; i--) {
      const w = this.axiomWaves[i];
      w.radius += 420 * safeDt;
      w.alpha = Math.max(0, 1 - w.radius / w.maxRadius);
      if (w.alpha <= 0) this.axiomWaves.splice(i, 1);
    }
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
    linkedAnchors: ReadonlyMap<string, Vec2> = new Map()
  ): void {
    const meta = getDomainMeta(screen.domain);
    const accent = meta.accentHex;

    // ---------------------------------------------------------
    // LAYER 1 — Discrete Monumental Geometric Parallax (10-18%)
    // Dims by -50% smoothly when combatFocus approaches 1 (1C)
    // ---------------------------------------------------------
    const pg = this.parallaxGfx;
    pg.clear();

    const parallaxAlpha = 0.16 * (1 - 0.5 * this.combatFocus);
    const pxShift = cameraScrollX * 0.22;
    const cx = screen.width * 0.5 + pxShift * 0.35;
    const cy = screen.height * 0.45;

    if (screen.hasOriginSealCore) {
      // Monumental sealed Final Boss Core at L'Origine (4 Founder Seals)
      pg.lineStyle(1.4, CHALK_WHITE_HEX, parallaxAlpha);
      pg.strokeCircle(cx, cy, 118);
      pg.lineStyle(1, CHALK_WHITE_HEX, parallaxAlpha * 0.72);
      pg.strokeCircle(cx, cy, 86);
      pg.strokeCircle(cx, cy, 42);
      pg.lineBetween(cx - 155, cy, cx + 155, cy);
      pg.lineBetween(cx, cy - 138, cx, cy + 138);

      // Slow rotating subtle compass ticks
      const rot = elapsed * 0.12;
      for (let i = 0; i < 8; i++) {
        const a = rot + (i * Math.PI) / 4;
        pg.lineBetween(
          cx + Math.cos(a) * 86,
          cy + Math.sin(a) * 86,
          cx + Math.cos(a) * 102,
          cy + Math.sin(a) * 102
        );
      }

      // 4 Founder Domain Seals around the Origin Core (West=Algebra, East=Geometry, South=Sequences, North=Analysis)
      const sealCoords: Array<{ domain: CoreDomainId; sx: number; sy: number }> = [
        { domain: FOUNDER_DOMAINS[0], sx: cx - 86, sy: cy }, // Algebra (West)
        { domain: FOUNDER_DOMAINS[1], sx: cx + 86, sy: cy }, // Geometry (East)
        { domain: FOUNDER_DOMAINS[2], sx: cx, sy: cy + 86 }, // Sequences (South)
        { domain: FOUNDER_DOMAINS[3], sx: cx, sy: cy - 86 } // Analysis (North)
      ];
      for (const s of sealCoords) {
        const lit = awakenedDomains.has(s.domain);
        const sColor = lit ? getDomainMeta(s.domain).accentHex : CHALK_WHITE_HEX;
        const sAlpha = lit ? 0.92 : parallaxAlpha * 1.4;
        pg.beginPath();
        pg.moveTo(s.sx, s.sy - 11);
        pg.lineTo(s.sx + 9, s.sy);
        pg.lineTo(s.sx, s.sy + 11);
        pg.lineTo(s.sx - 9, s.sy);
        pg.closePath();
        if (lit) {
          pg.fillStyle(sColor, 0.28);
          pg.fillPath();
        }
        pg.lineStyle(lit ? 1.8 : 1.1, sColor, sAlpha);
        pg.strokePath();
        if (lit) {
          pg.fillStyle(sColor, 0.95);
          pg.fillCircle(s.sx, s.sy, 2.5);
        }
      }
    } else if (screen.domain === 'algebra') {
      // Monumental discrete Algebra architectural scales & plumb lines (10-18% opacity)
      const sway = Math.sin(elapsed * 0.45) * 0.035;
      pg.lineStyle(1.3, accent, parallaxAlpha);
      // Central plumb column
      pg.lineBetween(cx, 18, cx, screen.height - 40);
      // Grand balance beam
      const beamHalf = 195;
      const bx0 = cx - Math.cos(sway) * beamHalf;
      const by0 = 104 - Math.sin(sway) * beamHalf;
      const bx1 = cx + Math.cos(sway) * beamHalf;
      const by1 = 104 + Math.sin(sway) * beamHalf;
      pg.lineBetween(bx0, by0, bx1, by1);
      // Hanging pan triangles
      pg.lineStyle(1, accent, parallaxAlpha * 0.85);
      pg.lineBetween(bx0, by0, bx0 - 30, by0 + 72);
      pg.lineBetween(bx0, by0, bx0 + 30, by0 + 72);
      pg.lineBetween(bx0 - 34, by0 + 72, bx0 + 34, by0 + 72);

      pg.lineBetween(bx1, by1, bx1 - 30, by1 + 72);
      pg.lineBetween(bx1, by1, bx1 + 30, by1 + 72);
      pg.lineBetween(bx1 - 34, by1 + 72, bx1 + 34, by1 + 72);

      // Subtle grand reference arc & equality bars behind arena
      pg.lineStyle(1, CHALK_WHITE_HEX, parallaxAlpha * 0.5);
      pg.strokeCircle(cx, 104, 54);
      pg.lineBetween(cx - 22, 98, cx + 22, 98);
      pg.lineBetween(cx - 22, 110, cx + 22, 110);
    }

    // ---------------------------------------------------------
    // LAYER 2 — Reactive Local Cartesian Grid (1C Combat Focus)
    // Illuminates subtly under player footsteps & combat impacts
    // ---------------------------------------------------------
    const gg = this.gridGfx;
    gg.clear();
    const gridStrength = Math.max(this.combatFocus, this.impacts.length > 0 ? 0.45 : 0);
    if (gridStrength > 0.02) {
      const spacing = 24;
      const sources: Array<{ x: number; y: number; r: number; a: number }> = [
        { x: playerPos.x, y: playerPos.y, r: 108, a: 0.22 * this.combatFocus }
      ];
      for (const imp of this.impacts) {
        const t = imp.timer / imp.maxDuration;
        sources.push({ x: imp.x, y: imp.y, r: imp.radius, a: 0.34 * t });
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

    // ---------------------------------------------------------
    // LAYER 3 — Foreground 100% Crisp Chalk-White Vector World
    // ---------------------------------------------------------
    const wg = this.worldGfx;
    wg.clear();

    // Solid platforms: dark ink fill + crisp chalk-white border + fine 16px graduations & hatching
    for (const r of screen.platforms) {
      wg.fillStyle(INK_BG_HEX, 0.96);
      wg.fillRect(r.x, r.y, r.width, r.height);

      // Delicate geometric diagonal hatching inside thick masonry
      if (r.height >= 20) {
        wg.lineStyle(1, CHALK_WHITE_HEX, 0.08);
        for (let hx = r.x + 12; hx < r.x + r.width + r.height; hx += 18) {
          const x0 = Math.min(r.x + r.width, hx);
          const y0 = r.y + Math.max(0, hx - (r.x + r.width));
          const x1 = Math.max(r.x, hx - r.height);
          const y1 = Math.min(r.y + r.height, r.y + (hx - x1));
          wg.lineBetween(x0, y0, x1, y1);
        }
      }

      // Crisp chalk outline
      wg.lineStyle(1.6, CHALK_WHITE_HEX, 0.92);
      wg.strokeRect(r.x, r.y, r.width, r.height);

      // Subtle ruler graduation ticks along top surface
      wg.lineStyle(1, CHALK_WHITE_HEX, 0.42);
      for (let tx = r.x + 16; tx < r.x + r.width - 8; tx += 16) {
        const tickLen = (tx - r.x) % 64 === 0 ? 5 : 2.5;
        wg.lineBetween(tx, r.y, tx, r.y + tickLen);
      }
    }

    // Seamless edge horizon indicators (subtle chalk chevrons on open screen edges — zero portals!)
    for (const edge of screen.edges) {
      const pulse = 0.25 + Math.sin(elapsed * 2.5) * 0.1;
      wg.lineStyle(1.2, accent, pulse);
      const midY = ((edge.minCoord ?? 180) + (edge.maxCoord ?? 280)) * 0.5;
      if (edge.edge === 'west') {
        wg.lineBetween(10, midY - 10, 4, midY);
        wg.lineBetween(4, midY, 10, midY + 10);
      } else if (edge.edge === 'east') {
        wg.lineBetween(screen.width - 10, midY - 10, screen.width - 4, midY);
        wg.lineBetween(screen.width - 4, midY, screen.width - 10, midY + 10);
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
      const glow = m.pulseTimer > 0 ? 1 : 0.78;
      const eqColor = m.mode === 'equal' ? accent : CHALK_WHITE_HEX;

      // Delicate geometric link bar joining the two platforms through central =
      wg.lineStyle(1, eqColor, 0.35 * glow);
      this.drawDashedLine(wg, ax, ay, bx, by, 4, 4);

      // Luminous central '=' glyph
      const barW = 14 + m.pulseTimer * 6;
      wg.fillStyle(INK_BG_HEX, 0.92);
      wg.fillCircle(midX, midY, 13);
      wg.lineStyle(2.2, eqColor, glow);
      wg.lineBetween(midX - barW / 2, midY - 3.5, midX + barW / 2, midY - 3.5);
      wg.lineBetween(midX - barW / 2, midY + 3.5, midX + barW / 2, midY + 3.5);
      if (m.mode === 'inverted') {
        // Subtle opposite-direction vertical arrowheads showing balance coupling
        wg.lineStyle(1.1, accent, 0.72);
        wg.lineBetween(midX - 18, midY + 5, midX - 18, midY - 5);
        wg.lineBetween(midX - 21, midY - 2, midX - 18, midY - 5);
        wg.lineBetween(midX - 15, midY - 2, midX - 18, midY - 5);
        wg.lineBetween(midX + 18, midY - 5, midX + 18, midY + 5);
        wg.lineBetween(midX + 15, midY + 2, midX + 18, midY + 5);
        wg.lineBetween(midX + 21, midY + 2, midX + 18, midY + 5);
      }

      // Linked platforms themselves
      for (const r of [rA, rB]) {
        wg.fillStyle(INK_BG_HEX, 0.95);
        wg.fillRect(r.x, r.y, r.width, r.height);
        wg.lineStyle(2, eqColor, 0.95);
        wg.strokeRect(r.x, r.y, r.width, r.height);
        wg.fillStyle(accent, 0.85);
        wg.fillCircle(r.x + 6, r.y + r.height / 2, 1.8);
        wg.fillCircle(r.x + r.width - 6, r.y + r.height / 2, 1.8);
      }
    }

    // Calm Property Emitters (alg-03)
    for (const em of screen.emitters ?? []) {
      const pulse = 0.7 + Math.sin(elapsed * 4) * 0.25;
      wg.lineStyle(1.6, accent, pulse);
      wg.beginPath();
      wg.moveTo(em.x, em.y - 10);
      wg.lineTo(em.x + 9, em.y);
      wg.lineTo(em.x, em.y + 10);
      wg.lineTo(em.x - 9, em.y);
      wg.closePath();
      wg.strokePath();
      // Inner operator (−)
      wg.lineStyle(2, CHALK_WHITE_HEX, 0.95);
      wg.lineBetween(em.x - 4, em.y, em.x + 4, em.y);
    }

    // 6B Superposition Nodes: dashed gray when dormant -> solid luminous accent when awakened!
    for (const node of screen.superpositionNodes ?? []) {
      if (!node.rect) continue;
      const r = node.rect;
      const awake = awakenedDomains.has(node.requiredDomain);
      const nodeAccent = getDomainMeta(node.requiredDomain).accentHex;

      if (!awake) {
        wg.lineStyle(1.3, 0x64748b, 0.55);
        this.drawDashedRect(wg, r.x, r.y, r.width, r.height);
        // Tiny hollow dormant diamond at center
        const mx = r.x + r.width / 2;
        const my = r.y + r.height / 2;
        wg.beginPath();
        wg.moveTo(mx, my - 4);
        wg.lineTo(mx + 4, my);
        wg.lineTo(mx, my + 4);
        wg.lineTo(mx - 4, my);
        wg.closePath();
        wg.strokePath();
      } else {
        wg.fillStyle(INK_BG_HEX, 0.94);
        wg.fillRect(r.x, r.y, r.width, r.height);
        wg.lineStyle(2, nodeAccent, 0.96);
        wg.strokeRect(r.x, r.y, r.width, r.height);
        wg.lineStyle(1, CHALK_WHITE_HEX, 0.8);
        wg.lineBetween(r.x + 2, r.y + 2, r.x + r.width - 2, r.y + 2);
      }
    }

    // Secret Belvedere Geometric Crest in origin-core
    if (screen.belvedereZone) {
      const bz = screen.belvedereZone;
      const bx = bz.x + bz.width / 2;
      const by = bz.y + bz.height / 2;
      const awake = awakenedDomains.has(bz.requiredDomain);
      const bCol = awake ? getDomainMeta(bz.requiredDomain).accentHex : 0x64748b;
      const bAlpha = reachedBelvedere ? 1 : awake ? 0.82 : 0.3;
      const spin = elapsed * (reachedBelvedere ? 1.6 : 0.6);

      wg.lineStyle(1.4, bCol, bAlpha);
      wg.strokeCircle(bx, by, 13);
      for (let i = 0; i < 4; i++) {
        const a = spin + (i * Math.PI) / 2;
        wg.lineBetween(
          bx + Math.cos(a) * 6,
          by + Math.sin(a) * 6,
          bx + Math.cos(a) * 18,
          by + Math.sin(a) * 18
        );
      }
      if (reachedBelvedere) {
        wg.fillStyle(CHALK_WHITE_HEX, 0.95);
        wg.fillCircle(bx, by, 3.5);
      }
    }

    // ---------------------------------------------------------
    // Active 3B Constructions & Axiom Waves
    // ---------------------------------------------------------
    const fg = this.fxGfx;
    fg.clear();

    for (const c of constructions) {
      const lifeRatio = Math.min(1, c.timer / 1.0);
      const col = getDomainMeta(c.domain).accentHex;
      const rx = c.x - c.width / 2;
      const ry = c.y - c.height / 2;

      fg.fillStyle(INK_BG_HEX, 0.9);
      fg.fillRect(rx, ry, c.width, c.height);
      fg.lineStyle(2.2, col, 0.95 * lifeRatio);
      fg.strokeRect(rx, ry, c.width, c.height);
      // Bold chalk '=' inside the Equality Construction
      fg.lineStyle(2, CHALK_WHITE_HEX, 0.95 * lifeRatio);
      fg.lineBetween(c.x - 14, c.y - 3, c.x + 14, c.y - 3);
      fg.lineBetween(c.x - 14, c.y + 3, c.x + 14, c.y + 3);

      // Visual tether beam joining linked enemies via '=' Construction (3B)
      if (c.kind === 'equality-link' && c.linkedIds.length >= 2) {
        const p0 = linkedAnchors.get(c.linkedIds[0]);
        const p1 = linkedAnchors.get(c.linkedIds[1]);
        if (p0 && p1) {
          fg.lineStyle(1.4, col, 0.65 * lifeRatio);
          this.drawDashedLine(fg, p0.x, p0.y, p1.x, p1.y, 5, 4);
        }
      }
    }

    for (const w of this.axiomWaves) {
      fg.lineStyle(3.2, w.colorHex, w.alpha * 0.92);
      fg.strokeCircle(w.x, w.y, w.radius);
      fg.lineStyle(1.4, CHALK_WHITE_HEX, w.alpha * 0.85);
      fg.strokeCircle(w.x, w.y, Math.max(2, w.radius - 12));
    }
  }
}
