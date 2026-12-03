import Phaser from 'phaser';
import {
  CHALK_WHITE_CSS,
  CHALK_WHITE_HEX,
  DOMAIN_REGISTRY,
  INK_BG_HEX
} from '../core/domains/DomainTypes';
import type { Vec2 } from '../core/math/symmetry';
import { MathAudioEngine } from './audio/MathAudioEngine';
import { ContinuumSaveStore } from './LocalSaveStore';
import {
  ensureProceduralTextures,
  MATH_FONT_FAMILY
} from './render/ProceduralTextureFactory';

interface MenuItem {
  label: string;
  enabled: boolean;
  action: () => void;
  textObj?: Phaser.GameObjects.Text;
}

interface TitleDroplet {
  x: number;
  y: number;
  vy: number;
  scale: number;
  sprite: Phaser.GameObjects.Image;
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
 * V2 Sculptural Vector Title Tableau (P1 Polished)
 * - Keeps the acclaimed right-hand architectural title & bracket menu untouched in balance/elegance
 * - Rebuilds the left-hand L'Inconnu silhouette using organic Bézier curves, flowing ink cloak ribbon,
 *   organic particle-ink-drop teardrops (ZERO soap bubbles!), properly proportioned crisp hollow diamond
 *   head with separate soft ADD glow, and wide clear [ ] brackets (+22px beyond hands)!
 */
export class TitleScene extends Phaser.Scene {
  private readonly saveStore = new ContinuumSaveStore();
  private readonly audio = new MathAudioEngine();
  private hasSave = false;
  private selectedIndex = 0;
  private options: MenuItem[] = [];
  private showingControls = false;

  private bgGfx!: Phaser.GameObjects.Graphics;
  private heroGfx!: Phaser.GameObjects.Graphics;
  private menuGfx!: Phaser.GameObjects.Graphics;
  private heroBackGlow!: Phaser.GameObjects.Image;
  private headGlow!: Phaser.GameObjects.Image;
  private controlsModal!: Phaser.GameObjects.Container;
  private droplets: TitleDroplet[] = [];

  constructor() {
    super('TitleScene');
  }

  create(): void {
    ensureProceduralTextures(this);
    this.cameras.main.setBackgroundColor(INK_BG_HEX);
    this.audio.setDomain('algebra');
    this.hasSave = this.saveStore.hasSave();
    const save = this.hasSave ? this.saveStore.load() : null;

    this.input.keyboard?.on('keydown', () => this.audio.unlock());
    this.input.on('pointerdown', () => this.audio.unlock());

    // Atmospheric obsidian void backdrop (#0B0F1A -> #04060B)
    this.add.image(480, 270, 'bg-void-gradient').setDepth(-10);

    // Subtle soft ADD glows (balance pivot, plinth ledge, hero back rim & diamond head)
    this.add
      .image(270, 146, 'radial-glow-gold')
      .setBlendMode(Phaser.BlendModes.ADD)
      .setDisplaySize(140, 140)
      .setAlpha(0.16)
      .setDepth(1);
    this.add
      .image(260, 434, 'chalk-edge-glow')
      .setBlendMode(Phaser.BlendModes.ADD)
      .setDisplaySize(350, 18)
      .setAlpha(0.45)
      .setDepth(5);

    this.heroBackGlow = this.add
      .image(264, 344, 'radial-glow-white')
      .setBlendMode(Phaser.BlendModes.ADD)
      .setDisplaySize(140, 180)
      .setAlpha(0.14)
      .setDepth(3);

    this.headGlow = this.add
      .image(264, 294, 'radial-glow-gold')
      .setBlendMode(Phaser.BlendModes.ADD)
      .setDisplaySize(76, 86)
      .setAlpha(0.38)
      .setDepth(3);

    // Organic rising ink teardrops (particle-ink-drop — zero soap bubbles!)
    this.droplets = Array.from({ length: 14 }, (_, i) => {
      const x = 198 + ((i * 39) % 136);
      const y = 240 + ((i * 47) % 186);
      const scale = 0.28 + (i % 3) * 0.14;
      const sprite = this.add
        .image(x, y, 'particle-ink-drop')
        .setScale(scale)
        .setAlpha(0.45 + (i % 3) * 0.14)
        .setDepth(3);
      return { x, y, vy: 12 + (i % 4) * 5, scale, sprite };
    });

    this.bgGfx = this.add.graphics().setDepth(0);
    this.heroGfx = this.add.graphics().setDepth(4);
    this.menuGfx = this.add.graphics().setDepth(6);

    // Acclaimed Right-Hand Architectural Title Block (preserved cleanly!)
    const menuX = 640;

    this.add
      .text(menuX, 118, 'PROJET  X', {
        fontFamily: MATH_FONT_FAMILY,
        fontSize: '58px',
        color: CHALK_WHITE_CSS
      })
      .setOrigin(0.5)
      .setResolution(2)
      .setDepth(10);

    this.add
      .text(menuX, 168, 'É V E I L   ·   A L G È B R E', {
        fontFamily: MATH_FONT_FAMILY,
        fontSize: '13px',
        color: DOMAIN_REGISTRY.algebra.accentCss
      })
      .setOrigin(0.5)
      .setResolution(2)
      .setDepth(10);

    this.options = [
      {
        label: 'Continuer',
        enabled: this.hasSave,
        action: () => this.scene.start('PlayScene')
      },
      {
        label: 'Nouvelle Équation',
        enabled: true,
        action: () => {
          this.saveStore.clear();
          this.scene.start('PlayScene');
        }
      },
      {
        label: 'Commandes',
        enabled: true,
        action: () => this.toggleControls(true)
      }
    ];
    this.selectedIndex = this.hasSave ? 0 : 1;

    this.options.forEach((opt, idx) => {
      const y = 268 + idx * 50;
      const txt = this.add
        .text(menuX, y, opt.label, {
          fontFamily: MATH_FONT_FAMILY,
          fontSize: '21px',
          color: opt.enabled ? CHALK_WHITE_CSS : '#475569'
        })
        .setOrigin(0.5)
        .setResolution(2)
        .setDepth(12);

      if (opt.enabled) {
        txt
          .setInteractive({ useHandCursor: true })
          .on('pointerover', () => {
            if (this.showingControls) return;
            this.selectedIndex = idx;
            this.audio.uiTick();
            this.refreshMenu();
          })
          .on('pointerdown', () => {
            if (this.showingControls) return;
            this.selectedIndex = idx;
            this.audio.parryAbsorb();
            opt.action();
          });
      }
      opt.textObj = txt;
    });

    const footerText = save
      ? `Sceaux éveillés : ${save.awakenedDomains.length} / 4   ·   Carnet : ${save.discoveredNotebook.length}   ·   Écrans : ${save.visitedScreens.length} / 5`
      : 'Démo Phase 0  ·  5 écrans continus  ·  Zéro tutoriel textuel';

    this.add
      .text(menuX, 468, footerText, {
        fontFamily: MATH_FONT_FAMILY,
        fontSize: '12px',
        color: '#94A3B8'
      })
      .setOrigin(0.5)
      .setResolution(2)
      .setDepth(10);

    this.createControlsModal();

    const kb = this.input.keyboard;
    kb?.on('keydown-UP', () => this.moveSelection(-1));
    kb?.on('keydown-W', () => this.moveSelection(-1));
    kb?.on('keydown-Z', () => this.moveSelection(-1));
    kb?.on('keydown-DOWN', () => this.moveSelection(1));
    kb?.on('keydown-S', () => this.moveSelection(1));
    kb?.on('keydown-ENTER', () => this.confirmSelection());
    kb?.on('keydown-SPACE', () => this.confirmSelection());
    kb?.on('keydown-ESC', () => {
      if (this.showingControls) this.toggleControls(false);
    });

    this.refreshMenu();
  }

  private createControlsModal(): void {
    const shade = this.add
      .rectangle(480, 270, 960, 540, INK_BG_HEX, 0.94)
      .setInteractive()
      .on('pointerdown', () => this.toggleControls(false));
    const card = this.add
      .rectangle(480, 270, 760, 370, INK_BG_HEX, 0.98)
      .setStrokeStyle(1.4, CHALK_WHITE_HEX, 0.85);
    const title = this.add
      .text(480, 120, 'COMMANDES  ·  4 VERBES DÉDIÉS (0 MS LATENCE)', {
        fontFamily: MATH_FONT_FAMILY,
        fontSize: '17px',
        color: DOMAIN_REGISTRY.algebra.accentCss
      })
      .setOrigin(0.5)
      .setResolution(2);
    const body = this.add
      .text(
        480,
        274,
        [
          'ACTION                 CLAVIER + SOURIS       100 % CLAVIER       MANETTE',
          '─────────────────────────────────────────────────────────────────────────',
          'Déplacement / Visée    Z Q S D / W A S D      Flèches             Stick / D-Pad',
          'Saut / Pogo            Espace                 Espace / W          A / Croix',
          'Dash (i-frames)        Shift                  Shift / L           B / R1',
          'Attaque (Combo 3)      Clic Gauche            J / X               X / Carré',
          'Parade / Absorption    Clic Droit             K / C               LB / L1',
          'Impulsion (Onde)       E (ou pouce souris)    U / V               Y / Triangle',
          'Construction (100 %)   F / A (AZERTY)         I / F               RT / R2',
          'Carnet & Carte         Tab / M                Tab / M             Select'
        ].join('\n'),
        {
          fontFamily: 'monospace',
          fontSize: '12.5px',
          color: CHALK_WHITE_CSS,
          lineSpacing: 8
        }
      )
      .setOrigin(0.5)
      .setResolution(2);
    const closeHint = this.add
      .text(480, 428, 'Cliquez ou appuyez sur Échap / Entrée', {
        fontFamily: MATH_FONT_FAMILY,
        fontSize: '12px',
        color: '#94A3B8'
      })
      .setOrigin(0.5)
      .setResolution(2);

    this.controlsModal = this.add
      .container(0, 0, [shade, card, title, body, closeHint])
      .setDepth(50)
      .setVisible(false);
  }

  private toggleControls(show: boolean): void {
    this.showingControls = show;
    this.controlsModal.setVisible(show);
    this.audio.uiTick();
  }

  private moveSelection(delta: number): void {
    if (this.showingControls) return;
    for (let i = 0; i < this.options.length; i++) {
      this.selectedIndex = (this.selectedIndex + delta + this.options.length) % this.options.length;
      if (this.options[this.selectedIndex].enabled) break;
    }
    this.audio.uiTick();
    this.refreshMenu();
  }

  private confirmSelection(): void {
    if (this.showingControls) {
      this.toggleControls(false);
      return;
    }
    const opt = this.options[this.selectedIndex];
    if (opt && opt.enabled) {
      this.audio.parryAbsorb();
      opt.action();
    }
  }

  private refreshMenu(): void {
    const g = this.menuGfx;
    g.clear();
    const gold = DOMAIN_REGISTRY.algebra.accentHex;
    const menuX = 640;

    g.lineStyle(1, CHALK_WHITE_HEX, 0.32);
    g.lineBetween(menuX - 170, 196, menuX + 170, 196);
    g.lineStyle(2, gold, 0.9);
    g.lineBetween(menuX - 28, 196, menuX + 28, 196);

    this.options.forEach((opt, idx) => {
      const y = 268 + idx * 50;
      const selected = idx === this.selectedIndex;
      if (selected) {
        g.lineStyle(1.6, gold, 0.95);
        g.lineBetween(menuX - 125, y + 17, menuX + 125, y + 17);

        g.lineStyle(1.5, CHALK_WHITE_HEX, 0.92);
        g.lineBetween(menuX - 134, y - 10, menuX - 140, y - 10);
        g.lineBetween(menuX - 140, y - 10, menuX - 140, y + 10);
        g.lineBetween(menuX - 140, y + 10, menuX - 134, y + 10);

        g.lineBetween(menuX + 134, y - 10, menuX + 140, y - 10);
        g.lineBetween(menuX + 140, y - 10, menuX + 140, y + 10);
        g.lineBetween(menuX + 140, y + 10, menuX + 134, y + 10);
      }
      if (opt.textObj) {
        opt.textObj.setColor(
          !opt.enabled ? '#475569' : selected ? DOMAIN_REGISTRY.algebra.accentCss : CHALK_WHITE_CSS
        );
      }
    });
  }

  private drawOrganicLimb(
    g: Phaser.GameObjects.Graphics,
    p0: Vec2,
    ctrl: Vec2,
    p1: Vec2,
    wStart: number,
    wEnd: number,
    rimAlpha: number
  ): void {
    const spine = sampleQuad(p0, ctrl, p1, 10);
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

    g.lineStyle(1.3, CHALK_WHITE_HEX, rimAlpha);
    g.beginPath();
    g.moveTo(leftEdge[0].x, leftEdge[0].y);
    for (let i = 1; i < leftEdge.length; i++) g.lineTo(leftEdge[i].x, leftEdge[i].y);
    g.strokePath();
  }

  update(time: number, delta: number): void {
    const dt = Math.min(delta / 1000, 0.05);
    const t = time * 0.001;
    const gold = DOMAIN_REGISTRY.algebra.accentHex;

    // 1. Monumental Background Astrolabe & Swaying Celestial Scale (clean, no harsh diagonals)
    const bg = this.bgGfx;
    bg.clear();

    const ax = 270;
    const ay = 268;
    bg.lineStyle(1, CHALK_WHITE_HEX, 0.1);
    bg.strokeCircle(ax, ay, 218);
    bg.strokeCircle(ax, ay, 148);
    bg.lineBetween(40, ay, 920, ay);
    bg.lineBetween(ax, 24, ax, 434);

    const sway = Math.sin(t * 0.6) * 0.05;
    bg.lineStyle(1.3, gold, 0.16);
    bg.strokeCircle(ax, ay, 182);
    const bSpan = 175;
    const bx0 = ax - Math.cos(sway) * bSpan;
    const by0 = 146 - Math.sin(sway) * bSpan;
    const bx1 = ax + Math.cos(sway) * bSpan;
    const by1 = 146 + Math.sin(sway) * bSpan;
    bg.lineBetween(bx0, by0, bx1, by1);
    bg.lineBetween(bx0, by0, bx0 - 24, by0 + 64);
    bg.lineBetween(bx0, by0, bx0 + 24, by0 + 64);
    bg.lineBetween(bx0 - 30, by0 + 64, bx0 + 30, by0 + 64);
    bg.lineBetween(bx1, by1, bx1 - 24, by1 + 64);
    bg.lineBetween(bx1, by1, bx1 + 24, by1 + 64);
    bg.lineBetween(bx1 - 30, by1 + 64, bx1 + 30, by1 + 64);

    const rot = t * 0.15;
    for (let i = 0; i < 12; i++) {
      const a = rot + (i * Math.PI) / 6;
      bg.lineBetween(
        ax + Math.cos(a) * 148,
        ay + Math.sin(a) * 148,
        ax + Math.cos(a) * 166,
        ay + Math.sin(a) * 166
      );
    }

    // 2. Refined Open-Bottom Plinth + Organic Bézier 2B Hero Tableau!
    const hg = this.heroGfx;
    hg.clear();

    const px = 90;
    const py = 434;
    const pw = 340;
    const ph = 106;
    hg.fillGradientStyle(0x03050a, 0x03050a, 0x07090f, 0x07090f, 0.96, 0.96, 0.2, 0.2);
    hg.fillRect(px, py, pw, ph);
    hg.lineStyle(1, CHALK_WHITE_HEX, 0.06);
    for (let hx = px + 20; hx < px + pw + ph; hx += 22) {
      const x0 = Math.min(px + pw, hx);
      const y0 = py + Math.max(0, hx - (px + pw));
      const x1 = Math.max(px, hx - ph);
      const y1 = Math.min(py + ph, py + (hx - x1));
      hg.lineBetween(x0, y0, x1, y1);
    }
    hg.lineStyle(1.1, CHALK_WHITE_HEX, 0.35);
    hg.lineBetween(px, py, px, py + 58);
    hg.lineBetween(px + pw, py, px + pw, py + 58);
    hg.lineStyle(2.2, CHALK_WHITE_HEX, 0.98);
    hg.lineBetween(px, py, px + pw, py);

    // Organic rising ink teardrops
    for (const dr of this.droplets) {
      dr.y -= dr.vy * dt;
      if (dr.y < 215) dr.y = 428;
      dr.sprite.setPosition(dr.x + Math.sin(t * 1.8 + dr.y * 0.04) * 5, dr.y);
    }

    // Full-stature Organic Bézier L'Inconnu (~138px tall)
    const hx = 264;
    const breathe = Math.sin(t * 2.1) * 3;
    const hipY = py - 56 + breathe * 0.4;
    const shoulderY = py - 102 + breathe;
    const headY = py - 134 + breathe * 1.1;

    this.heroBackGlow.setPosition(hx, (shoulderY + hipY) * 0.5);
    this.headGlow.setPosition(hx, headY);

    // Flowing organic ink cloak ribbons streaming softly behind shoulders
    for (const dir of [-1, 1]) {
      const ribbon = sampleQuad(
        { x: hx + dir * 12, y: shoulderY + 4 },
        { x: hx + dir * 32 + Math.sin(t * 2.5 + dir) * 8, y: shoulderY - 12 },
        { x: hx + dir * 48 + Math.sin(t * 2.1 + dir) * 14, y: shoulderY - 38 },
        10
      );
      const leftPts: Vec2[] = [];
      const rightPts: Vec2[] = [];
      for (let i = 0; i < ribbon.length; i++) {
        const ratio = 1 - i / (ribbon.length - 1);
        const w = 6 * Math.pow(ratio, 0.85);
        leftPts.push({ x: ribbon[i].x, y: ribbon[i].y - w });
        rightPts.push({ x: ribbon[i].x, y: ribbon[i].y + w });
      }
      hg.fillStyle(0x03050b, 0.95);
      hg.beginPath();
      hg.moveTo(leftPts[0].x, leftPts[0].y);
      for (let i = 1; i < leftPts.length; i++) hg.lineTo(leftPts[i].x, leftPts[i].y);
      for (let i = rightPts.length - 1; i >= 0; i--) hg.lineTo(rightPts[i].x, rightPts[i].y);
      hg.closePath();
      hg.fillPath();
      hg.lineStyle(1, CHALK_WHITE_HEX, 0.34);
      hg.beginPath();
      hg.moveTo(leftPts[0].x, leftPts[0].y);
      for (let i = 1; i < leftPts.length; i++) hg.lineTo(leftPts[i].x, leftPts[i].y);
      hg.strokePath();
    }

    // Organic Bézier Legs
    this.drawOrganicLimb(hg, { x: hx - 6, y: hipY }, { x: hx - 20, y: py - 26 }, { x: hx - 22, y: py }, 9, 2.5, 0.55);
    this.drawOrganicLimb(hg, { x: hx + 6, y: hipY }, { x: hx + 20, y: py - 26 }, { x: hx + 22, y: py }, 9.5, 2.5, 0.9);

    // Organic Bézier Arms (gracefully curved, clear of brackets!)
    this.drawOrganicLimb(
      hg,
      { x: hx - 14, y: shoulderY + 4 },
      { x: hx - 30, y: shoulderY + 24 },
      { x: hx - 32, y: shoulderY + 48 },
      6.5,
      2.2,
      0.55
    );
    this.drawOrganicLimb(
      hg,
      { x: hx + 14, y: shoulderY + 4 },
      { x: hx + 30, y: shoulderY + 24 },
      { x: hx + 34, y: shoulderY + 46 },
      6.8,
      2.2,
      0.92
    );

    // Sculpted Organic Bézier Torso
    const rTorso = sampleQuad(
      { x: hx + 19, y: shoulderY + 2 },
      { x: hx + 11, y: (shoulderY + hipY) * 0.5 + 4 },
      { x: hx + 10, y: hipY + 2 },
      8
    );
    const lTorso = sampleQuad(
      { x: hx - 10, y: hipY + 2 },
      { x: hx - 11, y: (shoulderY + hipY) * 0.5 + 4 },
      { x: hx - 19, y: shoulderY + 2 },
      8
    );
    const shoulders = sampleQuad(
      { x: hx - 19, y: shoulderY + 2 },
      { x: hx, y: shoulderY - 8 },
      { x: hx + 19, y: shoulderY + 2 },
      8
    );

    hg.fillStyle(0x03050b, 1);
    hg.beginPath();
    hg.moveTo(shoulders[0].x, shoulders[0].y);
    for (const p of shoulders) hg.lineTo(p.x, p.y);
    for (const p of rTorso) hg.lineTo(p.x, p.y);
    for (const p of lTorso) hg.lineTo(p.x, p.y);
    hg.closePath();
    hg.fillPath();

    hg.lineStyle(1.4, CHALK_WHITE_HEX, 0.78);
    hg.beginPath();
    hg.moveTo(rTorso[0].x, rTorso[0].y);
    for (let i = 1; i < rTorso.length; i++) hg.lineTo(rTorso[i].x, rTorso[i].y);
    hg.strokePath();

    // Wide Clear [ ] Brackets (+24px OUTSIDE hands so ZERO overlap!)
    const bSpread = 62 + Math.sin(t * 2.2) * 3;
    const midTorsoY = (shoulderY + hipY) * 0.5;
    hg.lineStyle(1.8, gold, 0.86);
    hg.lineBetween(hx - bSpread + 9, midTorsoY - 18, hx - bSpread, midTorsoY - 18);
    hg.lineBetween(hx - bSpread, midTorsoY - 18, hx - bSpread, midTorsoY + 18);
    hg.lineBetween(hx - bSpread, midTorsoY + 18, hx - bSpread + 9, midTorsoY + 18);

    hg.lineBetween(hx + bSpread - 9, midTorsoY - 18, hx + bSpread, midTorsoY - 18);
    hg.lineBetween(hx + bSpread, midTorsoY - 18, hx + bSpread, midTorsoY + 18);
    hg.lineBetween(hx + bSpread, midTorsoY + 18, hx + bSpread - 9, midTorsoY + 18);

    // Properly Proportioned Crisp Hollow Diamond Head (dh=17px -> ~24% of body height, crisp 2.2px rim, deep black void center!)
    const dw = 12;
    const dh = 17.5;
    hg.fillStyle(INK_BG_HEX, 1);
    hg.beginPath();
    hg.moveTo(hx, headY - dh);
    hg.lineTo(hx + dw, headY);
    hg.lineTo(hx, headY + dh);
    hg.lineTo(hx - dw, headY);
    hg.closePath();
    hg.fillPath();

    hg.lineStyle(2.2, CHALK_WHITE_HEX, 1);
    hg.strokePath();

    hg.lineStyle(1, gold, 0.72);
    hg.beginPath();
    hg.moveTo(hx, headY - dh * 0.56);
    hg.lineTo(hx + dw * 0.56, headY);
    hg.lineTo(hx, headY + dh * 0.56);
    hg.lineTo(hx - dw * 0.56, headY);
    hg.closePath();
    hg.strokePath();
  }
}
