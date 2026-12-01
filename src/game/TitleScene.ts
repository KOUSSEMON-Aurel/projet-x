import Phaser from 'phaser';
import { LocalSaveStore } from './LocalSaveStore';
import { initVisualAssets, preloadPaintedAssets } from './VisualAssets';

export class TitleScene extends Phaser.Scene {
  private saveStore = new LocalSaveStore();
  private hasSave = false;
  private selectedIndex = 0;
  private continueText!: Phaser.GameObjects.Text;
  private newGameText!: Phaser.GameObjects.Text;
  private heroSprite!: Phaser.GameObjects.Image;
  private fogBand!: Phaser.GameObjects.TileSprite;
  private runeGfx!: Phaser.GameObjects.Graphics;
  private heroLight: Phaser.GameObjects.Light | null = null;

  constructor() {
    super('TitleScene');
  }

  preload(): void {
    preloadPaintedAssets(this);
  }

  create(): void {
    initVisualAssets(this);
    this.hasSave = this.saveStore.hasSave();
    this.selectedIndex = this.hasSave ? 0 : 1;

    const isWebGL = this.game.renderer.type === Phaser.WEBGL;
    if (isWebGL) {
      this.lights.enable().setAmbientColor(0x5a7099);
      this.heroLight = this.lights.addLight(480, 232, 340, 0x38bdf8, 2.4);
      this.lights.addLight(180, 340, 260, 0xfbbf24, 1.3);
      this.lights.addLight(780, 340, 260, 0xfbbf24, 1.3);
    }

    const bg = this.add.image(480, 270, 'bg-cathedral');
    if (isWebGL) bg.setLighting(true);

    // Volumetric god rays
    const ray1 = this.add
      .image(340, 220, 'god-ray')
      .setAngle(22)
      .setBlendMode(Phaser.BlendModes.ADD)
      .setAlpha(0.22);
    const ray2 = this.add
      .image(610, 210, 'god-ray')
      .setAngle(22)
      .setScale(1.25, 1)
      .setBlendMode(Phaser.BlendModes.ADD)
      .setAlpha(0.16);
    this.tweens.add({
      targets: [ray1, ray2],
      alpha: { from: 0.12, to: 0.28 },
      duration: 2600,
      yoyo: true,
      repeat: -1
    });

    this.fogBand = this.add
      .tileSprite(480, 488, 960, 128, 'fog-band')
      .setBlendMode(Phaser.BlendModes.ADD)
      .setAlpha(0.5);

    this.add.particles(480, 270, 'particle-spark', {
      x: { min: -460, max: 460 },
      y: { min: -250, max: 250 },
      speedY: { min: -18, max: -4 },
      speedX: { min: -8, max: 8 },
      scale: { start: 0.55, end: 0 },
      alpha: { start: 0.65, end: 0 },
      tint: [0x38bdf8, 0xfde047, 0xc084fc],
      lifespan: 3800,
      frequency: 95,
      blendMode: Phaser.BlendModes.ADD
    });

    this.runeGfx = this.add.graphics();
    this.heroSprite = this.add.image(480, 232, 'hero-x-art').setScale(1.15);
    if (isWebGL) {
      this.heroSprite.setLighting(true);
      this.heroSprite.enableFilters();
      this.heroSprite.filters?.internal.addGlow(0x38bdf8, 3, 0, 1);
      Phaser.Actions.AddEffectBloom(this.cameras.main, {
        threshold: 0.76,
        blurRadius: 2,
        blurSteps: 3,
        blurQuality: 1,
        blendAmount: 0.42
      });
      this.cameras.main.filters.external.addVignette(0.5, 0.5, 0.46, 0.42);
    }

    this.tweens.add({
      targets: this.heroSprite,
      y: 222,
      duration: 1800,
      ease: 'Sine.easeInOut',
      yoyo: true,
      repeat: -1
    });

    this.add
      .text(480, 74, 'PROJET X', {
        fontFamily: 'Georgia, serif',
        fontSize: '54px',
        color: '#f0f9ff',
        stroke: '#040711',
        strokeThickness: 6
      })
      .setOrigin(0.5);

    this.add
      .text(480, 122, 'RUINES GÉOMÉTRIQUES · METROIDVANIA MATHÉMATIQUE', {
        fontFamily: 'monospace',
        fontSize: '13px',
        color: '#cbd5e1'
      })
      .setOrigin(0.5);

    this.continueText = this.add
      .text(480, 356, 'Continuer', {
        fontFamily: 'Georgia, serif',
        fontSize: '23px',
        color: this.hasSave ? '#f8fafc' : '#475569',
        stroke: '#040711',
        strokeThickness: 4
      })
      .setOrigin(0.5);

    if (this.hasSave) {
      this.continueText.setInteractive({ useHandCursor: true }).on('pointerdown', () => {
        this.startContinue();
      });
    }

    this.newGameText = this.add
      .text(480, 404, 'Nouvelle Partie', {
        fontFamily: 'Georgia, serif',
        fontSize: '23px',
        color: '#f8fafc',
        stroke: '#040711',
        strokeThickness: 4
      })
      .setOrigin(0.5)
      .setInteractive({ useHandCursor: true })
      .on('pointerdown', () => {
        this.startNewGame();
      });

    this.add
      .text(480, 504, 'Entrée / Espace : Valider · ↑ ↓ : Choisir', {
        fontFamily: 'monospace',
        fontSize: '12px',
        color: '#94a3b8'
      })
      .setOrigin(0.5);

    const kb = this.input.keyboard;
    kb?.on('keydown-UP', () => this.moveSelection(-1));
    kb?.on('keydown-W', () => this.moveSelection(-1));
    kb?.on('keydown-Z', () => this.moveSelection(-1));
    kb?.on('keydown-DOWN', () => this.moveSelection(1));
    kb?.on('keydown-S', () => this.moveSelection(1));
    kb?.on('keydown-ENTER', () => this.confirmSelection());
    kb?.on('keydown-SPACE', () => this.confirmSelection());

    this.refreshButtons();
  }

  private moveSelection(delta: number): void {
    if (!this.hasSave) {
      this.selectedIndex = 1;
    } else {
      this.selectedIndex = (this.selectedIndex + delta + 2) % 2;
    }
    this.refreshButtons();
  }

  private confirmSelection(): void {
    if (this.selectedIndex === 0 && this.hasSave) {
      this.startContinue();
    } else {
      this.startNewGame();
    }
  }

  private startContinue(): void {
    this.scene.start('PlayScene');
  }

  private startNewGame(): void {
    this.saveStore.clear();
    this.scene.start('PlayScene');
  }

  private refreshButtons(): void {
    if (this.hasSave) {
      this.continueText.setText(this.selectedIndex === 0 ? '✦ Continuer ✦' : 'Continuer');
      this.continueText.setColor(this.selectedIndex === 0 ? '#fde047' : '#e2e8f0');
    } else {
      this.continueText.setText('Continuer');
      this.continueText.setColor('#475569');
    }
    this.newGameText.setText(this.selectedIndex === 1 ? '✦ Nouvelle Partie ✦' : 'Nouvelle Partie');
    this.newGameText.setColor(this.selectedIndex === 1 ? '#fde047' : '#e2e8f0');
  }

  update(time: number, delta: number): void {
    this.fogBand.tilePositionX += delta * 0.02;
    if (this.heroLight) {
      this.heroLight.intensity = 2.1 + Math.sin(time * 0.003) * 0.35;
    }

    // Living geometric astrolabe ring rotating behind X
    const g = this.runeGfx;
    g.clear();
    const cx = 480;
    const cy = this.heroSprite.y;
    const t = time * 0.0007;
    g.lineStyle(1.4, 0xfbbf24, 0.32);
    g.strokeCircle(cx, cy, 84);
    g.lineStyle(1.1, 0x38bdf8, 0.28);
    g.strokeCircle(cx, cy, 66);
    for (let i = 0; i < 4; i++) {
      const a0 = t + (i * Math.PI) / 2;
      const a1 = t + ((i + 1) * Math.PI) / 2;
      g.lineStyle(1.3, 0xfbbf24, 0.35);
      g.lineBetween(
        cx + Math.cos(a0) * 84,
        cy + Math.sin(a0) * 84,
        cx + Math.cos(a1) * 84,
        cy + Math.sin(a1) * 84
      );
    }
  }
}
