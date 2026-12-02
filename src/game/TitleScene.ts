import Phaser from 'phaser';
import {
  CHALK_WHITE_CSS,
  CHALK_WHITE_HEX,
  DOMAIN_REGISTRY,
  INK_BG_HEX
} from '../core/domains/DomainTypes';
import { MathAudioEngine } from './audio/MathAudioEngine';
import { ContinuumSaveStore } from './LocalSaveStore';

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
  r: number;
  alpha: number;
}

/**
 * V2 Sculptural Vector Title Tableau (1C + 2B)
 * Asymmetric Hollow-Knight-inspired composition:
 * - Left: Full-stature articulated L'Inconnu (2B) perched on a drafted chalk plinth with rising ink wisps & radiant ◇ core
 * - Background: Monumental celestial astrolabe & gently swaying Algebra balance scale (12-16% opacity)
 * - Right: Razor-sharp architectural title & menu options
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
  private controlsModal!: Phaser.GameObjects.Container;
  private droplets: TitleDroplet[] = [];

  constructor() {
    super('TitleScene');
  }

  create(): void {
    this.cameras.main.setBackgroundColor(INK_BG_HEX);
    this.audio.setDomain('algebra');
    this.hasSave = this.saveStore.hasSave();
    const save = this.hasSave ? this.saveStore.load() : null;

    this.input.keyboard?.on('keydown', () => this.audio.unlock());
    this.input.on('pointerdown', () => this.audio.unlock());

    this.droplets = Array.from({ length: 26 }, (_, i) => ({
      x: 190 + ((i * 37) % 150),
      y: 220 + ((i * 43) % 210),
      vy: 14 + (i % 4) * 7,
      r: 1.2 + (i % 3) * 0.9,
      alpha: 0.25 + (i % 3) * 0.2
    }));

    this.bgGfx = this.add.graphics().setDepth(0);
    this.heroGfx = this.add.graphics().setDepth(4);
    this.menuGfx = this.add.graphics().setDepth(6);

    // Right-hand Architectural Title Block
    const menuX = 640;

    this.add
      .text(menuX, 118, 'PROJET  X', {
        fontFamily: 'Georgia, "Times New Roman", serif',
        fontSize: '58px',
        color: CHALK_WHITE_CSS
      })
      .setOrigin(0.5)
      .setResolution(2)
      .setDepth(10);

    this.add
      .text(menuX, 168, 'É V E I L   ·   A L G È B R E', {
        fontFamily: 'Georgia, serif',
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
          fontFamily: 'Georgia, serif',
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
        fontFamily: 'Georgia, serif',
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
      .rectangle(480, 270, 960, 540, INK_BG_HEX, 0.9)
      .setInteractive()
      .on('pointerdown', () => this.toggleControls(false));
    const card = this.add
      .rectangle(480, 270, 760, 370, INK_BG_HEX, 0.98)
      .setStrokeStyle(1.6, CHALK_WHITE_HEX, 0.88);
    const title = this.add
      .text(480, 120, 'COMMANDES  ·  4 VERBES DÉDIÉS (0 MS LATENCE)', {
        fontFamily: 'Georgia, serif',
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
        fontFamily: 'Georgia, serif',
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

    // Architectural drafting divider under PROJET X
    g.lineStyle(1, CHALK_WHITE_HEX, 0.35);
    g.lineBetween(menuX - 170, 196, menuX + 170, 196);
    g.lineStyle(2, gold, 0.9);
    g.lineBetween(menuX - 28, 196, menuX + 28, 196);

    this.options.forEach((opt, idx) => {
      const y = 268 + idx * 50;
      const selected = idx === this.selectedIndex;
      if (selected) {
        // Luminous multi-pass underline + Vitruvian bracket tips
        g.lineStyle(5, gold, 0.16);
        g.lineBetween(menuX - 125, y + 17, menuX + 125, y + 17);
        g.lineStyle(1.6, gold, 0.95);
        g.lineBetween(menuX - 125, y + 17, menuX + 125, y + 17);

        // Crisp [ ] selection brackets
        g.lineStyle(1.6, CHALK_WHITE_HEX, 0.95);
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

  private drawTaperedLimb(
    g: Phaser.GameObjects.Graphics,
    x0: number,
    y0: number,
    w0: number,
    x1: number,
    y1: number,
    w1: number,
    rimAlpha: number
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

    g.lineStyle(1.5, CHALK_WHITE_HEX, rimAlpha);
    g.lineBetween(x0 + nx * w0, y0 + ny * w0, x1 + nx * w1, y1 + ny * w1);
  }

  update(time: number, delta: number): void {
    const dt = Math.min(delta / 1000, 0.05);
    const t = time * 0.001;
    const gold = DOMAIN_REGISTRY.algebra.accentHex;

    // 1. Monumental Background Astrolabe & Swaying Celestial Scale
    const bg = this.bgGfx;
    bg.clear();

    const ax = 270;
    const ay = 265;
    bg.lineStyle(1.1, CHALK_WHITE_HEX, 0.11);
    bg.strokeCircle(ax, ay, 220);
    bg.strokeCircle(ax, ay, 152);
    bg.lineBetween(0, ay, 960, ay);
    bg.lineBetween(ax, 0, ax, 540);
    bg.lineBetween(40, 40, 620, 500);

    // Swaying Algebra balance beam in parallax
    const sway = Math.sin(t * 0.65) * 0.06;
    bg.lineStyle(1.4, gold, 0.18);
    bg.strokeCircle(ax, ay, 184);
    const bSpan = 180;
    const bx0 = ax - Math.cos(sway) * bSpan;
    const by0 = 135 - Math.sin(sway) * bSpan;
    const bx1 = ax + Math.cos(sway) * bSpan;
    const by1 = 135 + Math.sin(sway) * bSpan;
    bg.lineBetween(bx0, by0, bx1, by1);
    bg.lineBetween(bx0, by0, bx0 - 26, by0 + 68);
    bg.lineBetween(bx0, by0, bx0 + 26, by0 + 68);
    bg.lineBetween(bx0 - 32, by0 + 68, bx0 + 32, by0 + 68);
    bg.lineBetween(bx1, by1, bx1 - 26, by1 + 68);
    bg.lineBetween(bx1, by1, bx1 + 26, by1 + 68);
    bg.lineBetween(bx1 - 32, by1 + 68, bx1 + 32, by1 + 68);

    const rot = t * 0.18;
    for (let i = 0; i < 12; i++) {
      const a = rot + (i * Math.PI) / 6;
      bg.lineBetween(
        ax + Math.cos(a) * 152,
        ay + Math.sin(a) * 152,
        ax + Math.cos(a) * 172,
        ay + Math.sin(a) * 172
      );
    }

    // 2. Foreground Drafted Chalk Plinth + Full-Stature 2B Hero Tableau
    const hg = this.heroGfx;
    hg.clear();

    // Drafted monolith plinth on left
    const px = 90;
    const py = 432;
    const pw = 340;
    const ph = 108;
    hg.fillStyle(0x04060c, 0.98);
    hg.fillRect(px, py, pw, ph);
    hg.lineStyle(1, CHALK_WHITE_HEX, 0.1);
    for (let hx = px + 18; hx < px + pw + ph; hx += 20) {
      const x0 = Math.min(px + pw, hx);
      const y0 = py + Math.max(0, hx - (px + pw));
      const x1 = Math.max(px, hx - ph);
      const y1 = Math.min(py + ph, py + (hx - x1));
      hg.lineBetween(x0, y0, x1, y1);
    }
    hg.lineStyle(6, gold, 0.12);
    hg.lineBetween(px, py, px + pw, py);
    hg.lineStyle(2.4, CHALK_WHITE_HEX, 0.98);
    hg.lineBetween(px, py, px + pw, py);
    hg.lineStyle(1.2, CHALK_WHITE_HEX, 0.55);
    hg.strokeRect(px, py, pw, ph);
    for (let tx = px + 24; tx < px + pw - 12; tx += 24) {
      hg.lineBetween(tx, py, tx, py + (tx % 72 === 0 ? 9 : 4));
    }

    // Rising detached ink droplets around L'Inconnu
    for (const dr of this.droplets) {
      dr.y -= dr.vy * dt;
      if (dr.y < 185) dr.y = 425;
      hg.fillStyle(0x020308, 0.95);
      hg.fillCircle(dr.x + Math.sin(t * 2 + dr.y * 0.05) * 4, dr.y, dr.r + 1);
      hg.lineStyle(1, CHALK_WHITE_HEX, dr.alpha);
      hg.strokeCircle(dr.x + Math.sin(t * 2 + dr.y * 0.05) * 4, dr.y, dr.r);
    }

    // Full-stature (~132px tall) L'Inconnu (2B) poised on the plinth!
    const hx = 264;
    const breathe = Math.sin(t * 2.2) * 3.5;
    const hipY = py - 56 + breathe * 0.4;
    const shoulderY = py - 98 + breathe;
    const headY = py - 134 + breathe * 1.1;

    // Upward swirling ink flames from shoulders
    for (let k = -2; k <= 2; k++) {
      const sx0 = hx + k * 9;
      const wave = Math.sin(t * 4.5 + k * 1.4) * 10;
      hg.lineStyle(2.4 - Math.abs(k) * 0.3, CHALK_WHITE_HEX, 0.36);
      hg.lineBetween(sx0, shoulderY + 2, sx0 - 12 + wave, shoulderY - 26 - Math.abs(k) * 5);
    }

    // Articulated 2-Bone Legs planted on plinth
    this.drawTaperedLimb(hg, hx - 7, hipY, 8.5, hx - 18, py - 28, 5.5, 0.55);
    this.drawTaperedLimb(hg, hx - 18, py - 28, 5.5, hx - 24, py, 2.2, 0.65);

    this.drawTaperedLimb(hg, hx + 7, hipY, 9.0, hx + 18, py - 28, 6.0, 0.95);
    this.drawTaperedLimb(hg, hx + 18, py - 28, 6.0, hx + 22, py, 2.4, 0.98);

    // Back Arm
    this.drawTaperedLimb(hg, hx - 14, shoulderY + 4, 6.5, hx - 28, shoulderY + 24, 4.5, 0.55);
    this.drawTaperedLimb(hg, hx - 28, shoulderY + 24, 4.5, hx - 34, shoulderY + 46, 2.2, 0.65);

    // Sculpted Calligraphic V-Torso
    hg.fillStyle(0x020308, 1);
    hg.beginPath();
    hg.moveTo(hx - 21, shoulderY);
    hg.lineTo(hx + 21, shoulderY);
    hg.lineTo(hx + 11, hipY);
    hg.lineTo(hx - 11, hipY);
    hg.closePath();
    hg.fillPath();
    hg.lineStyle(1.8, CHALK_WHITE_HEX, 0.92);
    hg.strokePath();

    // Front Arm
    this.drawTaperedLimb(hg, hx + 14, shoulderY + 4, 7.0, hx + 29, shoulderY + 22, 4.8, 0.92);
    this.drawTaperedLimb(hg, hx + 29, shoulderY + 22, 4.8, hx + 38, shoulderY + 42, 2.4, 0.96);

    // Orbiting [ ] Algebra Brackets & Calligraphic Marks (Illustration 2!)
    const bSpread = 42 + Math.sin(t * 2.5) * 3;
    const midTorsoY = (shoulderY + hipY) * 0.5;
    hg.lineStyle(5, gold, 0.16);
    hg.lineBetween(hx - bSpread, midTorsoY - 16, hx - bSpread, midTorsoY + 16);
    hg.lineBetween(hx + bSpread, midTorsoY - 16, hx + bSpread, midTorsoY + 16);

    hg.lineStyle(2, CHALK_WHITE_HEX, 0.92);
    hg.lineBetween(hx - bSpread + 8, midTorsoY - 16, hx - bSpread, midTorsoY - 16);
    hg.lineBetween(hx - bSpread, midTorsoY - 16, hx - bSpread, midTorsoY + 16);
    hg.lineBetween(hx - bSpread, midTorsoY + 16, hx - bSpread + 8, midTorsoY + 16);

    hg.lineBetween(hx + bSpread - 8, midTorsoY - 16, hx + bSpread, midTorsoY - 16);
    hg.lineBetween(hx + bSpread, midTorsoY - 16, hx + bSpread, midTorsoY + 16);
    hg.lineBetween(hx + bSpread, midTorsoY + 16, hx + bSpread - 8, midTorsoY + 16);

    // Orbiting shoulder glyphs
    for (let m = 0; m < 5; m++) {
      const ang = t * 0.9 + (m * Math.PI * 2) / 5;
      const ox = hx + Math.cos(ang) * 66;
      const oy = shoulderY - 6 + Math.sin(ang) * 16;
      hg.lineStyle(1.4, gold, 0.72);
      hg.lineBetween(ox - 4, oy - 4, ox + 3, oy);
      hg.lineBetween(ox + 3, oy, ox - 4, oy + 4);
    }

    // Iconic Multi-Pass Radiant Hollow Diamond Head (◇)
    const dw = 20;
    const dh = 28;
    hg.lineStyle(12, gold, 0.12);
    hg.beginPath();
    hg.moveTo(hx, headY - dh);
    hg.lineTo(hx + dw, headY);
    hg.lineTo(hx, headY + dh);
    hg.lineTo(hx - dw, headY);
    hg.closePath();
    hg.strokePath();

    hg.lineStyle(5, CHALK_WHITE_HEX, 0.28);
    hg.strokePath();

    hg.fillStyle(INK_BG_HEX, 1);
    hg.fillPath();
    hg.lineStyle(3, CHALK_WHITE_HEX, 1);
    hg.strokePath();

    hg.lineStyle(1.3, gold, 0.78);
    hg.beginPath();
    hg.moveTo(hx, headY - dh * 0.56);
    hg.lineTo(hx + dw * 0.56, headY);
    hg.lineTo(hx, headY + dh * 0.56);
    hg.lineTo(hx - dw * 0.56, headY);
    hg.closePath();
    hg.strokePath();
  }
}
