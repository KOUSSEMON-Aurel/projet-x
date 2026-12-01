import Phaser from 'phaser';
import { createEmptyInput, type ActionInput } from '../core/input/InputState';

interface TouchButton {
  bg: Phaser.GameObjects.Arc;
  label: Phaser.GameObjects.Text;
  isDown: boolean;
  pointerId: number | null;
}

/**
 * Unified input layer combining keyboard, gamepad, and 6 multi-touch virtual buttons (960x540 HUD).
 */
export class InputController {
  private readonly scene: Phaser.Scene;
  private cursors!: Phaser.Types.Input.Keyboard.CursorKeys;
  private keyQ!: Phaser.Input.Keyboard.Key;
  private keyA!: Phaser.Input.Keyboard.Key;
  private keyD!: Phaser.Input.Keyboard.Key;
  private keyW!: Phaser.Input.Keyboard.Key;
  private keyZ!: Phaser.Input.Keyboard.Key;
  private keyS!: Phaser.Input.Keyboard.Key;
  private keyK!: Phaser.Input.Keyboard.Key;
  private keyL!: Phaser.Input.Keyboard.Key;
  private keyE!: Phaser.Input.Keyboard.Key;
  private keyF!: Phaser.Input.Keyboard.Key;
  private keyX!: Phaser.Input.Keyboard.Key;
  private keyJ!: Phaser.Input.Keyboard.Key;
  private keyEnter!: Phaser.Input.Keyboard.Key;
  private keyC!: Phaser.Input.Keyboard.Key;
  private keyI!: Phaser.Input.Keyboard.Key;
  private keyTab!: Phaser.Input.Keyboard.Key;
  private keyM!: Phaser.Input.Keyboard.Key;
  private keyEsc!: Phaser.Input.Keyboard.Key;
  private keyF3!: Phaser.Input.Keyboard.Key;

  private prevJump = false;
  private prevDash = false;
  private prevPower = false;
  private prevAttack = false;
  private prevJournal = false;
  private prevMap = false;
  private prevMenu = false;
  private prevDebug = false;

  private touchLeft!: TouchButton;
  private touchRight!: TouchButton;
  private touchJump!: TouchButton;
  private touchAttack!: TouchButton;
  private touchDash!: TouchButton;
  private touchPower!: TouchButton;
  private touchVisible = false;

  constructor(scene: Phaser.Scene) {
    this.scene = scene;
    this.setupKeyboard();
    this.setupTouchControls();
  }

  private setupKeyboard(): void {
    const kb = this.scene.input.keyboard;
    if (!kb) return;
    this.cursors = kb.createCursorKeys();
    this.keyQ = kb.addKey(Phaser.Input.Keyboard.KeyCodes.Q);
    this.keyA = kb.addKey(Phaser.Input.Keyboard.KeyCodes.A);
    this.keyD = kb.addKey(Phaser.Input.Keyboard.KeyCodes.D);
    this.keyW = kb.addKey(Phaser.Input.Keyboard.KeyCodes.W);
    this.keyZ = kb.addKey(Phaser.Input.Keyboard.KeyCodes.Z);
    this.keyS = kb.addKey(Phaser.Input.Keyboard.KeyCodes.S);
    this.keyK = kb.addKey(Phaser.Input.Keyboard.KeyCodes.K);
    this.keyL = kb.addKey(Phaser.Input.Keyboard.KeyCodes.L);
    this.keyE = kb.addKey(Phaser.Input.Keyboard.KeyCodes.E);
    this.keyF = kb.addKey(Phaser.Input.Keyboard.KeyCodes.F);
    this.keyX = kb.addKey(Phaser.Input.Keyboard.KeyCodes.X);
    this.keyJ = kb.addKey(Phaser.Input.Keyboard.KeyCodes.J);
    this.keyEnter = kb.addKey(Phaser.Input.Keyboard.KeyCodes.ENTER);
    this.keyC = kb.addKey(Phaser.Input.Keyboard.KeyCodes.C);
    this.keyI = kb.addKey(Phaser.Input.Keyboard.KeyCodes.I);
    this.keyTab = kb.addKey(Phaser.Input.Keyboard.KeyCodes.TAB);
    this.keyM = kb.addKey(Phaser.Input.Keyboard.KeyCodes.M);
    this.keyEsc = kb.addKey(Phaser.Input.Keyboard.KeyCodes.ESC);
    this.keyF3 = kb.addKey(Phaser.Input.Keyboard.KeyCodes.F3);
  }

  private setupTouchControls(): void {
    this.scene.input.addPointer(2);
    const h = this.scene.scale.height;
    const w = this.scene.scale.width;

    this.touchLeft = this.createTouchButton(68, h - 64, 38, '◀');
    this.touchRight = this.createTouchButton(164, h - 64, 38, '▶');
    this.touchJump = this.createTouchButton(w - 68, h - 64, 38, '▲');
    this.touchAttack = this.createTouchButton(w - 164, h - 64, 38, '⚔');
    this.touchDash = this.createTouchButton(w - 68, h - 154, 34, '⚡');
    this.touchPower = this.createTouchButton(w - 164, h - 154, 34, '✦');

    const showTouch = this.scene.sys.game.device.input.touch;
    this.setTouchVisible(showTouch);

    this.scene.input.on('pointerdown', (pointer: Phaser.Input.Pointer) => {
      if (pointer.wasTouch && !this.touchVisible) {
        this.setTouchVisible(true);
      }
    });

    this.scene.input.on('pointerup', (pointer: Phaser.Input.Pointer) => {
      for (const btn of [
        this.touchLeft,
        this.touchRight,
        this.touchJump,
        this.touchAttack,
        this.touchDash,
        this.touchPower
      ]) {
        if (btn.pointerId === pointer.id) {
          btn.isDown = false;
          btn.pointerId = null;
          btn.bg.setFillStyle(0x1e293b, 0.55);
        }
      }
    });
  }

  private createTouchButton(x: number, y: number, radius: number, text: string): TouchButton {
    const bg = this.scene.add
      .circle(x, y, radius, 0x0f172a, 0.6)
      .setStrokeStyle(2, 0x38bdf8, 0.75)
      .setScrollFactor(0)
      .setDepth(100)
      .setInteractive();

    const label = this.scene.add
      .text(x, y, text, {
        fontFamily: 'monospace',
        fontSize: '20px',
        color: '#e2e8f0'
      })
      .setOrigin(0.5)
      .setScrollFactor(0)
      .setDepth(101);

    const btn: TouchButton = { bg, label, isDown: false, pointerId: null };

    bg.on('pointerdown', (pointer: Phaser.Input.Pointer) => {
      btn.isDown = true;
      btn.pointerId = pointer.id;
      bg.setFillStyle(0x38bdf8, 0.45);
    });

    bg.on('pointerout', (pointer: Phaser.Input.Pointer) => {
      if (btn.pointerId === pointer.id) {
        btn.isDown = false;
        btn.pointerId = null;
        bg.setFillStyle(0x0f172a, 0.6);
      }
    });

    return btn;
  }

  private setTouchVisible(visible: boolean): void {
    this.touchVisible = visible;
    for (const btn of [
      this.touchLeft,
      this.touchRight,
      this.touchJump,
      this.touchAttack,
      this.touchDash,
      this.touchPower
    ]) {
      btn.bg.setVisible(visible);
      btn.label.setVisible(visible);
    }
  }

  getHudObjects(): Phaser.GameObjects.GameObject[] {
    return [
      this.touchLeft.bg,
      this.touchLeft.label,
      this.touchRight.bg,
      this.touchRight.label,
      this.touchJump.bg,
      this.touchJump.label,
      this.touchAttack.bg,
      this.touchAttack.label,
      this.touchDash.bg,
      this.touchDash.label,
      this.touchPower.bg,
      this.touchPower.label
    ];
  }

  poll(): ActionInput {
    const out = createEmptyInput();
    const pad = this.scene.input.gamepad?.pad1;

    const kbLeft = Boolean(this.cursors?.left?.isDown || this.keyQ?.isDown || this.keyA?.isDown);
    const kbRight = Boolean(this.cursors?.right?.isDown || this.keyD?.isDown);
    const kbUp = Boolean(this.cursors?.up?.isDown || this.keyZ?.isDown || this.keyW?.isDown);
    const kbDown = Boolean(this.cursors?.down?.isDown || this.keyS?.isDown);
    const kbJump = Boolean(this.cursors?.space?.isDown || this.keyK?.isDown || kbUp);
    const kbDash = Boolean(this.cursors?.shift?.isDown || this.keyL?.isDown);
    const kbPower = Boolean(this.keyE?.isDown || this.keyF?.isDown);
    const kbAttack = Boolean(this.keyX?.isDown || this.keyJ?.isDown || this.keyEnter?.isDown);
    const kbJournal = Boolean(this.keyC?.isDown || this.keyI?.isDown || this.keyTab?.isDown);
    const kbMap = Boolean(this.keyM?.isDown);
    const kbMenu = Boolean(this.keyEsc?.isDown);
    const kbDebug = Boolean(this.keyF3?.isDown);

    const padLeft = Boolean(pad && (pad.left || pad.leftStick.x < -0.35));
    const padRight = Boolean(pad && (pad.right || pad.leftStick.x > 0.35));
    const padUp = Boolean(pad && (pad.up || pad.leftStick.y < -0.5));
    const padDown = Boolean(pad && (pad.down || pad.leftStick.y > 0.5));
    const padJump = Boolean(pad && pad.A);
    const padAttack = Boolean(pad && pad.X);
    const padDash = Boolean(pad && (pad.B || pad.R1));
    const padPower = Boolean(pad && (pad.Y || pad.L1));

    out.left = kbLeft || padLeft || this.touchLeft.isDown;
    out.right = kbRight || padRight || this.touchRight.isDown;
    out.up = kbUp || padUp;
    out.down = kbDown || padDown;
    out.jumpHeld = kbJump || padJump || this.touchJump.isDown;

    const dashHeld = kbDash || padDash || this.touchDash.isDown;
    const powerHeld = kbPower || padPower || this.touchPower.isDown;
    const attackHeld = kbAttack || padAttack || this.touchAttack.isDown;

    out.jumpJustPressed = out.jumpHeld && !this.prevJump;
    out.dashJustPressed = dashHeld && !this.prevDash;
    out.powerJustPressed = powerHeld && !this.prevPower;
    out.attackJustPressed = attackHeld && !this.prevAttack;
    out.journalJustPressed = kbJournal && !this.prevJournal;
    out.mapJustPressed = kbMap && !this.prevMap;
    out.menuJustPressed = kbMenu && !this.prevMenu;
    out.debugJustPressed = kbDebug && !this.prevDebug;

    this.prevJump = out.jumpHeld;
    this.prevDash = dashHeld;
    this.prevPower = powerHeld;
    this.prevAttack = attackHeld;
    this.prevJournal = kbJournal;
    this.prevMap = kbMap;
    this.prevMenu = kbMenu;
    this.prevDebug = kbDebug;

    return out;
  }
}
