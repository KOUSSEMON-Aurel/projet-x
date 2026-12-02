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

/**
 * V2 Minimalist Vector Title Scene (1C — Encre, Craie & Focus)
 * Zero painted PNGs, zero cathedral clutter, pure matte obsidian #07090F + chalk white + pale gold accent.
 */
export class TitleScene extends Phaser.Scene {
  private readonly saveStore = new ContinuumSaveStore();
  private readonly audio = new MathAudioEngine();
  private hasSave = false;
  private selectedIndex = 0;
  private options: MenuItem[] = [];
  private showingControls = false;

  private bgGfx!: Phaser.GameObjects.Graphics;
  private menuGfx!: Phaser.GameObjects.Graphics;
  private controlsModal!: Phaser.GameObjects.Container;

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

    this.bgGfx = this.add.graphics().setDepth(0);
    this.menuGfx = this.add.graphics().setDepth(5);

    this.add
      .text(480, 74, 'PROJET  X', {
        fontFamily: 'Georgia, "Times New Roman", serif',
        fontSize: '54px',
        color: CHALK_WHITE_CSS
      })
      .setOrigin(0.5)
      .setDepth(10);

    this.add
      .text(480, 122, 'É V E I L   ·   A L G È B R E', {
        fontFamily: 'Georgia, serif',
        fontSize: '13px',
        color: DOMAIN_REGISTRY.algebra.accentCss
      })
      .setOrigin(0.5)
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
      const y = 342 + idx * 44;
      const txt = this.add
        .text(480, y, opt.label, {
          fontFamily: 'Georgia, serif',
          fontSize: '20px',
          color: opt.enabled ? CHALK_WHITE_CSS : '#475569'
        })
        .setOrigin(0.5)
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
      ? `Sceaux éveillés : ${save.awakenedDomains.length} / 4   ·   Carnet : ${save.discoveredNotebook.length}   ·   Salles : ${save.visitedScreens.length} / 5`
      : 'Démo Phase 0 · 5 écrans continus · Zéro tutoriel textuel';

    this.add
      .text(480, 496, footerText, {
        fontFamily: 'Georgia, serif',
        fontSize: '12px',
        color: '#94A3B8'
      })
      .setOrigin(0.5)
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
      .rectangle(480, 270, 960, 540, INK_BG_HEX, 0.86)
      .setInteractive()
      .on('pointerdown', () => this.toggleControls(false));
    const card = this.add
      .rectangle(480, 270, 740, 360, INK_BG_HEX, 0.98)
      .setStrokeStyle(1.5, CHALK_WHITE_HEX, 0.85);
    const title = this.add
      .text(480, 122, 'COMMANDES  ·  4 VERBES DÉDIÉS', {
        fontFamily: 'Georgia, serif',
        fontSize: '18px',
        color: DOMAIN_REGISTRY.algebra.accentCss
      })
      .setOrigin(0.5);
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
          'Impulsion              E (ou pouce souris)    U / V               Y / Triangle',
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
      .setOrigin(0.5);
    const closeHint = this.add
      .text(480, 424, 'Cliquez ou appuyez sur Échap / Entrée', {
        fontFamily: 'Georgia, serif',
        fontSize: '12px',
        color: '#94A3B8'
      })
      .setOrigin(0.5);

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

    this.options.forEach((opt, idx) => {
      const y = 342 + idx * 44;
      const selected = idx === this.selectedIndex;
      if (selected) {
        g.lineStyle(1.4, gold, 0.9);
        g.lineBetween(350, y + 15, 610, y + 15);
        // Minimalist hollow diamond selector tips
        g.lineStyle(1.4, CHALK_WHITE_HEX, 0.95);
        for (const sx of [340, 620]) {
          g.beginPath();
          g.moveTo(sx, y - 4);
          g.lineTo(sx + 4, y);
          g.lineTo(sx, y + 4);
          g.lineTo(sx - 4, y);
          g.closePath();
          g.strokePath();
        }
      }
      if (opt.textObj) {
        opt.textObj.setColor(
          !opt.enabled ? '#475569' : selected ? DOMAIN_REGISTRY.algebra.accentCss : CHALK_WHITE_CSS
        );
      }
    });
  }

  update(time: number): void {
    const g = this.bgGfx;
    g.clear();

    const t = time * 0.001;
    const cx = 480;
    const cy = 226;
    const gold = DOMAIN_REGISTRY.algebra.accentHex;

    // Monumental 1B/1C subtle geometric parallax compass & balance arcs (14% opacity)
    g.lineStyle(1.2, CHALK_WHITE_HEX, 0.14);
    g.strokeCircle(cx, cy, 170);
    g.strokeCircle(cx, cy, 92);
    g.lineBetween(110, cy, 850, cy);
    g.lineBetween(cx, 136, cx, 316);

    g.lineStyle(1.2, gold, 0.18);
    g.strokeCircle(cx, cy, 130);
    const rot = t * 0.22;
    for (let i = 0; i < 4; i++) {
      const a = rot + (i * Math.PI) / 2;
      g.lineBetween(
        cx + Math.cos(a) * 92,
        cy + Math.sin(a) * 92,
        cx + Math.cos(a) * 130,
        cy + Math.sin(a) * 130
      );
    }

    // Centerpiece: Procedural Hero 2B Silhouette + Hollow Diamond Core (◇)
    const bob = Math.sin(t * 2.4) * 5;
    const hy = cy + bob;

    // Ink body outline
    g.fillStyle(0x03050a, 1);
    g.beginPath();
    g.moveTo(cx - 12, hy - 4);
    g.lineTo(cx + 12, hy - 4);
    g.lineTo(cx + 9, hy + 18);
    g.lineTo(cx + 14, hy + 42);
    g.lineTo(cx, hy + 24);
    g.lineTo(cx - 14, hy + 42);
    g.lineTo(cx - 9, hy + 18);
    g.closePath();
    g.fillPath();
    g.lineStyle(1.6, CHALK_WHITE_HEX, 0.85);
    g.strokePath();

    // Floating [ ] algebra hints gently breathing around torso
    const bSpread = 28 + Math.sin(t * 2) * 2;
    g.lineStyle(1.5, gold, 0.55);
    g.lineBetween(cx - bSpread, hy - 6, cx - bSpread - 6, hy - 6);
    g.lineBetween(cx - bSpread - 6, hy - 6, cx - bSpread - 6, hy + 14);
    g.lineBetween(cx - bSpread - 6, hy + 14, cx - bSpread, hy + 14);
    g.lineBetween(cx + bSpread, hy - 6, cx + bSpread + 6, hy - 6);
    g.lineBetween(cx + bSpread + 6, hy - 6, cx + bSpread + 6, hy + 14);
    g.lineBetween(cx + bSpread + 6, hy + 14, cx + bSpread, hy + 14);

    // Iconic Hollow Diamond Core (◇)
    g.fillStyle(INK_BG_HEX, 1);
    g.beginPath();
    g.moveTo(cx, hy - 34);
    g.lineTo(cx + 14, hy - 18);
    g.lineTo(cx, hy - 2);
    g.lineTo(cx - 14, hy - 18);
    g.closePath();
    g.fillPath();
    g.lineStyle(2.4, CHALK_WHITE_HEX, 1);
    g.strokePath();
    g.lineStyle(1, gold, 0.65);
    g.beginPath();
    g.moveTo(cx, hy - 26);
    g.lineTo(cx + 8, hy - 18);
    g.lineTo(cx, hy - 10);
    g.lineTo(cx - 8, hy - 18);
    g.closePath();
    g.strokePath();
  }
}
