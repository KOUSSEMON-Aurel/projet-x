import Phaser from 'phaser';
import { LocalSaveStore } from './LocalSaveStore';
import { initVisualAssets, preloadBlenderSprites } from './VisualAssets';

export class TitleScene extends Phaser.Scene {
  private saveStore = new LocalSaveStore();
  private hasSave = false;
  private selectedIndex = 0;
  private continueText!: Phaser.GameObjects.Text;
  private newGameText!: Phaser.GameObjects.Text;
  private bgMid!: Phaser.GameObjects.TileSprite;
  private heroSprite!: Phaser.GameObjects.Sprite;

  constructor() {
    super('TitleScene');
  }

  preload(): void {
    preloadBlenderSprites(this);
  }

  create(): void {
    initVisualAssets(this);
    this.hasSave = this.saveStore.hasSave();
    this.selectedIndex = this.hasSave ? 0 : 1;

    this.add.image(480, 270, 'bg-far');
    this.bgMid = this.add.tileSprite(480, 270, 960, 540, 'bg-mid').setAlpha(0.75);

    this.add.particles(480, 270, 'particle-spark', {
      x: { min: -460, max: 460 },
      y: { min: -250, max: 250 },
      speedY: { min: -16, max: -4 },
      speedX: { min: -6, max: 6 },
      scale: { start: 0.45, end: 0 },
      alpha: { start: 0.45, end: 0 },
      tint: [0x38bdf8, 0xfde047],
      lifespan: 3600,
      frequency: 120
    });

    const ring = this.add.circle(480, 222, 66, 0x38bdf8, 0.08).setStrokeStyle(1.5, 0x38bdf8, 0.35);
    this.tweens.add({
      targets: ring,
      scale: { from: 0.96, to: 1.06 },
      alpha: { from: 0.25, to: 0.55 },
      duration: 1800,
      yoyo: true,
      repeat: -1
    });

    this.heroSprite = this.add.sprite(480, 222, 'hero-x').setScale(2.3).play('x-idle');

    if (this.game.renderer.type === Phaser.WEBGL) {
      this.heroSprite.enableFilters();
      this.heroSprite.filters?.internal.addGlow(0x38bdf8, 2.5, 0, 1);
      Phaser.Actions.AddEffectBloom(this.cameras.main, {
        threshold: 0.78,
        blurRadius: 2,
        blurSteps: 3,
        blurQuality: 1,
        blendAmount: 0.35
      });
      this.cameras.main.filters.external.addVignette(0.5, 0.5, 0.48, 0.36);
    }

    this.add
      .text(480, 82, 'PROJET X', {
        fontFamily: 'monospace',
        fontSize: '46px',
        color: '#e0f2fe'
      })
      .setOrigin(0.5);

    this.add
      .text(480, 126, 'METROIDVANIA MATHÉMATIQUE · RUINES GÉOMÉTRIQUES', {
        fontFamily: 'monospace',
        fontSize: '13px',
        color: '#94a3b8'
      })
      .setOrigin(0.5);

    this.continueText = this.add
      .text(480, 336, 'Continuer', {
        fontFamily: 'monospace',
        fontSize: '20px',
        color: this.hasSave ? '#e2e8f0' : '#475569'
      })
      .setOrigin(0.5);

    if (this.hasSave) {
      this.continueText.setInteractive({ useHandCursor: true }).on('pointerdown', () => {
        this.startContinue();
      });
    }

    this.newGameText = this.add
      .text(480, 382, 'Nouvelle Partie', {
        fontFamily: 'monospace',
        fontSize: '20px',
        color: '#e2e8f0'
      })
      .setOrigin(0.5)
      .setInteractive({ useHandCursor: true })
      .on('pointerdown', () => {
        this.startNewGame();
      });

    this.add
      .text(480, 492, 'Entrée / Espace : Valider · ↑ ↓ : Choisir', {
        fontFamily: 'monospace',
        fontSize: '13px',
        color: '#64748b'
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
      this.continueText.setText(this.selectedIndex === 0 ? '▶ Continuer' : '  Continuer');
      this.continueText.setColor(this.selectedIndex === 0 ? '#fde047' : '#e2e8f0');
    } else {
      this.continueText.setText('  Continuer');
      this.continueText.setColor('#475569');
    }
    this.newGameText.setText(this.selectedIndex === 1 ? '▶ Nouvelle Partie' : '  Nouvelle Partie');
    this.newGameText.setColor(this.selectedIndex === 1 ? '#fde047' : '#e2e8f0');
  }

  update(_time: number, delta: number): void {
    this.bgMid.tilePositionX += delta * 0.015;
  }
}
