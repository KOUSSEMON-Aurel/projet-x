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
 * 4C & 5B Procedural GlyphRig Renderer
 * Renders all mobs and bosses (L'Équation Souveraine) purely via crisp vector geometry,
 * spring-animated glyph parts, 2-frame white hit flash, squash & stretch, and 0.45s dashed telegraphs.
 */
export class GlyphRigRenderer {
  private readonly scene: Phaser.Scene;
  private readonly hudCam: Phaser.Cameras.Scene2D.Camera;
  private readonly gfx: Phaser.GameObjects.Graphics;
  private readonly labels = new Map<string, Phaser.GameObjects.Text>();

  constructor(scene: Phaser.Scene, hudCam: Phaser.Cameras.Scene2D.Camera) {
    this.scene = scene;
    this.hudCam = hudCam;
    this.gfx = scene.add.graphics().setDepth(15);
    hudCam.ignore(this.gfx);
  }

  clearLabels(): void {
    for (const t of this.labels.values()) t.destroy();
    this.labels.clear();
  }

  private getLabel(key: string, fontSize: number): Phaser.GameObjects.Text {
    let txt = this.labels.get(key);
    if (!txt) {
      txt = this.scene.add
        .text(0, 0, '', {
          fontFamily: 'Georgia, "Times New Roman", serif',
          fontSize: `${fontSize}px`,
          color: '#F2F5FA',
          fontStyle: 'bold'
        })
        .setOrigin(0.5)
        .setResolution(2)
        .setDepth(17);
      this.hudCam.ignore(txt);
      this.labels.set(key, txt);
    }
    return txt;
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

  render(rigs: GlyphRigEntity[], projectiles: RigProjectile[], elapsed: number): void {
    const g = this.gfx;
    g.clear();

    const activeLabelKeys = new Set<string>();

    for (const rig of rigs) {
      if (!rig.alive) continue;
      const accent = getDomainMeta(rig.domain).accentHex;
      const flash = rig.flashTimer > 0;
      const boss = isRigBoss(rig.archetype);

      // 1. 5B Dashed Geometric Telegraph (0.45s crisp visual warning)
      if (rig.telegraph) {
        const tl = rig.telegraph;
        const alpha = 0.35 + tl.progress * 0.65;
        const col = tl.progress > 0.78 ? CHALK_WHITE_HEX : accent;
        g.lineStyle(1.6, col, alpha);

        if (tl.kind === 'line' || tl.kind === 'wave') {
          this.drawDashedLine(g, tl.x0, tl.y0, tl.x1, tl.y1, 6, 5);
          g.strokeCircle(tl.x1, tl.y1, 5 + (1 - tl.progress) * 7);
        } else if (tl.kind === 'column') {
          this.drawDashedLine(g, tl.x0 - 12, tl.y0, tl.x1 - 12, tl.y1, 5, 4);
          this.drawDashedLine(g, tl.x0 + 12, tl.y0, tl.x1 + 12, tl.y1, 5, 4);
          g.lineStyle(1.2, CHALK_WHITE_HEX, alpha * 0.8);
          g.lineBetween(tl.x0 - 16, tl.y1, tl.x0 + 16, tl.y1);
        } else if (tl.kind === 'transpose-arc') {
          // Dashed semicircular transposition trajectory over central =
          const midX = (tl.x0 + tl.x1) / 2;
          const midY = tl.y0;
          const rad = Math.abs(tl.x1 - tl.x0) / 2;
          const segs = 16;
          for (let i = 0; i < segs; i += 2) {
            const a0 = Math.PI + (i / segs) * Math.PI;
            const a1 = Math.PI + ((i + 1) / segs) * Math.PI;
            g.lineBetween(
              midX + Math.cos(a0) * rad,
              midY + Math.sin(a0) * rad * 0.9,
              midX + Math.cos(a1) * rad,
              midY + Math.sin(a1) * rad * 0.9
            );
          }
        }
      }

      // 2. Boss 4C Minimalist Balance Beam joining Left & Right Terms across Central =
      if (boss) {
        const left = rig.parts.find((p) => p.id === 'term-left');
        const right = rig.parts.find((p) => p.id === 'term-right');
        const core = rig.parts.find((p) => p.id === 'eq-core');
        if (left && right && core) {
          g.lineStyle(1.1, flash ? CHALK_WHITE_HEX : accent, 0.42);
          g.lineBetween(rig.x + left.x, rig.y + left.y, rig.x + core.x, rig.y + core.y);
          g.lineBetween(rig.x + core.x, rig.y + core.y, rig.x + right.x, rig.y + right.y);
          // Delicate central vertical equilibrium plumb
          g.lineStyle(1, CHALK_WHITE_HEX, 0.2);
          g.lineBetween(rig.x, rig.y - 68, rig.x, rig.y + 42);
        }
      }

      // 3. Render each spring-animated GlyphPart
      for (const part of rig.parts) {
        const wx = rig.x + part.x;
        const wy = rig.y + part.y;
        const strokeColor = flash
          ? CHALK_WHITE_HEX
          : part.polarity === -1
            ? accent
            : CHALK_WHITE_HEX;
        const rimColor = flash ? CHALK_WHITE_HEX : rig.aiState === 'staggered' ? accent : strokeColor;

        if (part.id === 'eq-core') {
          // Monumental central '=' of L'Équation Souveraine
          const len = 24 * part.scaleX;
          const gap = 7 * part.scaleY;
          const cos = Math.cos(part.rotation);
          const sin = Math.sin(part.rotation);

          g.fillStyle(INK_BG_HEX, 0.92);
          g.fillCircle(wx, wy, 22);
          g.lineStyle(1.2, accent, flash ? 1 : 0.65);
          g.strokeCircle(wx, wy, 22);

          g.lineStyle(3.2, flash ? CHALK_WHITE_HEX : CHALK_WHITE_HEX, 1);
          // Upper bar of =
          g.lineBetween(
            wx - cos * len + sin * gap,
            wy - sin * len - cos * gap,
            wx + cos * len + sin * gap,
            wy + sin * len - cos * gap
          );
          // Lower bar of =
          g.lineBetween(
            wx - cos * len - sin * gap,
            wy - sin * len + cos * gap,
            wx + cos * len - sin * gap,
            wy + sin * len + cos * gap
          );
          continue;
        }

        if (part.shape === 'bracket') {
          const h = 11 * part.scaleY;
          const dir = part.glyph === '[' ? 1 : -1;
          g.lineStyle(1.6, flash ? CHALK_WHITE_HEX : accent, 0.85);
          g.lineBetween(wx, wy - h, wx + dir * 4, wy - h);
          g.lineBetween(wx, wy - h, wx, wy + h);
          g.lineBetween(wx, wy + h, wx + dir * 4, wy + h);
          continue;
        }

        if (part.shape === 'diamond') {
          const r = part.radius;
          g.lineStyle(1.4, rimColor, 0.9);
          g.beginPath();
          g.moveTo(wx, wy - r);
          g.lineTo(wx + r, wy);
          g.lineTo(wx, wy + r);
          g.lineTo(wx - r, wy);
          g.closePath();
          g.strokePath();
          continue;
        }

        if (part.shape === 'bar') {
          const hw = 13 * part.scaleX;
          g.fillStyle(INK_BG_HEX, 0.9);
          g.fillCircle(wx, wy, part.radius);
          g.lineStyle(1.3, rimColor, 0.72);
          g.strokeCircle(wx, wy, part.radius);
          g.lineStyle(3, strokeColor, 1);
          g.lineBetween(wx - hw, wy, wx + hw, wy);
          if (part.glyph === '+') {
            g.lineBetween(wx, wy - hw * 0.85, wx, wy + hw * 0.85);
          }
          continue;
        }

        // Clean framed vector glyph module (e.g. '+', '+x', '−a', '+2')
        const r = part.radius;
        g.fillStyle(INK_BG_HEX, 0.95);
        g.fillRoundedRect(wx - r * part.scaleX, wy - r * part.scaleY, r * 2 * part.scaleX, r * 2 * part.scaleY, 3);
        g.lineStyle(boss ? 1.8 : 1.5, rimColor, flash ? 1 : 0.92);
        g.strokeRoundedRect(wx - r * part.scaleX, wy - r * part.scaleY, r * 2 * part.scaleX, r * 2 * part.scaleY, 3);

        // Minimalist corner ticks on boss modules
        if (boss) {
          g.lineStyle(1, accent, 0.55);
          g.lineBetween(wx - r - 4, wy, wx - r, wy);
          g.lineBetween(wx + r, wy, wx + r + 4, wy);
        }

        const key = `${rig.id}:${part.id}`;
        activeLabelKeys.add(key);
        const lbl = this.getLabel(key, boss ? 15 : 16);
        lbl
          .setText(part.glyph)
          .setPosition(wx, wy - 1)
          .setScale(part.scaleX, part.scaleY)
          .setRotation(part.rotation)
          .setColor(flash ? '#FFFFFF' : part.polarity === -1 ? '#E6C67A' : '#F2F5FA')
          .setVisible(true);
      }

      // Tiny crisp vitality ticks above non-boss mobs (zero bulky bars!)
      if (!boss && rig.hp < rig.maxHp) {
        const barW = rig.maxHp * 6;
        for (let i = 0; i < rig.maxHp; i++) {
          const tx = rig.x - barW / 2 + i * 6 + 2;
          const ty = rig.y - 24;
          g.fillStyle(i < rig.hp ? CHALK_WHITE_HEX : 0x334155, 0.9);
          g.fillRect(tx, ty, 4, 2);
        }
      }
    }

    // 4. Render RigProjectiles (readable operator orbs)
    for (const p of projectiles) {
      const pulse = 1 + Math.sin(elapsed * 14) * 0.08;
      const col = p.friendly ? CHALK_WHITE_HEX : 0xe6c67a;
      g.fillStyle(INK_BG_HEX, 0.92);
      g.fillCircle(p.x, p.y, p.radius * pulse);
      g.lineStyle(p.friendly ? 2.2 : 1.8, col, 0.98);
      g.strokeCircle(p.x, p.y, p.radius * pulse);

      // Operator vector inside projectile
      g.lineStyle(2, CHALK_WHITE_HEX, 1);
      if (p.glyph === '−') {
        g.lineBetween(p.x - 4.5, p.y, p.x + 4.5, p.y);
      } else if (p.glyph === '+') {
        g.lineBetween(p.x - 4.5, p.y, p.x + 4.5, p.y);
        g.lineBetween(p.x, p.y - 4.5, p.x, p.y + 4.5);
      } else {
        g.lineBetween(p.x - 4.5, p.y - 2, p.x + 4.5, p.y - 2);
        g.lineBetween(p.x - 4.5, p.y + 2, p.x + 4.5, p.y + 2);
      }
    }

    // Hide any unused labels
    for (const [key, lbl] of this.labels.entries()) {
      if (!activeLabelKeys.has(key)) {
        lbl.setVisible(false);
      }
    }
  }
}
