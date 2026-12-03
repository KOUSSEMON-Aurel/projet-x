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

export interface LocalFlashBurst {
  x: number;
  y: number;
  timer: number;
  maxDuration: number;
  maxRadius: number;
  colorHex: number;
}

export interface AnnihilationBurst {
  x: number;
  y: number;
  timer: number;
  maxDuration: number;
  sprite: Phaser.GameObjects.Image;
  glow: Phaser.GameObjects.Image;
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
 * P1 — MinimalRenderer ("Encre, Craie & Focus")
 * - Atmospheric obsidian gradient backdrop (#0B0F1A -> #04060B)
 * - ZERO X-truss scaffolding, ZERO flat black fgFrameGfx side bars, ZERO harsh diagonals
 * - Smooth ADD radial glow sprites & stretched chalk ledge glow sprites (from ProceduralTextureFactory)
 * - Whisper-soft reactive combat grid (0.08..0.13 max pale white-gray, never a noisy yellow cage)
 * - Localized impact flash bursts + '= 0' Annihilation shockwaves + Boss Arena Lock barrier
 */
export class MinimalRenderer {
  private readonly scene: Phaser.Scene;
  private readonly hudCam: Phaser.Cameras.Scene2D.Camera;
  private readonly bgBackdrop: Phaser.GameObjects.Image;
  private readonly farParallaxGfx: Phaser.GameObjects.Graphics;
  private readonly midParallaxGfx: Phaser.GameObjects.Graphics;
  private readonly gridGfx: Phaser.GameObjects.Graphics;
  private readonly worldGfx: Phaser.GameObjects.Graphics;
  private readonly fxGfx: Phaser.GameObjects.Graphics;
  private readonly screenVeil: Phaser.GameObjects.Rectangle;

  private readonly ledgeGlows: Phaser.GameObjects.Image[] = [];
  private readonly pointGlows: Phaser.GameObjects.Image[] = [];

  private combatFocus = 0;
  private screenVeilAlpha = 0;
  private impacts: ImpactPulse[] = [];
  private localFlashes: LocalFlashBurst[] = [];
  private annihilations: AnnihilationBurst[] = [];
  private axiomWaves: AxiomWaveEffect[] = [];
  private readonly motes: ChalkMote[];

  constructor(scene: Phaser.Scene, hudCam: Phaser.Cameras.Scene2D.Camera) {
    this.scene = scene;
    this.hudCam = hudCam;

    // Atmospheric obsidian void backdrop anchored to camera (zoom 1.5 -> world size 640x360)
    this.bgBackdrop = scene.add
      .image(480, 270, 'bg-void-gradient')
      .setScrollFactor(0)
      .setScale(1 / 1.5)
      .setDepth(-20);

    this.farParallaxGfx = scene.add.graphics().setDepth(-14);
    this.midParallaxGfx = scene.add.graphics().setDepth(-10);
    this.gridGfx = scene.add.graphics().setDepth(-4);
    this.worldGfx = scene.add.graphics().setDepth(4);
    this.fxGfx = scene.add.graphics().setDepth(22);

    // Subtle capped (max 14% alpha) veil replacing brutal full-screen white strobe
    this.screenVeil = scene.add
      .rectangle(480, 270, 960, 540, CHALK_WHITE_HEX, 0)
      .setScrollFactor(0)
      .setDepth(40);

    this.motes = Array.from({ length: 28 }, (_, i) => ({
      x: (i * 103) % 880,
      y: (i * 59) % 360,
      speedY: 3.5 + (i % 4) * 1.8,
      driftPhase: i * 1.3,
      size: i % 3 === 0 ? 1.5 : 0.9
    }));

    // Reusable ADD glow sprite pools
    for (let i = 0; i < 16; i++) {
      const lg = scene.add
        .image(0, 0, 'chalk-edge-glow')
        .setBlendMode(Phaser.BlendModes.ADD)
        .setDepth(5)
        .setVisible(false);
      hudCam.ignore(lg);
      this.ledgeGlows.push(lg);
    }
    for (let i = 0; i < 18; i++) {
      const pg = scene.add
        .image(0, 0, 'radial-glow-gold')
        .setBlendMode(Phaser.BlendModes.ADD)
        .setDepth(6)
        .setVisible(false);
      hudCam.ignore(pg);
      this.pointGlows.push(pg);
    }

    hudCam.ignore([
      this.bgBackdrop,
      this.farParallaxGfx,
      this.midParallaxGfx,
      this.gridGfx,
      this.worldGfx,
      this.fxGfx,
      this.screenVeil
    ]);
  }

  getCombatFocus(): number {
    return this.combatFocus;
  }

  pushImpact(x: number, y: number, radius = 105): void {
    this.impacts.push({ x, y, timer: 0.45, maxDuration: 0.45, radius });
    if (this.impacts.length > 8) this.impacts.shift();
  }

  /** P0 — Localized crisp white/gold impact flash (max 12% subtle screen veil, zero aggressive strobe!) */
  pushLocalFlash(x: number, y: number, maxRadius = 72, colorHex = CHALK_WHITE_HEX, veil = 0.11): void {
    this.localFlashes.push({
      x,
      y,
      timer: 0.2,
      maxDuration: 0.2,
      maxRadius,
      colorHex
    });
    this.screenVeilAlpha = Math.max(this.screenVeilAlpha, Math.min(0.14, veil));
  }

  /** P2 — Visual Mathematical Annihilation (= 0): luminous serif '0' fusion burst + shockwave! */
  pushAnnihilationBurst(x: number, y: number): void {
    const glow = this.scene.add
      .image(x, y, 'radial-glow-gold')
      .setBlendMode(Phaser.BlendModes.ADD)
      .setScale(1.2)
      .setAlpha(0.75)
      .setDepth(23);
    const sprite = this.scene.add
      .image(x, y, 'glyph-0')
      .setScale(0.32)
      .setAlpha(1)
      .setDepth(24);
    this.hudCam.ignore([glow, sprite]);
    this.annihilations.push({
      x,
      y,
      timer: 0.55,
      maxDuration: 0.55,
      sprite,
      glow
    });
    this.pushLocalFlash(x, y, 128, 0xe6c67a, 0.13);
  }

  triggerAxiomWave(x: number, y: number, domain: CoreDomainId): void {
    this.axiomWaves.push({
      x,
      y,
      radius: 12,
      maxRadius: 820,
      alpha: 1,
      colorHex: getDomainMeta(domain).accentHex
    });
    this.screenVeilAlpha = 0.14;
  }

  clearDynamicSprites(): void {
    for (const a of this.annihilations) {
      a.sprite.destroy();
      a.glow.destroy();
    }
    this.annihilations = [];
  }

  stepEffects(inCombat: boolean, dt: number): void {
    const safeDt = Math.min(Math.max(dt, 0), 0.05);
    const target = inCombat ? 1 : 0;
    const rate = inCombat ? 3.0 : 1.0;
    if (this.combatFocus < target) {
      this.combatFocus = Math.min(target, this.combatFocus + rate * safeDt);
    } else if (this.combatFocus > target) {
      this.combatFocus = Math.max(target, this.combatFocus - rate * safeDt);
    }

    if (this.screenVeilAlpha > 0) {
      this.screenVeilAlpha = Math.max(0, this.screenVeilAlpha - safeDt * 1.4);
      this.screenVeil.setFillStyle(CHALK_WHITE_HEX, this.screenVeilAlpha);
    }

    for (const m of this.motes) {
      m.y -= m.speedY * safeDt;
      if (m.y < -10) m.y = 365;
    }

    for (let i = this.impacts.length - 1; i >= 0; i--) {
      this.impacts[i].timer -= safeDt;
      if (this.impacts[i].timer <= 0) this.impacts.splice(i, 1);
    }

    for (let i = this.localFlashes.length - 1; i >= 0; i--) {
      this.localFlashes[i].timer -= safeDt;
      if (this.localFlashes[i].timer <= 0) this.localFlashes.splice(i, 1);
    }

    for (let i = this.annihilations.length - 1; i >= 0; i--) {
      const a = this.annihilations[i];
      a.timer -= safeDt;
      const t = Math.max(0, a.timer / a.maxDuration);
      const prog = 1 - t;
      a.sprite.setScale(0.28 + prog * 0.24).setAlpha(t);
      a.glow.setScale(0.8 + prog * 1.4).setAlpha(t * 0.65);
      if (a.timer <= 0) {
        a.sprite.destroy();
        a.glow.destroy();
        this.annihilations.splice(i, 1);
      }
    }

    for (let i = this.axiomWaves.length - 1; i >= 0; i--) {
      const w = this.axiomWaves[i];
      w.radius += 460 * safeDt;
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
    linkedAnchors: ReadonlyMap<string, Vec2> = new Map(),
    impulseWaves: ImpulseWave[] = [],
    arenaLockedEast = false
  ): void {
    const meta = getDomainMeta(screen.domain);
    const accent = meta.accentHex;
    const focusDim = 1 - 0.5 * this.combatFocus; // Smooth -50% background dim in combat (1C)

    let ledgeIdx = 0;
    let pointIdx = 0;
    const placeLedgeGlow = (cx: number, y: number, w: number, alpha = 0.55): void => {
      if (ledgeIdx >= this.ledgeGlows.length) return;
      const sp = this.ledgeGlows[ledgeIdx++];
      sp.setPosition(cx, y).setDisplaySize(w + 10, 12).setAlpha(alpha).setVisible(true);
    };
    const placePointGlow = (
      x: number,
      y: number,
      size: number,
      texKey: 'radial-glow-white' | 'radial-glow-gold' | 'radial-glow-cyan',
      alpha: number
    ): void => {
      if (pointIdx >= this.pointGlows.length) return;
      const sp = this.pointGlows[pointIdx++];
      sp.setTexture(texKey).setPosition(x, y).setDisplaySize(size, size).setAlpha(alpha).setVisible(true);
    };

    // =========================================================
    // PLANE 1A — Far Subtle Astrolabes & Motes (proper parallax!)
    // =========================================================
    const fg0 = this.farParallaxGfx;
    fg0.clear();

    const farAlpha = 0.08 * focusDim;
    // Proper parallax: background lags smoothly behind camera scroll
    const farCenterX = screen.width * 0.48 + cameraScrollX * 0.14;
    const farCenterY = screen.height * 0.44;

    fg0.lineStyle(1, CHALK_WHITE_HEX, farAlpha);
    fg0.strokeCircle(farCenterX, farCenterY, 210);
    fg0.lineStyle(0.8, CHALK_WHITE_HEX, farAlpha * 0.7);
    fg0.strokeCircle(farCenterX, farCenterY, 285);

    // P0 Fix: positive JS modulo for ambient chalk dust motes!
    for (const m of this.motes) {
      const rawX = m.x + Math.sin(elapsed * 0.75 + m.driftPhase) * 8;
      const mx = ((rawX % screen.width) + screen.width) % screen.width;
      fg0.fillStyle(m.size > 1.2 ? accent : CHALK_WHITE_HEX, 0.2 * focusDim);
      fg0.fillCircle(mx, m.y, m.size);
    }

    // =========================================================
    // PLANE 1B — Mid Monumental Domain Silhouettes (12-16%)
    // =========================================================
    const pg = this.midParallaxGfx;
    pg.clear();

    const midAlpha = 0.155 * focusDim;
    const cx = screen.width * 0.48 + cameraScrollX * 0.08;
    const cy = screen.height * 0.45;

    if (screen.hasOriginSealCore) {
      // Monumental Origin Core (concentric compass + 4 seals)
      pg.lineStyle(1.5, CHALK_WHITE_HEX, midAlpha * 1.15);
      pg.strokeCircle(cx, cy, 124);
      pg.lineStyle(1, CHALK_WHITE_HEX, midAlpha * 0.8);
      pg.strokeCircle(cx, cy, 92);
      pg.strokeCircle(cx, cy, 46);

      pg.beginPath();
      pg.moveTo(cx, cy - 124);
      pg.lineTo(cx + 124, cy);
      pg.lineTo(cx, cy + 124);
      pg.lineTo(cx - 124, cy);
      pg.closePath();
      pg.strokePath();

      pg.lineBetween(0, cy, screen.width, cy);
      pg.lineBetween(cx, 12, cx, screen.height - 54);

      if (awakenedDomains.has('algebra')) {
        pg.lineStyle(2, getDomainMeta('algebra').accentHex, 0.44);
        pg.lineBetween(0, cy, cx - 92, cy);
      }

      const rot = elapsed * 0.12;
      pg.lineStyle(1, CHALK_WHITE_HEX, midAlpha * 0.85);
      for (let i = 0; i < 12; i++) {
        const a = rot + (i * Math.PI) / 6;
        pg.lineBetween(
          cx + Math.cos(a) * 92,
          cy + Math.sin(a) * 92,
          cx + Math.cos(a) * (i % 3 === 0 ? 112 : 102),
          cy + Math.sin(a) * (i % 3 === 0 ? 112 : 102)
        );
      }

      const sealCoords: Array<{ domain: CoreDomainId; sx: number; sy: number }> = [
        { domain: FOUNDER_DOMAINS[0], sx: cx - 92, sy: cy },
        { domain: FOUNDER_DOMAINS[1], sx: cx + 92, sy: cy },
        { domain: FOUNDER_DOMAINS[2], sx: cx, sy: cy + 92 },
        { domain: FOUNDER_DOMAINS[3], sx: cx, sy: cy - 92 }
      ];
      for (const s of sealCoords) {
        const lit = awakenedDomains.has(s.domain);
        const sColor = lit ? getDomainMeta(s.domain).accentHex : CHALK_WHITE_HEX;
        if (lit) {
          placePointGlow(s.sx, s.sy, 54, 'radial-glow-gold', 0.55);
        }
        pg.beginPath();
        pg.moveTo(s.sx, s.sy - 12);
        pg.lineTo(s.sx + 9, s.sy);
        pg.lineTo(s.sx, s.sy + 12);
        pg.lineTo(s.sx - 9, s.sy);
        pg.closePath();
        if (lit) {
          pg.fillStyle(sColor, 0.3);
          pg.fillPath();
        }
        pg.lineStyle(lit ? 2 : 1.1, sColor, lit ? 0.96 : midAlpha * 1.45);
        pg.strokePath();
      }
    } else if (screen.domain === 'algebra') {
      // Elegant monumental Algebra balance & subtle [  ] sanctuary frames
      const sway = Math.sin(elapsed * 0.48) * 0.04;
      pg.lineStyle(1.3, accent, midAlpha * 1.05);
      pg.lineBetween(cx, 16, cx, screen.height - 62);
      pg.lineStyle(1, accent, midAlpha * 0.85);
      pg.strokeCircle(cx, 94, 44);

      const beamHalf = 205;
      const bx0 = cx - Math.cos(sway) * beamHalf;
      const by0 = 94 - Math.sin(sway) * beamHalf;
      const bx1 = cx + Math.cos(sway) * beamHalf;
      const by1 = 94 + Math.sin(sway) * beamHalf;
      pg.lineBetween(bx0, by0, bx1, by1);

      pg.lineStyle(0.95, accent, midAlpha * 0.8);
      for (const [px, py] of [
        [bx0, by0],
        [bx1, by1]
      ]) {
        pg.lineBetween(px, py, px - 30, py + 76);
        pg.lineBetween(px, py, px + 30, py + 76);
        pg.lineBetween(px - 36, py + 76, px + 36, py + 76);
        pg.strokeCircle(px, py, 3.5);
      }

      // Soft central ambient glow at balance pivot
      placePointGlow(cx, 94, 96, 'radial-glow-gold', 0.14 * focusDim);
    }

    // =========================================================
    // LAYER 2 — Whisper-Soft Reactive Combat Grid (P1: max 0.08..0.13 pale white-gray!)
    // =========================================================
    const gg = this.gridGfx;
    gg.clear();
    const gridStrength = Math.max(this.combatFocus, this.impacts.length > 0 ? 0.4 : 0);
    if (gridStrength > 0.02) {
      const spacing = 28;
      const gridColor = 0xcbd5e1; // Soft cool chalk gray — NEVER bright noisy yellow!
      const sources: Array<{ x: number; y: number; r: number; a: number }> = [
        { x: playerPos.x, y: playerPos.y, r: 104, a: 0.095 * this.combatFocus }
      ];
      for (const imp of this.impacts) {
        const t = imp.timer / imp.maxDuration;
        sources.push({ x: imp.x, y: imp.y, r: imp.radius, a: 0.13 * t });
      }

      for (const src of sources) {
        if (src.a <= 0.008) continue;
        const xMin = Math.max(0, Math.floor((src.x - src.r) / spacing) * spacing);
        const xMax = Math.min(screen.width, Math.ceil((src.x + src.r) / spacing) * spacing);
        const yMin = Math.max(0, Math.floor((src.y - src.r) / spacing) * spacing);
        const yMax = Math.min(screen.height, Math.ceil((src.y + src.r) / spacing) * spacing);

        for (let x = xMin; x <= xMax; x += spacing) {
          const dx = Math.abs(x - src.x);
          const falloff = Math.max(0, 1 - dx / src.r);
          if (falloff <= 0.04) continue;
          const halfSpan = Math.sqrt(Math.max(0, src.r * src.r - dx * dx));
          gg.lineStyle(1, gridColor, src.a * falloff);
          gg.lineBetween(x, Math.max(0, src.y - halfSpan), x, Math.min(screen.height, src.y + halfSpan));
        }
        for (let y = yMin; y <= yMax; y += spacing) {
          const dy = Math.abs(y - src.y);
          const falloff = Math.max(0, 1 - dy / src.r);
          if (falloff <= 0.04) continue;
          const halfSpan = Math.sqrt(Math.max(0, src.r * src.r - dy * dy));
          gg.lineStyle(1, gridColor, src.a * falloff);
          gg.lineBetween(Math.max(0, src.x - halfSpan), y, Math.min(screen.width, src.x + halfSpan), y);
        }
      }
    }

    // =========================================================
    // LAYER 3 — Clean Minimalist Chalk Platforms & Curves (ZERO X-truss!)
    // =========================================================
    const wg = this.worldGfx;
    wg.clear();

    for (const r of screen.platforms) {
      // Vertical gradient fill fading smoothly into the obsidian void below (no heavy closed box!)
      wg.fillGradientStyle(0x03050a, 0x03050a, 0x07090f, 0x07090f, 0.96, 0.96, 0.22, 0.22);
      wg.fillRect(r.x, r.y, r.width, r.height);

      // Subtle diagonal chalk hatching only on deep solid floors
      if (r.height >= 28) {
        wg.lineStyle(1, CHALK_WHITE_HEX, 0.055);
        for (let hx = r.x + 18; hx < r.x + r.width + r.height; hx += 22) {
          const x0 = Math.min(r.x + r.width, hx);
          const y0 = r.y + Math.max(0, hx - (r.x + r.width));
          const x1 = Math.max(r.x, hx - r.height);
          const y1 = Math.min(r.y + r.height, r.y + (hx - x1));
          wg.lineBetween(x0, y0, x1, y1);
        }
      }

      // Open minimal side contours (only partial descent on tall slabs; crisp slim underline on ledges)
      wg.lineStyle(1, CHALK_WHITE_HEX, 0.34);
      const sideDrop = r.height <= 16 ? r.height : Math.min(r.height, 44);
      wg.lineBetween(r.x, r.y, r.x, r.y + sideDrop);
      wg.lineBetween(r.x + r.width, r.y, r.x + r.width, r.y + sideDrop);
      if (r.height <= 16) {
        wg.lineStyle(0.9, CHALK_WHITE_HEX, 0.24);
        wg.lineBetween(r.x, r.y + r.height, r.x + r.width, r.y + r.height);
      }

      // Ultra-crisp chalk top ledge + soft ADD chalk-edge-glow sprite!
      wg.lineStyle(2, CHALK_WHITE_HEX, 0.98);
      wg.lineBetween(r.x, r.y, r.x + r.width, r.y);
      placeLedgeGlow(r.x + r.width / 2, r.y, r.width, 0.42);

      // Restrained ruler graduation ticks ONLY on major slabs (width >= 96)
      if (r.width >= 96) {
        wg.lineStyle(1, CHALK_WHITE_HEX, 0.32);
        for (let tx = r.x + 32; tx < r.x + r.width - 16; tx += 32) {
          const tickLen = (tx - r.x) % 96 === 0 ? 6 : 3;
          wg.lineBetween(tx, r.y, tx, r.y + tickLen);
        }
      }
    }

    // Surfable Mathematical Curves (clean luminous chalk arcs!)
    for (const cSpec of screen.curves ?? []) {
      const segs = buildCurveSegments(cSpec);
      wg.lineStyle(2.1, CHALK_WHITE_HEX, 0.96);
      for (const s of segs) wg.lineBetween(s.p0.x, s.p0.y, s.p1.x, s.p1.y);
      wg.lineStyle(1, accent, 0.42);
      for (let i = 2; i < segs.length; i += 4) {
        const p = segs[i].p0;
        wg.lineBetween(p.x, p.y, p.x, p.y + 4);
      }
    }

    // Seamless Open Edge Horizon Chevrons (zero portals!)
    for (const edge of screen.edges) {
      if (edge.edge === 'east' && arenaLockedEast) continue;
      const pulse = 0.28 + Math.sin(elapsed * 2.6) * 0.12;
      wg.lineStyle(1.3, accent, pulse);
      const midY = ((edge.minCoord ?? 180) + (edge.maxCoord ?? 290)) * 0.5;
      if (edge.edge === 'west') {
        wg.lineBetween(14, midY - 11, 6, midY);
        wg.lineBetween(6, midY, 14, midY + 11);
      } else if (edge.edge === 'east') {
        wg.lineBetween(screen.width - 14, midY - 11, screen.width - 6, midY);
        wg.lineBetween(screen.width - 6, midY, screen.width - 14, midY + 11);
      }
    }

    // P2 — Boss Arena East Lock Barrier (shimmering gold seal while boss is alive!)
    if (arenaLockedEast) {
      const bx = screen.width - 8;
      const pulse = 0.72 + Math.sin(elapsed * 6) * 0.2;
      wg.lineStyle(2, accent, pulse);
      wg.lineBetween(bx, 150, bx, 292);
      wg.lineStyle(1, CHALK_WHITE_HEX, 0.75);
      this.drawDashedLine(wg, bx - 4, 156, bx - 4, 288, 6, 6);
      placePointGlow(bx, 224, 58, 'radial-glow-gold', 0.42);
    }

    // 5A / 5C Equality Pair Mechanisms (=) with clean pedestal stem & P3 energetic pulse!
    for (const m of mechanisms) {
      const [rA, rB] = mechanismToRects(m);
      const ax = rA.x + rA.width / 2;
      const ay = rA.y + rA.height / 2;
      const bx = rB.x + rB.width / 2;
      const by = rB.y + rB.height / 2;
      const midX = (ax + bx) / 2;
      const midY = (ay + by) / 2;
      const pulsing = m.pulseTimer > 0;
      const glow = pulsing ? 1 : 0.78;
      const eqColor = m.mode === 'equal' ? accent : CHALK_WHITE_HEX;

      // Delicate vertical guide rails
      wg.lineStyle(1, CHALK_WHITE_HEX, 0.14);
      wg.lineBetween(ax, m.spec.platformA.baseY - m.spec.travelY - 6, ax, m.spec.platformA.baseY + m.spec.travelY + 16);
      wg.lineBetween(bx, m.spec.platformB.baseY - m.spec.travelY - 6, bx, m.spec.platformB.baseY + m.spec.travelY + 16);

      // P0 Fix: clean vertical pedestal stem descending cleanly to support pillar below midX
      wg.lineStyle(1.2, accent, 0.42);
      wg.lineBetween(midX, midY + 14, midX, midY + 28);

      // P3 Expressive luminous balance beam linking platform A <-> '=' <-> platform B!
      wg.lineStyle(pulsing ? 2.0 : 1.15, accent, pulsing ? 0.85 : 0.36);
      if (pulsing) {
        wg.lineBetween(ax, ay, bx, by);
      } else {
        this.drawDashedLine(wg, ax, ay, bx, by, 5, 4);
      }

      // Soft radial ADD glow behind '=' medallion (zero hard circle stroke!)
      placePointGlow(midX, midY, pulsing ? 64 : 46, 'radial-glow-gold', pulsing ? 0.52 : 0.28);

      wg.fillStyle(INK_BG_HEX, 0.96);
      wg.fillCircle(midX, midY, 14);
      wg.lineStyle(1.4, accent, 0.88);
      wg.strokeCircle(midX, midY, 14);

      const barW = 14 + m.pulseTimer * 5;
      wg.lineStyle(2.2, eqColor, glow);
      wg.lineBetween(midX - barW / 2, midY - 3.4, midX + barW / 2, midY - 3.4);
      wg.lineBetween(midX - barW / 2, midY + 3.4, midX + barW / 2, midY + 3.4);

      if (m.mode === 'inverted') {
        wg.lineStyle(1.1, accent, 0.72);
        wg.lineBetween(midX - 19, midY + 5, midX - 19, midY - 5);
        wg.lineBetween(midX - 21.5, midY - 2, midX - 19, midY - 5);
        wg.lineBetween(midX - 16.5, midY - 2, midX - 19, midY - 5);
        wg.lineBetween(midX + 19, midY - 5, midX + 19, midY + 5);
        wg.lineBetween(midX + 16.5, midY + 2, midX + 19, midY + 5);
        wg.lineBetween(midX + 21.5, midY + 2, midX + 19, midY + 5);
      }

      for (const r of [rA, rB]) {
        wg.fillStyle(0x04060c, 0.96);
        wg.fillRect(r.x, r.y, r.width, r.height);
        wg.lineStyle(1.6, accent, 0.92);
        wg.strokeRect(r.x, r.y, r.width, r.height);
        wg.lineStyle(2, CHALK_WHITE_HEX, 0.95);
        wg.lineBetween(r.x, r.y, r.x + r.width, r.y);
      }
    }

    // Calm Property Emitters (alg-03)
    for (const em of screen.emitters ?? []) {
      const pulse = 0.72 + Math.sin(elapsed * 4) * 0.24;
      placePointGlow(em.x, em.y, 44, 'radial-glow-gold', 0.32 * pulse);
      wg.lineStyle(1.5, accent, pulse);
      wg.beginPath();
      wg.moveTo(em.x, em.y - 11);
      wg.lineTo(em.x + 10, em.y);
      wg.lineTo(em.x, em.y + 11);
      wg.lineTo(em.x - 10, em.y);
      wg.closePath();
      wg.strokePath();
      wg.lineStyle(2, CHALK_WHITE_HEX, 1);
      wg.lineBetween(em.x - 4.2, em.y, em.x + 4.2, em.y);
    }

    // 6B Superposition Nodes: dashed gray when dormant -> solid luminous accent when awakened!
    for (const node of screen.superpositionNodes ?? []) {
      if (!node.rect) continue;
      const r = node.rect;
      const awake = awakenedDomains.has(node.requiredDomain);
      const nodeAccent = getDomainMeta(node.requiredDomain).accentHex;

      if (!awake) {
        wg.lineStyle(1.3, 0x64748b, 0.56);
        this.drawDashedRect(wg, r.x, r.y, r.width, r.height);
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
        wg.fillStyle(INK_BG_HEX, 0.96);
        wg.fillRect(r.x, r.y, r.width, r.height);
        wg.lineStyle(1.8, nodeAccent, 0.96);
        wg.strokeRect(r.x, r.y, r.width, r.height);
        placeLedgeGlow(r.x + r.width / 2, r.y, r.width, 0.45);
      }
    }

    // Secret Belvedere Observatory Crest in origin-core (now comfortably inside right edge!)
    if (screen.belvedereZone) {
      const bz = screen.belvedereZone;
      const bx = bz.x + bz.width / 2;
      const by = bz.y + bz.height / 2;
      const awake = awakenedDomains.has(bz.requiredDomain);
      const bCol = awake ? getDomainMeta(bz.requiredDomain).accentHex : 0x64748b;
      const bAlpha = reachedBelvedere ? 1 : awake ? 0.9 : 0.42;
      const spin = elapsed * (reachedBelvedere ? 1.8 : 0.65);

      if (awake) {
        placePointGlow(bx, by, 58, 'radial-glow-gold', 0.44);
      }
      wg.lineStyle(1.5, bCol, bAlpha);
      wg.strokeCircle(bx, by, 14);
      for (let i = 0; i < 4; i++) {
        const a = spin + (i * Math.PI) / 2;
        wg.lineBetween(
          bx + Math.cos(a) * 6,
          by + Math.sin(a) * 6,
          bx + Math.cos(a) * 19,
          by + Math.sin(a) * 19
        );
      }
    }

    // =========================================================
    // Active 3B Constructions, 3C ImpulseWaves, Local Flashes & Axiom Waves
    // =========================================================
    const fg = this.fxGfx;
    fg.clear();

    for (const c of constructions) {
      const lifeRatio = Math.min(1, c.timer / 1.0);
      const col = getDomainMeta(c.domain).accentHex;
      const curW = c.width * c.spawnProgress;
      const rx = c.x - curW / 2;
      const ry = c.y - c.height / 2;

      placePointGlow(c.x, c.y, 70, 'radial-glow-gold', 0.34 * lifeRatio);
      fg.fillStyle(INK_BG_HEX, 0.95);
      fg.fillRect(rx, ry, curW, c.height);
      fg.lineStyle(1.8, col, 0.98 * lifeRatio);
      fg.strokeRect(rx, ry, curW, c.height);

      const eqSpan = Math.min(18, curW * 0.35);
      fg.lineStyle(2.1, CHALK_WHITE_HEX, 0.98 * lifeRatio);
      fg.lineBetween(c.x - eqSpan, c.y - 2.8, c.x + eqSpan, c.y - 2.8);
      fg.lineBetween(c.x - eqSpan, c.y + 2.8, c.x + eqSpan, c.y + 2.8);

      if (c.kind === 'equality-link' && c.linkedIds.length >= 2) {
        const p0 = linkedAnchors.get(c.linkedIds[0]);
        const p1 = linkedAnchors.get(c.linkedIds[1]);
        if (p0 && p1) {
          fg.lineStyle(1.4, col, 0.72 * lifeRatio);
          this.drawDashedLine(fg, p0.x, p0.y, p1.x, p1.y, 6, 4);
        }
      }
    }

    // Physical 3C Impulse Waves
    for (const w of impulseWaves) {
      const t = Math.max(0, w.life / w.maxLife);
      const col = getDomainMeta(w.domain).accentHex;
      const ang = Math.atan2(w.vy, w.vx);
      const cos = Math.cos(ang);
      const sin = Math.sin(ang);
      const px = -sin;
      const py = cos;

      placePointGlow(w.x, w.y, 44, 'radial-glow-gold', 0.46 * t);
      fg.lineStyle(2, CHALK_WHITE_HEX, t);
      fg.beginPath();
      fg.arc(w.x, w.y, w.radius, ang - 1.1, ang + 1.1, false);
      fg.strokePath();

      fg.lineStyle(1.2, col, t * 0.8);
      fg.lineBetween(w.x - cos * 16 + px * 7, w.y - sin * 16 + py * 7, w.x + px * 7, w.y + py * 7);
      fg.lineBetween(w.x - cos * 16 - px * 7, w.y - sin * 16 - py * 7, w.x - px * 7, w.y - py * 7);

      const sym = PROPERTY_METADATA[w.property].symbol;
      fg.lineStyle(2.2, col, t);
      if (sym === '−') {
        fg.lineBetween(w.x - 5, w.y, w.x + 5, w.y);
      } else {
        fg.lineBetween(w.x - 5, w.y - 2, w.x + 5, w.y - 2);
        fg.lineBetween(w.x - 5, w.y + 2, w.x + 5, w.y + 2);
      }
    }

    // P0 — Localized Impact Flash rings
    for (const fl of this.localFlashes) {
      const t = Math.max(0, fl.timer / fl.maxDuration);
      const r = fl.maxRadius * (1 - t * 0.75);
      fg.lineStyle(2.2, fl.colorHex, t * 0.9);
      fg.strokeCircle(fl.x, fl.y, r);
      fg.lineStyle(1, CHALK_WHITE_HEX, t * 0.6);
      fg.strokeCircle(fl.x, fl.y, r * 0.55);
    }

    // Axiom Wave rings
    for (const w of this.axiomWaves) {
      fg.lineStyle(2.6, w.colorHex, w.alpha * 0.92);
      fg.strokeCircle(w.x, w.y, w.radius);
      fg.lineStyle(1.2, CHALK_WHITE_HEX, w.alpha * 0.85);
      fg.strokeCircle(w.x, w.y, Math.max(2, w.radius - 12));
    }

    // Hide unused pooled glow sprites
    for (let i = ledgeIdx; i < this.ledgeGlows.length; i++) this.ledgeGlows[i].setVisible(false);
    for (let i = pointIdx; i < this.pointGlows.length; i++) this.pointGlows[i].setVisible(false);
  }
}
