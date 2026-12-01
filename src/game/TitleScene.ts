import Phaser from 'phaser';
import { LocalSaveStore } from './LocalSaveStore';

export class TitleScene extends Phaser.Scene {
  private saveStore = new LocalSaveStore();
  private hasSave = false;
  private selectedIndex = 0;
  private continueText!: Phaser.GameObjects.Text;
  private newGameText!: Phaser.GameObjects.Text;
  private gfx!: Phaser.GameObjects.Graphics;

  constructor() {
    super('TitleScene');
  }

  create(): void {
    this.hasSave = this.saveStore.hasSave();
    this.selectedIndex = this.hasSave ? 0 : 1;

    this.gfx = this.add.graphics();

    this.add
      .text(240, 56, 'PROJET X', {
        fontFamily: 'monospace',
        fontSize: '26px',
        color: '#38bdf8'
      })
      .setOrigin(0.5);

    this.add
      .text(240, 84, 'Metroidvania mathématique', {
        fontFamily: 'monospace',
        fontSize: '10px',
        color: '#94a3b8'
      })
      .setOrigin(0.5);

    this.continueText = this.add
      .text(240, 152, 'Continuer', {
        fontFamily: 'monospace',
        fontSize: '13px',
        color: this.hasSave ? '#e2e8f0' : '#475569'
      })
      .setOrigin(0.5);

    if (this.hasSave) {
      this.continueText.setInteractive({ useHandCursor: true }).on('pointerdown', () => {
        this.startContinue();
      });
    }

    this.newGameText = this.add
      .text(240, 182, 'Nouvelle Partie', {
        fontFamily: 'monospace',
        fontSize: '13px',
        color: '#e2e8f0'
      })
      .setOrigin(0.5)
      .setInteractive({ useHandCursor: true })
      .on('pointerdown', () => {
        this.startNewGame();
      });

    this.add
      .text(240, 236, 'Entrée / Espace : Valider · ↑ ↓ : Choisir', {
        fontFamily: 'monospace',
        fontSize: '9px',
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

  update(time: number): void {
    const g = this.gfx;
    g.clear();

    // Decorative geometric rotating X emblem
    const cx = 240;
    const cy = 114;
    const angle = time * 0.0012;
    const r = 14;
    g.lineStyle(1.2, 0x1e293b, 0.9);
    g.strokeCircle(cx, cy, 20);
    g.lineStyle(2.2, 0x38bdf8, 0.9);
    g.lineBetween(
      cx + Math.cos(angle) * r,
      cy + Math.sin(angle) * r,
      cx - Math.cos(angle) * r,
      cy - Math.sin(angle) * r
    );
    g.lineBetween(
      cx + Math.cos(angle + Math.PI / 2) * r,
      cy + Math.sin(angle + Math.PI / 2) * r,
      cx - Math.cos(angle + Math.PI / 2) * r,
      cy - Math.sin(angle + Math.PI / 2) * r
    );
  }
}
