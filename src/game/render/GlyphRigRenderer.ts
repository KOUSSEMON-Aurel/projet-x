import Phaser from 'phaser';
import {
  CHALK_WHITE_HEX,
  getDomainMeta,
  INK_BG_HEX
} from '../../core/domains/DomainTypes';
import {
  isRigBoss,
  type GlyphRigEntity,
  type RigProjectile
} from '../../core/rig/GlyphRig';

/**
 * P1 + P2 — Pure Procedural + 3x Mathematical Serif GlyphRig Renderer
 * - ZERO stick-letters (uses 3x STIX/Georgia serif textures from ProceduralTextureFactory)
 * - ZERO chunky fake-glow lines (uses true ADD radial-glow sprites)
 * - Monumental L'Équation Souveraine (~108px central '=', sculptural faceted 72x48px [+x]/[−a] modules,
 *   active detachable crown satellite, clean phase-2 transposition)
 * - Hitstop micro-shake (±2.2px) on struck entities
 */
export class GlyphRigRenderer {
  private readonly gfx: Phaser.GameObjects.Graphics;

  private readonly glyphPool: Phaser.GameObjects.Image[] = [];
  private readonly glowPool: Phaser.GameObjects.Image[] = [];

  constructor(scene: Phaser.Scene, hudCam: Phaser.Cameras.Scene2D.Camera) {
    this.gfx = scene.add.graphics().setDepth(15);
    hudCam.ignore(this.gfx);

    for (let i = 0; i < 28; i++) {
      const sp = scene.add.image(0, 0, 'glyph-x').setDepth(17).setVisible(false);
      hudCam.ignore(sp);
      this.glyphPool.push(sp);
    }
    for (let i = 0; i < 24; i++) {
      const gl = scene.add
        .image(0, 0, 'radial-glow-gold')
        .setBlendMode(Phaser.BlendModes.ADD)
        .setDepth(14)
        .setVisible(false);
      hudCam.ignore(gl);
      this.glowPool.push(gl);
    }
  }

  clearLabels(): void {
    for (const sp of this.glyphPool) sp.setVisible(false);
    for (const gl of this.glowPool) gl.setVisible(false);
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

  /** Draws a sculptural chamfered obsidian-and-chalk architectural module (ref_4c minimalist!) */
  private drawSculptedFacetFrame(
    g: Phaser.GameObjects.Graphics,
    cx: number,
    cy: number,
    halfW: number,
    halfH: number,
    chamfer: number,
    borderCol: number,
    accentCol: number,
    flash: boolean
  ): void {
    g.fillStyle(0x04060c, 0.96);
    g.beginPath();
    g.moveTo(cx - halfW + chamfer, cy - halfH);
    g.lineTo(cx + halfW - chamfer, cy - halfH);
    g.lineTo(cx + halfW, cy - halfH + chamfer);
    g.lineTo(cx + halfW, cy + halfH - chamfer);
    g.lineTo(cx + halfW - chamfer, cy + halfH);
    g.lineTo(cx - halfW + chamfer, cy + halfH);
    g.lineTo(cx - halfW, cy + halfH - chamfer);
    g.lineTo(cx - halfW, cy - halfH + chamfer);
    g.closePath();
    g.fillPath();

    g.lineStyle(flash ? 2.4 : 1.5, flash ? 0xffffff : borderCol, 0.94);
    g.strokePath();

    // Inner delicate architectural bevel hairline
    const ihw = halfW - 4;
    const ihh = halfH - 4;
    g.lineStyle(0.9, accentCol, 0.35);
    g.lineBetween(cx - ihw + chamfer, cy - ihh, cx + ihw - chamfer, cy - ihh);
    g.lineBetween(cx - ihw + chamfer, cy + ihh, cx + ihw - chamfer, cy + ihh);
  }

  /** Draws a clean solid tilted chalk bar (no blurry thick fake-glow bands!) */
  private drawTiltedBar(
    g: Phaser.GameObjects.Graphics,
    cx: number,
    cy: number,
    halfLen: number,
    halfThick: number,
    angle: number,
    fillCol: number,
    rimCol: number
  ): void {
    const cos = Math.cos(angle);
    const sin = Math.sin(angle);
    const dx = cos * halfLen;
    const dy = sin * halfLen;
    const nx = -sin * halfThick;
    const ny = cos * halfThick;

    g.fillStyle(fillCol, 0.98);
    g.beginPath();
    g.moveTo(cx - dx + nx, cy - dy + ny);
    g.lineTo(cx + dx + nx, cy + dy + ny);
    g.lineTo(cx + dx - nx, cy + dy - ny);
    g.lineTo(cx - dx - nx, cy - dy - ny);
    g.closePath();
    g.fillPath();

    g.lineStyle(1.1, rimCol, 0.8);
    g.strokePath();
  }

  render(
    rigs: GlyphRigEntity[],
    projectiles: RigProjectile[],
    elapsed: number,
    hitstopShakeIds: ReadonlySet<string> = new Set()
  ): void {
    const g = this.gfx;
    g.clear();

    let glyphIdx = 0;
    let glowIdx = 0;

    const placeGlyph = (
      texKey: string,
      x: number,
      y: number,
      scaleX: number,
      scaleY: number,
      rotation = 0,
      tint?: number,
      alpha = 1
    ): void => {
      if (glyphIdx >= this.glyphPool.length) return;
      const sp = this.glyphPool[glyphIdx++];
      sp.setTexture(texKey)
        .setPosition(x, y)
        .setScale(scaleX, scaleY)
        .setRotation(rotation)
        .setAlpha(alpha)
        .setVisible(true);
      if (tint !== undefined) sp.setTint(tint);
      else sp.clearTint();
    };

    const placeGlow = (
      texKey: 'radial-glow-white' | 'radial-glow-gold' | 'radial-glow-cyan',
      x: number,
      y: number,
      w: number,
      h: number,
      alpha: number
    ): void => {
      if (glowIdx >= this.glowPool.length) return;
      const gl = this.glowPool[glowIdx++];
      gl.setTexture(texKey)
        .setPosition(x, y)
        .setDisplaySize(w, h)
        .setAlpha(alpha)
        .setVisible(true);
    };

    for (const rig of rigs) {
      if (!rig.alive) continue;
      const accent = getDomainMeta(rig.domain).accentHex;
      const flash = rig.flashTimer > 0;
      const boss = isRigBoss(rig.archetype);

      // P0 — Hitstop ±2.2px micro-shake on struck entity!
      const shake = hitstopShakeIds.has(rig.id);
      const jx = shake ? (Math.random() - 0.5) * 4.4 : 0;
      const jy = shake ? (Math.random() - 0.5) * 4.4 : 0;
      const rx = rig.x + jx;
      const ry = rig.y + jy;

      // 1. 5B Dashed Geometric Telegraph (0.45s crisp visual warning)
      if (rig.telegraph) {
        const tl = rig.telegraph;
        const alpha = 0.38 + tl.progress * 0.62;
        const col = tl.progress > 0.78 ? CHALK_WHITE_HEX : accent;
        g.lineStyle(1.4, col, alpha);

        if (tl.kind === 'line' || tl.kind === 'wave') {
          this.drawDashedLine(g, tl.x0, tl.y0, tl.x1, tl.y1, 7, 5);
          const targetR = 6 + (1 - tl.progress) * 9;
          g.strokeCircle(tl.x1, tl.y1, targetR);
        } else if (tl.kind === 'column') {
          this.drawDashedLine(g, tl.x0 - 16, tl.y0, tl.x1 - 16, tl.y1, 6, 4);
          this.drawDashedLine(g, tl.x0 + 16, tl.y0, tl.x1 + 16, tl.y1, 6, 4);
          g.lineStyle(1.5, CHALK_WHITE_HEX, alpha * 0.9);
          g.lineBetween(tl.x0 - 24, tl.y1, tl.x0 + 24, tl.y1);
        } else if (tl.kind === 'transpose-arc') {
          const midX = (tl.x0 + tl.x1) / 2;
          const midY = tl.y0;
          const rad = Math.abs(tl.x1 - tl.x0) / 2;
          const segs = 24;
          for (let i = 0; i < segs; i += 2) {
            const a0 = Math.PI + (i / segs) * Math.PI;
            const a1 = Math.PI + ((i + 1) / segs) * Math.PI;
            g.lineBetween(
              midX + Math.cos(a0) * rad,
              midY + Math.sin(a0) * rad * 0.76,
              midX + Math.cos(a1) * rad,
              midY + Math.sin(a1) * rad * 0.76
            );
          }
        }
      }

      // 2. Boss 4C Monumental Architecture around Central '='
      if (boss) {
        const left = rig.parts.find((p) => p.id === 'term-left');
        const right = rig.parts.find((p) => p.id === 'term-right');
        const core = rig.parts.find((p) => p.id === 'eq-core');
        const aux = rig.parts.find((p) => p.id === 'term-aux');

        if (left && right && core) {
          const cx = rx + core.x;
          const cy = ry + core.y;

          // Subtle orbital astrolabe discs framing the monumental '='
          g.lineStyle(1, CHALK_WHITE_HEX, 0.14);
          g.strokeCircle(cx, cy, 48);
          g.lineStyle(1, accent, 0.22);
          g.strokeCircle(cx, cy, 88);

          // Delicate vertical equilibrium plumb + balance needle
          g.lineStyle(1, CHALK_WHITE_HEX, 0.22);
          this.drawDashedLine(g, cx, cy - 92, cx, cy + 72, 4, 5);

          // Taut balance tethers linking '=' fulcrum to sculptural left & right modules
          g.lineStyle(1.3, flash ? CHALK_WHITE_HEX : accent, 0.48);
          g.lineBetween(rx + left.x + 36, ry + left.y, cx - 54, cy);
          g.lineBetween(cx + 54, cy, rx + right.x - 36, ry + right.y);

          if (aux && !aux.detached) {
            g.lineStyle(1, accent, 0.34);
            g.lineBetween(cx, cy - 34, rx + aux.x, ry + aux.y + 14);
          }
        }
      }

      // 3. Render every GlyphPart with crisp 3x math typography & smooth ADD glows
      for (const part of rig.parts) {
        const wx = rx + part.x;
        const wy = ry + part.y;
        const sx = part.scaleX;
        const sy = part.scaleY;

        if (part.id === 'eq-core') {
          // Monumental central '=' (~108px wide!) with soft ADD Pale Gold halo & sharp faceted bars!
          placeGlow('radial-glow-gold', wx, wy, 148, 96, flash ? 0.65 : 0.32);

          const halfLen = 54 * sx;
          const gap = 11 * sy;
          const cos = Math.cos(part.rotation);
          const sin = Math.sin(part.rotation);

          // Equilibrium fulcrum disc + live balance needle
          g.fillStyle(INK_BG_HEX, 0.94);
          g.fillCircle(wx, wy, 30);
          g.lineStyle(1.3, accent, 0.65);
          g.strokeCircle(wx, wy, 30);
          // Needle pointing along tilt perpendicular
          g.lineStyle(1.6, accent, 0.9);
          g.lineBetween(wx, wy, wx - sin * 28, wy - cos * 28);
          g.fillStyle(accent, 1);
          g.fillCircle(wx, wy, 2.8);

          // Upper & lower monumental sculpted chalk '=' bars (108px wide!)
          this.drawTiltedBar(
            g,
            wx + sin * gap,
            wy - cos * gap,
            halfLen,
            3.4,
            part.rotation,
            flash ? 0xffffff : CHALK_WHITE_HEX,
            accent
          );
          this.drawTiltedBar(
            g,
            wx - sin * gap,
            wy + cos * gap,
            halfLen,
            3.4,
            part.rotation,
            flash ? 0xffffff : CHALK_WHITE_HEX,
            accent
          );
          continue;
        }

        if (part.shape === 'bracket') {
          const h = 14 * sy;
          const dir = part.glyph === '[' ? 1 : -1;
          g.lineStyle(1.5, flash ? 0xffffff : accent, 0.85);
          g.lineBetween(wx, wy - h, wx + dir * 5, wy - h);
          g.lineBetween(wx, wy - h, wx, wy + h);
          g.lineBetween(wx, wy + h, wx + dir * 5, wy + h);
          continue;
        }

        if (part.shape === 'diamond') {
          const r = part.radius;
          g.fillStyle(INK_BG_HEX, 0.95);
          g.beginPath();
          g.moveTo(wx, wy - r);
          g.lineTo(wx + r, wy);
          g.lineTo(wx, wy + r);
          g.lineTo(wx - r, wy);
          g.closePath();
          g.fillPath();
          g.lineStyle(1.4, flash ? 0xffffff : accent, 0.92);
          g.strokePath();
          continue;
        }

        if (part.shape === 'plus-blade') {
          // Living '+' Mob: crisp 3x serif '+' + velocity trails on dash (ZERO medical-cross blob!)
          placeGlow(
            part.polarity === -1 ? 'radial-glow-gold' : 'radial-glow-white',
            wx,
            wy,
            46,
            46,
            flash ? 0.55 : 0.22
          );
          if (rig.aiState === 'attack') {
            const dir = rig.vx >= 0 ? 1 : -1;
            g.lineStyle(1.4, CHALK_WHITE_HEX, 0.55);
            g.lineBetween(wx - dir * 10, wy - 7, wx - dir * 34, wy - 7);
            g.lineBetween(wx - dir * 14, wy, wx - dir * 42, wy);
            g.lineBetween(wx - dir * 10, wy + 7, wx - dir * 34, wy + 7);
          }
          placeGlyph(
            part.polarity === 1 ? 'glyph-plus' : 'glyph-minus-gold',
            wx,
            wy,
            0.3 * sx,
            0.3 * sy,
            part.rotation,
            flash ? 0xffffff : undefined
          );
          continue;
        }

        if (part.shape === 'minus-blade') {
          // Living '−' Mob: crisp 3x serif '−' inside sleek orbital ellipse
          placeGlow('radial-glow-gold', wx, wy, 52, 34, flash ? 0.6 : 0.28);
          g.lineStyle(1, accent, 0.42);
          g.strokeEllipse(wx, wy, 40, 16);
          placeGlyph(
            part.polarity === -1 ? 'glyph-minus-gold' : 'glyph-plus',
            wx,
            wy,
            0.34 * sx,
            0.34 * sy,
            part.rotation,
            flash ? 0xffffff : undefined
          );
          continue;
        }

        if (part.shape === 'var-x' || part.shape === 'var-a') {
          // Monumental Boss Modules (~74x48px): sculpted faceted obsidian/chalk frame + 3x STIX serif italic!
          const halfW = 37 * sx;
          const halfH = 24 * sy;
          const isNeg = part.polarity === -1;

          placeGlow(
            isNeg ? 'radial-glow-gold' : 'radial-glow-white',
            wx,
            wy,
            96,
            72,
            flash ? 0.6 : 0.24
          );

          this.drawSculptedFacetFrame(
            g,
            wx,
            wy,
            halfW,
            halfH,
            9,
            isNeg ? accent : CHALK_WHITE_HEX,
            accent,
            flash
          );

          // Operator glyph (+ or −) + Italic Serif Variable (x or a)
          const signTex = isNeg ? 'glyph-minus-gold' : 'glyph-plus';
          const varTex = part.shape === 'var-x' ? 'glyph-x' : 'glyph-a';
          placeGlyph(signTex, wx - 14 * sx, wy, 0.34 * sx, 0.34 * sy, part.rotation, flash ? 0xffffff : undefined);
          placeGlyph(varTex, wx + 11 * sx, wy - 1, 0.38 * sx, 0.38 * sy, part.rotation, flash ? 0xffffff : undefined);
          continue;
        }

        if (part.shape === 'crown-apex') {
          // Sculpted Crown / Active Detachable Satellite Module ('2')
          const det = part.detached;
          const r = det ? 20 : 16;
          placeGlow('radial-glow-gold', wx, wy, det ? 68 : 48, det ? 68 : 48, det ? 0.48 : 0.22);

          g.fillStyle(0x04060c, 0.96);
          g.beginPath();
          g.moveTo(wx, wy - r);
          g.lineTo(wx + r, wy);
          g.lineTo(wx, wy + r);
          g.lineTo(wx - r, wy);
          g.closePath();
          g.fillPath();
          g.lineStyle(det ? 1.8 : 1.3, det ? accent : CHALK_WHITE_HEX, det ? 1 : 0.78);
          g.strokePath();

          if (det) {
            // Pulsing autonomous hunting reticle while detached!
            g.lineStyle(1, accent, 0.65);
            g.strokeCircle(wx, wy, r + 5 + Math.sin(elapsed * 9) * 2);
          }

          placeGlyph('glyph-2', wx, wy, 0.22 * sx, 0.22 * sy, part.rotation, flash ? 0xffffff : undefined);
          continue;
        }
      }

      // 4. Minimalist chalk vitality pips above non-boss mobs when damaged
      if (!boss && rig.hp < rig.maxHp) {
        const span = (rig.maxHp - 1) * 8;
        for (let i = 0; i < rig.maxHp; i++) {
          const tx = rx - span / 2 + i * 8;
          const ty = ry - 26;
          if (i < rig.hp) {
            g.fillStyle(CHALK_WHITE_HEX, 0.95);
            g.fillRect(tx - 2, ty - 2, 4, 4);
          } else {
            g.lineStyle(1, 0x475569, 0.8);
            g.strokeRect(tx - 2, ty - 2, 4, 4);
          }
        }
      }
    }

    // 5. Render RigProjectiles (pulsing Pale Gold ADD halo on parryable '−' orbs — P2 affordance!)
    for (const p of projectiles) {
      const pulse = 1 + Math.sin(elapsed * 14) * 0.1;
      const r = p.radius * pulse;

      placeGlow(
        p.friendly ? 'radial-glow-white' : 'radial-glow-gold',
        p.x,
        p.y,
        p.friendly ? 42 : 48 * pulse,
        p.friendly ? 42 : 48 * pulse,
        p.friendly ? 0.52 : 0.45
      );

      g.fillStyle(INK_BG_HEX, 0.94);
      g.fillCircle(p.x, p.y, r);
      g.lineStyle(p.friendly ? 2 : 1.6, p.friendly ? CHALK_WHITE_HEX : 0xe6c67a, 0.98);
      g.strokeCircle(p.x, p.y, r);

      const pTex =
        p.glyph === '−'
          ? p.friendly
            ? 'glyph-minus'
            : 'glyph-minus-gold'
          : p.glyph === '+'
            ? 'glyph-plus'
            : 'glyph-eq';
      placeGlyph(pTex, p.x, p.y, 0.2, 0.2, 0);
    }

    // Hide unused pooled sprites
    for (let i = glyphIdx; i < this.glyphPool.length; i++) this.glyphPool[i].setVisible(false);
    for (let i = glowIdx; i < this.glowPool.length; i++) this.glowPool[i].setVisible(false);
  }
}
