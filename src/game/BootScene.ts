import Phaser from 'phaser';

export class BootScene extends Phaser.Scene {
  constructor() {
    super('BootScene');
  }

  create(): void {
    const { width, height } = this.scale;

    const g = this.add.graphics();
    g.lineStyle(2, 0x38bdf8, 1);
    const cx = width / 2;
    const cy = height / 2;
    g.lineBetween(cx - 12, cy - 16, cx + 12, cy + 16);
    g.lineBetween(cx + 12, cy - 16, cx - 12, cy + 16);

    this.add
      .text(cx, cy + 36, 'Projet X — Phaser 4 prêt', {
        fontFamily: 'monospace',
        fontSize: '14px',
        color: '#e2e8f0'
      })
      .setOrigin(0.5);
  }
}
