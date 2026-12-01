import Phaser from 'phaser';
import { LocalSaveStore } from './LocalSaveStore';
import { SoundFX } from './SoundFX';
import { initVisualAssets, preloadPaintedAssets } from './VisualAssets';

interface MenuOption {
  label: string;
  enabled: boolean;
  action: () => void;
  textObj?: Phaser.GameObjects.Text;
}

export class TitleScene extends Phaser.Scene {
  private saveStore = new LocalSaveStore();
  private sfx = new SoundFX();
  private hasSave = false;
  private selectedIndex = 0;
  private options: MenuOption[] = [];

  private heroSprite!: Phaser.GameObjects.Image;
  private portalLeft!: Phaser.GameObjects.Image;
  private portalRight!: Phaser.GameObjects.Image;
  private fogBand!: Phaser.GameObjects.TileSprite;
  private crestGfx!: Phaser.GameObjects.Graphics;
  private menuGfx!: Phaser.GameObjects.Graphics;
  private controlsModal!: Phaser.GameObjects.Container;
  private showingControls = false;

  constructor() {
    super('TitleScene');
  }

  preload(): void {
    preloadPaintedAssets(this);
  }

  create(): void {
    initVisualAssets(this);
    this.hasSave = this.saveStore.hasSave();
    const saveSummary = this.hasSave ? this.saveStore.load() : null;

    this.input.keyboard?.on('keydown', () => this.sfx.unlock());
    this.input.on('pointerdown', () => this.sfx.unlock());

    const isWebGL = this.game.renderer.type === Phaser.WEBGL;
    if (isWebGL) {
      this.lights.enable().setAmbientColor(0x9fb3d9);
      this.lights.addLight(480, 224, 340, 0x38bdf8, 2.2);
      this.lights.addLight(185, 390, 260, 0xfbbf24, 1.8);
      this.lights.addLight(775, 390, 260, 0xfbbf24, 1.8);
    }

    // Full-luminosity painted gothic cathedral backdrop
    this.add.image(480, 270, 'bg-cathedral').setTint(0xdbeafe);

    // Ornate flanking painted gothic portals & sanctuary pedestals
    this.portalLeft = this.add.image(155, 395, 'portal-arch').setScale(1.05).setAlpha(0.88);
    this.portalRight = this.add.image(805, 395, 'portal-arch').setScale(1.05).setAlpha(0.88);
    if (isWebGL) {
      this.portalLeft.setLighting(true);
      this.portalRight.setLighting(true);
    }

    // Luminous diagonal volumetric god rays
    const ray1 = this.add
      .image(330, 230, 'god-ray')
      .setAngle(20)
      .setScale(1.3, 1)
      .setBlendMode(Phaser.BlendModes.ADD)
      .setAlpha(0.32);
    const ray2 = this.add
      .image(610, 220, 'god-ray')
      .setAngle(20)
      .setScale(1.5, 1)
      .setBlendMode(Phaser.BlendModes.ADD)
      .setAlpha(0.26);
    this.tweens.add({
      targets: [ray1, ray2],
      alpha: { from: 0.18, to: 0.36 },
      duration: 2800,
      yoyo: true,
      repeat: -1
    });

    // Smooth ground mist (zero oval artifacts)
    this.fogBand = this.add
      .tileSprite(480, 486, 960, 128, 'fog-band')
      .setBlendMode(Phaser.BlendModes.ADD)
      .setAlpha(0.65);

    // Luminous floating embers & cyan runes
    this.add.particles(480, 270, 'particle-spark', {
      x: { min: -470, max: 470 },
      y: { min: -260, max: 260 },
      speedY: { min: -24, max: -6 },
      speedX: { min: -10, max: 10 },
      scale: { start: 0.7, end: 0 },
      alpha: { start: 0.85, end: 0 },
      tint: [0x38bdf8, 0xfde047, 0xe0f2fe],
      lifespan: 4000,
      frequency: 70,
      blendMode: Phaser.BlendModes.ADD
    });

    this.crestGfx = this.add.graphics();
    this.menuGfx = this.add.graphics();

    // Central luminous Hero X centerpiece
    this.heroSprite = this.add.image(480, 222, 'hero-x-art').setScale(1.25);
    if (isWebGL) {
      this.heroSprite.setLighting(true);
      this.heroSprite.enableFilters();
      this.heroSprite.filters?.internal.addGlow(0x38bdf8, 3.2, 0, 1);
      Phaser.Actions.AddEffectBloom(this.cameras.main, {
        threshold: 0.75,
        blurRadius: 2,
        blurSteps: 3,
        blurQuality: 1,
        blendAmount: 0.45
      });
    }

    this.tweens.add({
      targets: this.heroSprite,
      y: 210,
      duration: 2000,
      ease: 'Sine.easeInOut',
      yoyo: true,
      repeat: -1
    });

    // Ornate Title Crest Typography
    this.add
      .text(480, 68, 'PROJET  X', {
        fontFamily: 'Georgia, "Times New Roman", serif',
        fontSize: '58px',
        color: '#f8fafc',
        stroke: '#091224',
        strokeThickness: 7
      })
      .setOrigin(0.5);

    this.add
      .text(480, 118, '✦   L’ÉQUATION  DES  RUINES   ✦', {
        fontFamily: 'Georgia, serif',
        fontSize: '15px',
        color: '#fde047',
        stroke: '#091224',
        strokeThickness: 3
      })
      .setOrigin(0.5);

    // Build interactive menu options
    this.options = [
      {
        label: 'Continuer le Voyage',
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
        label: 'Commandes & Règles',
        enabled: true,
        action: () => this.toggleControls(true)
      }
    ];
    this.selectedIndex = this.hasSave ? 0 : 1;

    this.options.forEach((opt, idx) => {
      const y = 342 + idx * 46;
      const txt = this.add
        .text(480, y, opt.label, {
          fontFamily: 'Georgia, serif',
          fontSize: '22px',
          color: opt.enabled ? '#f8fafc' : '#64748b',
          stroke: '#060b16',
          strokeThickness: 4
        })
        .setOrigin(0.5)
        .setDepth(10);

      if (opt.enabled) {
        txt
          .setInteractive({ useHandCursor: true })
          .on('pointerover', () => {
            if (this.showingControls) return;
            this.selectedIndex = idx;
            this.sfx.rotate();
            this.refreshMenu();
          })
          .on('pointerdown', () => {
            if (this.showingControls) return;
            this.selectedIndex = idx;
            this.sfx.portal();
            opt.action();
          });
      }
      opt.textObj = txt;
    });

    if (saveSummary) {
      this.add
        .text(
          480,
          496,
          `Sauvegarde active · Pouvoirs : ${saveSummary.unlockedAbilities.length}/5 · Gardiens : ${saveSummary.defeatedBosses.length}/4 · Carnet : ${saveSummary.discoveredJournal.length}/11`,
          {
            fontFamily: 'Georgia, serif',
            fontSize: '13px',
            color: '#bae6fd',
            stroke: '#060b16',
            strokeThickness: 3
          }
        )
        .setOrigin(0.5);
    } else {
      this.add
        .text(480, 496, 'Explorez par l’observation · Aucune explication imposée', {
          fontFamily: 'Georgia, serif',
          fontSize: '13px',
          color: '#cbd5e1',
          stroke: '#060b16',
          strokeThickness: 3
        })
        .setOrigin(0.5);
    }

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
      .rectangle(480, 270, 960, 540, 0x030610, 0.78)
      .setInteractive()
      .on('pointerdown', () => this.toggleControls(false));
    const card = this.add
      .rectangle(480, 270, 640, 360, 0x0b1326, 0.97)
      .setStrokeStyle(2, 0xfbbf24, 0.85);
    const title = this.add
      .text(480, 120, '✦  COMMANDES & ESPRIT DU MONDE  ✦', {
        fontFamily: 'Georgia, serif',
        fontSize: '20px',
        color: '#fde047'
      })
      .setOrigin(0.5);
    const body = this.add
      .text(
        480,
        274,
        [
          'Déplacement & Visée     ← → ↑ ↓   ou   Q D Z S / A D W S',
          'Saut (hauteur variable)  Espace / K        (Manette : A)',
          'Esquive (Dash spectral)  Shift / L         (Manette : B / R1)',
          'Attaque (4 directions)   X / J / Entrée    (Manette : X)',
          'Pouvoir contextuel       E / F             (Manette : Y / L1)',
          'Carte / Carnet / Menu    M  ·  Tab / C  ·  Échap',
          '',
          'Observez les motifs du monde : chaque Stèle découverte',
          'éveille un pouvoir qui ouvre de nouveaux passages à l’Origine.'
        ].join('\n'),
        {
          fontFamily: 'monospace',
          fontSize: '13.5px',
          color: '#e2e8f0',
          lineSpacing: 7,
          align: 'center'
        }
      )
      .setOrigin(0.5);
    const closeHint = this.add
      .text(480, 422, 'Cliquez ou appuyez sur Entrée / Échap pour revenir', {
        fontFamily: 'Georgia, serif',
        fontSize: '13px',
        color: '#7dd3fc'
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
    this.sfx.rotate();
  }

  private moveSelection(delta: number): void {
    if (this.showingControls) return;
    for (let step = 0; step < this.options.length; step++) {
      this.selectedIndex = (this.selectedIndex + delta + this.options.length) % this.options.length;
      if (this.options[this.selectedIndex].enabled) break;
    }
    this.sfx.rotate();
    this.refreshMenu();
  }

  private confirmSelection(): void {
    if (this.showingControls) {
      this.toggleControls(false);
      return;
    }
    const opt = this.options[this.selectedIndex];
    if (opt && opt.enabled) {
      this.sfx.portal();
      opt.action();
    }
  }

  private refreshMenu(): void {
    const g = this.menuGfx;
    g.clear();

    // Ornate divider lines under title
    g.lineStyle(1.5, 0xfbbf24, 0.65);
    g.lineBetween(270, 140, 456, 140);
    g.lineBetween(504, 140, 690, 140);
    g.fillStyle(0x38bdf8, 0.95);
    g.fillCircle(480, 140, 4);

    this.options.forEach((opt, idx) => {
      const y = 342 + idx * 46;
      const selected = idx === this.selectedIndex;
      if (selected) {
        // Luminous ornate selection plaque
        g.fillStyle(0x0f1d3a, 0.82);
        g.fillRoundedRect(320, y - 18, 320, 36, 6);
        g.lineStyle(1.8, 0xfde047, 0.95);
        g.strokeRoundedRect(320, y - 18, 320, 36, 6);
        // Diamond filigree tips
        g.fillStyle(0x38bdf8, 1);
        g.fillCircle(336, y, 3.5);
        g.fillCircle(624, y, 3.5);
      } else {
        g.fillStyle(0x070d1c, 0.52);
        g.fillRoundedRect(340, y - 16, 280, 32, 6);
        g.lineStyle(1, 0x334155, 0.6);
        g.strokeRoundedRect(340, y - 16, 280, 32, 6);
      }

      if (opt.textObj) {
        opt.textObj.setColor(!opt.enabled ? '#475569' : selected ? '#fef08a' : '#e2e8f0');
        opt.textObj.setScale(selected ? 1.05 : 1.0);
      }
    });
  }

  update(time: number, delta: number): void {
    this.fogBand.tilePositionX += delta * 0.022;

    // Luminous double astrolabe rings behind Hero X
    const g = this.crestGfx;
    g.clear();
    const cx = 480;
    const cy = this.heroSprite.y;
    const t = time * 0.0007;

    g.fillStyle(0x38bdf8, 0.08 + Math.sin(time * 0.003) * 0.02);
    g.fillCircle(cx, cy, 98);

    g.lineStyle(1.6, 0xfbbf24, 0.5);
    g.strokeCircle(cx, cy, 88);
    g.lineStyle(1.2, 0x38bdf8, 0.45);
    g.strokeCircle(cx, cy, 68);

    for (let i = 0; i < 8; i++) {
      const a = t + (i * Math.PI) / 4;
      g.lineStyle(1.3, 0xfde047, 0.45);
      g.lineBetween(
        cx + Math.cos(a) * 68,
        cy + Math.sin(a) * 68,
        cx + Math.cos(a) * 88,
        cy + Math.sin(a) * 88
      );
    }
  }
}
