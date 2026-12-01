import Phaser from 'phaser';
import { PlayScene } from './game/PlayScene';
import { TitleScene } from './game/TitleScene';

new Phaser.Game({
  type: Phaser.AUTO,
  parent: 'app',
  width: 960,
  height: 540,
  backgroundColor: '#040711',
  antialias: true,
  pixelArt: false,
  input: {
    gamepad: true,
    activePointers: 3
  },
  scale: {
    mode: Phaser.Scale.FIT,
    autoCenter: Phaser.Scale.CENTER_BOTH
  },
  scene: [TitleScene, PlayScene]
});
