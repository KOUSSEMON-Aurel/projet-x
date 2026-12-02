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
 * 4C & 5B Procedural Pure-Vector GlyphRig Renderer
 * ZERO HTML text boxes, ZERO rounded-rect UI buttons!
 * Every mob and boss (L'Équation Souveraine) is constructed 100% from multi-pass luminous chalk strokes
 * that bend, rotate, squash, stretch, and rewrite their signs live in real time.
 */
export class GlyphRigRenderer {
  private readonly gfx: Phaser.GameObjects.Graphics;

  constructor(scene: Phaser.Scene, hudCam: Phaser.Cameras.Scene2D.Camera) {
    this.gfx = scene.add.graphics().setDepth(15);
    hudCam.ignore(this.gfx);
  }

  clearLabels(): void {
    // Pure vector renderer — zero text DOM/canvas objects needed!
  }

  private strokeLuminousLine(
    g: Phaser.GameObjects.Graphics,
    x0: number,
    y0: number,
    x1: number,
    y1: number,
    coreWidth: number,
    coreColor: number,
    glowColor: number,
    alpha = 1
  ): void {
    g.lineStyle(coreWidth * 3.4, glowColor, alpha * 0.14);
    g.lineBetween(x0, y0, x1, y1);
    g.lineStyle(coreWidth * 1.8, glowColor, alpha * 0.34);
    g.lineBetween(x0, y0, x1, y1);
    g.lineStyle(coreWidth, coreColor, alpha);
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

  private drawSignVector(
    g: Phaser.GameObjects.Graphics,
    cx: number,
    cy: number,
    polarity: 1 | -1 | 0,
    size: number,
    coreCol: number,
    glowCol: number
  ): void {
    this.strokeLuminousLine(g, cx - size, cy, cx + size, cy, 2.2, coreCol, glowCol, 1);
    if (polarity === 1) {
      this.strokeLuminousLine(g, cx, cy - size, cx, cy + size, 2.2, coreCol, glowCol, 1);
    }
  }

  private drawBracketPair(
    g: Phaser.GameObjects.Graphics,
    cx: number,
    cy: number,
    halfW: number,
    halfH: number,
    col: number,
    alpha = 0.85
  ): void {
    g.lineStyle(1.5, col, alpha);
    // Left '['
    g.lineBetween(cx - halfW + 5, cy - halfH, cx - halfW, cy - halfH);
    g.lineBetween(cx - halfW, cy - halfH, cx - halfW, cy + halfH);
    g.lineBetween(cx - halfW, cy + halfH, cx - halfW + 5, cy + halfH);
    // Right ']'
    g.lineBetween(cx + halfW - 5, cy - halfH, cx + halfW, cy - halfH);
    g.lineBetween(cx + halfW, cy - halfH, cx + halfW, cy + halfH);
    g.lineBetween(cx + halfW, cy + halfH, cx + halfW - 5, cy + halfH);
  }

  render(rigs: GlyphRigEntity[], projectiles: RigProjectile[], elapsed: number): void {
    const g = this.gfx;
    g.clear();

    for (const rig of rigs) {
      if (!rig.alive) continue;
      const accent = getDomainMeta(rig.domain).accentHex;
      const flash = rig.flashTimer > 0;
      const boss = isRigBoss(rig.archetype);

      // 1. 5B Dashed Geometric Telegraph (0.45s crisp visual warning)
      if (rig.telegraph) {
        const tl = rig.telegraph;
        const alpha = 0.4 + tl.progress * 0.6;
        const col = tl.progress > 0.78 ? CHALK_WHITE_HEX : accent;

        g.lineStyle(4, accent, alpha * 0.16);
        g.lineBetween(tl.x0, tl.y0, tl.x1, tl.y1);

        g.lineStyle(1.6, col, alpha);
        if (tl.kind === 'line' || tl.kind === 'wave') {
          this.drawDashedLine(g, tl.x0, tl.y0, tl.x1, tl.y1, 7, 5);
          const targetR = 6 + (1 - tl.progress) * 9;
          g.strokeCircle(tl.x1, tl.y1, targetR);
          g.lineBetween(tl.x1 - 4, tl.y1, tl.x1 + 4, tl.y1);
          g.lineBetween(tl.x1, tl.y1 - 4, tl.x1, tl.y1 + 4);
        } else if (tl.kind === 'column') {
          this.drawDashedLine(g, tl.x0 - 14, tl.y0, tl.x1 - 14, tl.y1, 6, 4);
          this.drawDashedLine(g, tl.x0 + 14, tl.y0, tl.x1 + 14, tl.y1, 6, 4);
          g.lineStyle(1.5, CHALK_WHITE_HEX, alpha * 0.9);
          g.lineBetween(tl.x0 - 20, tl.y1, tl.x0 + 20, tl.y1);
        } else if (tl.kind === 'transpose-arc') {
          const midX = (tl.x0 + tl.x1) / 2;
          const midY = tl.y0;
          const rad = Math.abs(tl.x1 - tl.x0) / 2;
          const segs = 20;
          for (let i = 0; i < segs; i += 2) {
            const a0 = Math.PI + (i / segs) * Math.PI;
            const a1 = Math.PI + ((i + 1) / segs) * Math.PI;
            g.lineBetween(
              midX + Math.cos(a0) * rad,
              midY + Math.sin(a0) * rad * 0.85,
              midX + Math.cos(a1) * rad,
              midY + Math.sin(a1) * rad * 0.85
            );
          }
        }
      }

      // 2. Boss 4C Minimalist Celestial Scale Architecture around Central '='
      if (boss) {
        const left = rig.parts.find((p) => p.id === 'term-left');
        const right = rig.parts.find((p) => p.id === 'term-right');
        const core = rig.parts.find((p) => p.id === 'eq-core');
        const aux = rig.parts.find((p) => p.id === 'term-aux');

        if (left && right && core) {
          const cx = rig.x + core.x;
          const cy = rig.y + core.y;

          // Subtle background compass ring framing the Sovereign Equation
          g.lineStyle(1, CHALK_WHITE_HEX, 0.16);
          g.strokeCircle(cx, cy, 56);
          g.lineStyle(1, accent, 0.22);
          g.strokeCircle(cx, cy, 96);

          // Vertical equilibrium plumb line (shows balance deviation clearly!)
          g.lineStyle(1, CHALK_WHITE_HEX, 0.26);
          this.drawDashedLine(g, cx, cy - 82, cx, cy + 56, 4, 4);

          // Taut balance tethers from '=' fulcrum out to the Left & Right modules
          g.lineStyle(1.3, flash ? CHALK_WHITE_HEX : accent, 0.52);
          g.lineBetween(rig.x + left.x + 22, rig.y + left.y, cx - 28, cy);
          g.lineBetween(cx + 28, cy, rig.x + right.x - 22, rig.y + right.y);

          if (aux) {
            g.lineStyle(1, accent, 0.35);
            g.lineBetween(cx, cy - 22, rig.x + aux.x, rig.y + aux.y + 12);
          }
        }
      }

      // 3. Render every articulated pure-vector GlyphPart
      for (const part of rig.parts) {
        const wx = rig.x + part.x;
        const wy = rig.y + part.y;
        const coreCol = flash ? 0xffffff : CHALK_WHITE_HEX;
        const glowCol = flash ? CHALK_WHITE_HEX : part.polarity === -1 ? accent : CHALK_WHITE_HEX;

        if (part.id === 'eq-core') {
          // Monumental central '=' of L'Équation Souveraine (58px wide double beam!)
          const len = 30 * part.scaleX;
          const gap = 8.5 * part.scaleY;
          const cos = Math.cos(part.rotation);
          const sin = Math.sin(part.rotation);

          // Central obsidian fulcrum disc + Pale Gold compass ring
          g.fillStyle(INK_BG_HEX, 0.94);
          g.fillCircle(wx, wy, 24);
          g.lineStyle(1.5, accent, flash ? 1 : 0.78);
          g.strokeCircle(wx, wy, 24);
          g.fillStyle(accent, 0.9);
          g.fillCircle(wx, wy, 2.6);

          // Upper & lower monumental '=' chalk beams
          this.strokeLuminousLine(
            g,
            wx - cos * len + sin * gap,
            wy - sin * len - cos * gap,
            wx + cos * len + sin * gap,
            wy + sin * len - cos * gap,
            3.6,
            coreCol,
            accent,
            1
          );
          this.strokeLuminousLine(
            g,
            wx - cos * len - sin * gap,
            wy - sin * len + cos * gap,
            wx + cos * len - sin * gap,
            wy + sin * len + cos * gap,
            3.6,
            coreCol,
            accent,
            1
          );
          continue;
        }

        if (part.shape === 'bracket') {
          const h = 13 * part.scaleY;
          const dir = part.glyph === '[' ? 1 : -1;
          this.strokeLuminousLine(g, wx, wy - h, wx, wy + h, 1.8, coreCol, accent, 0.92);
          g.lineStyle(1.8, flash ? 0xffffff : accent, 0.92);
          g.lineBetween(wx, wy - h, wx + dir * 5, wy - h);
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
          g.lineStyle(1.6, flash ? 0xffffff : accent, 0.95);
          g.strokePath();
          continue;
        }

        if (part.shape === 'plus-blade') {
          // Kinetic living '+' construct (collapses vertical blade if inverted to '−'!)
          const arm = 13 * part.scaleX;
          const vArm = part.polarity === 1 ? 13 * part.scaleY : 0;
          const cos = Math.cos(part.rotation);
          const sin = Math.sin(part.rotation);

          g.lineStyle(1, accent, 0.38);
          g.strokeCircle(wx, wy, 14);

          this.strokeLuminousLine(
            g,
            wx - cos * arm,
            wy - sin * arm,
            wx + cos * arm,
            wy + sin * arm,
            2.8,
            coreCol,
            glowCol,
            1
          );
          if (vArm > 1) {
            this.strokeLuminousLine(
              g,
              wx + sin * vArm,
              wy - cos * vArm,
              wx - sin * vArm,
              wy + cos * vArm,
              2.8,
              coreCol,
              glowCol,
              1
            );
          }
          // Sharp center diamond rivet
          g.fillStyle(accent, 1);
          g.fillCircle(wx, wy, 2.2);
          continue;
        }

        if (part.shape === 'minus-blade') {
          // Levitating '−' negation blade inside orbital compass ring
          const hw = 15 * part.scaleX;
          g.lineStyle(1.1, accent, 0.42);
          g.strokeEllipse(wx, wy, 36, 16);

          this.strokeLuminousLine(g, wx - hw, wy, wx + hw, wy, 3.2, coreCol, accent, 1);
          if (part.polarity === 1) {
            this.strokeLuminousLine(g, wx, wy - 11, wx, wy + 11, 2.8, coreCol, CHALK_WHITE_HEX, 1);
          }
          continue;
        }

        if (part.shape === 'var-x') {
          // Boss Left Module: Pure vector '[ + x ]' or '[ − x ]' (ZERO text box!)
          const sx = part.scaleX;
          const sy = part.scaleY;
          this.drawBracketPair(g, wx, wy, 24 * sx, 16 * sy, flash ? 0xffffff : accent, 0.85);

          // Operator (+ or −) on left half of module
          this.drawSignVector(
            g,
            wx - 10 * sx,
            wy,
            part.polarity,
            5.5 * sx,
            part.polarity === -1 ? accent : coreCol,
            accent
          );

          // Pure vector calligraphic 'x' on right half of module
          const xcx = wx + 8 * sx;
          const xw = 6.5 * sx;
          const xh = 8 * sy;
          this.strokeLuminousLine(g, xcx - xw, wy - xh, xcx + xw, wy + xh, 2.4, coreCol, glowCol, 1);
          this.strokeLuminousLine(g, xcx + xw, wy - xh, xcx - xw, wy + xh, 2.0, coreCol, glowCol, 0.95);
          // Delicate serif end-ticks on 'x'
          g.lineStyle(1.4, coreCol, 0.9);
          g.lineBetween(xcx - xw - 2, wy - xh, xcx - xw + 2, wy - xh);
          g.lineBetween(xcx + xw - 2, wy + xh, xcx + xw + 2, wy + xh);
          continue;
        }

        if (part.shape === 'var-a') {
          // Boss Right Module: Pure vector '[ − ◇ ]' / '[ + ◇ ]' constant term (ZERO text box!)
          const sx = part.scaleX;
          const sy = part.scaleY;
          this.drawBracketPair(g, wx, wy, 24 * sx, 16 * sy, flash ? 0xffffff : accent, 0.85);

          // Operator (− or +)
          this.drawSignVector(
            g,
            wx - 10 * sx,
            wy,
            part.polarity,
            5.5 * sx,
            part.polarity === -1 ? accent : coreCol,
            accent
          );

          // Sculpted vector constant glyph (inscribed triangle/A-prism)
          const acx = wx + 8 * sx;
          const aw = 7 * sx;
          const ah = 8.5 * sy;
          this.strokeLuminousLine(g, acx, wy - ah, acx - aw, wy + ah, 2.2, coreCol, glowCol, 1);
          this.strokeLuminousLine(g, acx, wy - ah, acx + aw, wy + ah, 2.2, coreCol, glowCol, 1);
          g.lineStyle(1.8, accent, 0.95);
          g.lineBetween(acx - aw * 0.62, wy + 2, acx + aw * 0.62, wy + 2);
          continue;
        }

        if (part.shape === 'crown-apex') {
          // Boss Astrolabe Crown above '=' (blooms wider in Phase 2!)
          const spread = rig.phase === 2 ? 18 : 11;
          g.lineStyle(1.4, accent, rig.phase === 2 ? 0.9 : 0.5);
          g.beginPath();
          g.moveTo(wx, wy - 12);
          g.lineTo(wx + spread, wy + 6);
          g.lineTo(wx, wy + 2);
          g.lineTo(wx - spread, wy + 6);
          g.closePath();
          g.strokePath();
          if (rig.phase === 2) {
            this.drawSignVector(g, wx, wy - 2, 1, 4, coreCol, accent);
          }
          continue;
        }
      }

      // 4. Minimalist chalk vitality diamonds above non-boss mobs when damaged
      if (!boss && rig.hp < rig.maxHp) {
        const span = (rig.maxHp - 1) * 8;
        for (let i = 0; i < rig.maxHp; i++) {
          const tx = rig.x - span / 2 + i * 8;
          const ty = rig.y - 26;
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

    // 5. Render RigProjectiles (luminous spinning operator discs)
    for (const p of projectiles) {
      const pulse = 1 + Math.sin(elapsed * 16) * 0.1;
      const glow = p.friendly ? CHALK_WHITE_HEX : 0xe6c67a;
      const r = p.radius * pulse;

      // Outer luminous aura
      g.lineStyle(5, glow, 0.18);
      g.strokeCircle(p.x, p.y, r + 1.5);

      g.fillStyle(INK_BG_HEX, 0.94);
      g.fillCircle(p.x, p.y, r);
      g.lineStyle(p.friendly ? 2.2 : 1.8, glow, 1);
      g.strokeCircle(p.x, p.y, r);

      // Crisp operator inside orb
      g.lineStyle(2.2, CHALK_WHITE_HEX, 1);
      if (p.glyph === '−') {
        g.lineBetween(p.x - 4.8, p.y, p.x + 4.8, p.y);
      } else if (p.glyph === '+') {
        g.lineBetween(p.x - 4.8, p.y, p.x + 4.8, p.y);
        g.lineBetween(p.x, p.y - 4.8, p.x, p.y + 4.8);
      } else {
        g.lineBetween(p.x - 4.8, p.y - 2, p.x + 4.8, p.y - 2);
        g.lineBetween(p.x - 4.8, p.y + 2, p.x + 4.8, p.y + 2);
      }
    }
  }
}
