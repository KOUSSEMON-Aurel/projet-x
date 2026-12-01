import Phaser from 'phaser';
import { PlayScene } from './game/PlayScene';
import { TitleScene } from './game/TitleScene';

new Phaser.Game({
  type: Phaser.AUTO,
  parent: 'app',
  width: 480,
  height: 270,
  backgroundColor: '#0b0d14',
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
