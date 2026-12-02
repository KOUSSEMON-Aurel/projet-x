import Phaser from 'phaser';
import { CHALK_WHITE_HEX, INK_BG_HEX } from '../core/domains/DomainTypes';
import { createEmptyInput, type ActionInput } from '../core/input/InputState';

interface TouchButton {
  bg: Phaser.GameObjects.Arc;
  label: Phaser.GameObjects.Text;
  isDown: boolean;
  pointerId: number | null;
}

/**
 * Unified V2 Input Layer supporting:
 * - PC Clavier + Souris (physical WASD/ZQSD, Space, Shift, LMB Attack, RMB Parry, E/Side Impulse, F/A(AZERTY) Construct)
 * - PC 100% Clavier (Arrows, Space/W(AZERTY), Shift/L, J/X, K/C, U/V, I/F, Tab/M)
 * - Gamepad (Stick/D-Pad, A Jump, B/R1 Dash, X Attack, LB/L1 Parry, Y Impulse, RT/R2 Construct, Select Carnet)
 * - Multi-touch crisp monochrome buttons (auto-shown on touch devices)
 * Zero latency (0 ms) between Impulse (3C) and Construction (3B).
 */
export class InputController {
  private readonly scene: Phaser.Scene;
  private readonly codesDown = new Set<string>();
  private mouseLeftDown = false;
  private mouseRightDown = false;
  private mouseSideDown = false;

  private prevJump = false;
  private prevDash = false;
  private prevAttack = false;
  private prevParry = false;
  private prevImpulse = false;
  private prevConstruct = false;
  private prevJournal = false;
  private prevMap = false;
  private prevMenu = false;
  private prevDebug = false;

  private touchButtons: TouchButton[] = [];
  private touchLeft!: TouchButton;
  private touchRight!: TouchButton;
  private touchJump!: TouchButton;
  private touchAttack!: TouchButton;
  private touchParry!: TouchButton;
  private touchImpulse!: TouchButton;
  private touchConstruct!: TouchButton;
  private touchDash!: TouchButton;
  private touchVisible = false;

  private readonly onKeyDown: (e: KeyboardEvent) => void;
  private readonly onKeyUp: (e: KeyboardEvent) => void;
  private readonly onMouseDown: (e: MouseEvent) => void;
  private readonly onMouseUp: (e: MouseEvent) => void;
  private readonly onContextMenu: (e: MouseEvent) => void;
  private readonly onBlur: () => void;

  constructor(scene: Phaser.Scene) {
    this.scene = scene;

    this.onKeyDown = (e: KeyboardEvent) => {
      if (e.code === 'Tab' || e.code === 'Space' || e.code.startsWith('Arrow')) {
        e.preventDefault();
      }
      this.codesDown.add(e.code);
    };
    this.onKeyUp = (e: KeyboardEvent) => {
      this.codesDown.delete(e.code);
    };
    this.onMouseDown = (e: MouseEvent) => {
      if (this.touchVisible) return;
      if (e.button === 0) this.mouseLeftDown = true;
      if (e.button === 2) this.mouseRightDown = true;
      if (e.button === 3 || e.button === 4) this.mouseSideDown = true;
    };
    this.onMouseUp = (e: MouseEvent) => {
      if (e.button === 0) this.mouseLeftDown = false;
      if (e.button === 2) this.mouseRightDown = false;
      if (e.button === 3 || e.button === 4) this.mouseSideDown = false;
    };
    this.onContextMenu = (e: MouseEvent) => {
      e.preventDefault();
    };
    this.onBlur = () => {
      this.codesDown.clear();
      this.mouseLeftDown = false;
      this.mouseRightDown = false;
      this.mouseSideDown = false;
    };

    window.addEventListener('keydown', this.onKeyDown);
    window.addEventListener('keyup', this.onKeyUp);
    window.addEventListener('blur', this.onBlur);

    const canvas = scene.game.canvas;
    canvas.addEventListener('mousedown', this.onMouseDown);
    window.addEventListener('mouseup', this.onMouseUp);
    canvas.addEventListener('contextmenu', this.onContextMenu);

    scene.events.once(Phaser.Scenes.Events.SHUTDOWN, () => this.destroy());
    scene.events.once(Phaser.Scenes.Events.DESTROY, () => this.destroy());

    this.setupTouchControls();
  }

  destroy(): void {
    window.removeEventListener('keydown', this.onKeyDown);
    window.removeEventListener('keyup', this.onKeyUp);
    window.removeEventListener('blur', this.onBlur);
    window.removeEventListener('mouseup', this.onMouseUp);
    const canvas = this.scene.game?.canvas;
    if (canvas) {
      canvas.removeEventListener('mousedown', this.onMouseDown);
      canvas.removeEventListener('contextmenu', this.onContextMenu);
    }
  }

  private setupTouchControls(): void {
    this.scene.input.addPointer(3);
    const h = this.scene.scale.height;
    const w = this.scene.scale.width;

    this.touchLeft = this.createTouchButton(62, h - 62, 34, '◀');
    this.touchRight = this.createTouchButton(148, h - 62, 34, '▶');
    this.touchJump = this.createTouchButton(w - 62, h - 62, 34, '▲');
    this.touchAttack = this.createTouchButton(w - 146, h - 62, 34, '/');
    this.touchParry = this.createTouchButton(w - 226, h - 62, 30, '◇');
    this.touchDash = this.createTouchButton(w - 62, h - 144, 28, '»');
    this.touchImpulse = this.createTouchButton(w - 140, h - 144, 28, '−');
    this.touchConstruct = this.createTouchButton(w - 216, h - 144, 28, '=');

    this.touchButtons = [
      this.touchLeft,
      this.touchRight,
      this.touchJump,
      this.touchAttack,
      this.touchParry,
      this.touchDash,
      this.touchImpulse,
      this.touchConstruct
    ];

    const showTouch = this.scene.sys.game.device.input.touch;
    this.setTouchVisible(showTouch);

    this.scene.input.on('pointerdown', (pointer: Phaser.Input.Pointer) => {
      if (pointer.wasTouch && !this.touchVisible) {
        this.setTouchVisible(true);
      }
    });

    this.scene.input.on('pointerup', (pointer: Phaser.Input.Pointer) => {
      for (const btn of this.touchButtons) {
        if (btn.pointerId === pointer.id) {
          btn.isDown = false;
          btn.pointerId = null;
          btn.bg.setFillStyle(INK_BG_HEX, 0.6);
        }
      }
    });
  }

  private createTouchButton(x: number, y: number, radius: number, text: string): TouchButton {
    const bg = this.scene.add
      .circle(x, y, radius, INK_BG_HEX, 0.6)
      .setStrokeStyle(1.5, CHALK_WHITE_HEX, 0.72)
      .setScrollFactor(0)
      .setDepth(100)
      .setInteractive();

    const label = this.scene.add
      .text(x, y, text, {
        fontFamily: 'Georgia, serif',
        fontSize: '18px',
        color: '#F2F5FA'
      })
      .setOrigin(0.5)
      .setScrollFactor(0)
      .setDepth(101);

    const btn: TouchButton = { bg, label, isDown: false, pointerId: null };

    bg.on('pointerdown', (pointer: Phaser.Input.Pointer) => {
      btn.isDown = true;
      btn.pointerId = pointer.id;
      bg.setFillStyle(0xe6c67a, 0.35);
    });

    bg.on('pointerout', (pointer: Phaser.Input.Pointer) => {
      if (btn.pointerId === pointer.id) {
        btn.isDown = false;
        btn.pointerId = null;
        bg.setFillStyle(INK_BG_HEX, 0.6);
      }
    });

    return btn;
  }

  private setTouchVisible(visible: boolean): void {
    this.touchVisible = visible;
    for (const btn of this.touchButtons) {
      btn.bg.setVisible(visible);
      btn.label.setVisible(visible);
    }
  }

  getHudObjects(): Phaser.GameObjects.GameObject[] {
    const objs: Phaser.GameObjects.GameObject[] = [];
    for (const btn of this.touchButtons) {
      objs.push(btn.bg, btn.label);
    }
    return objs;
  }

  private has(code: string): boolean {
    return this.codesDown.has(code);
  }

  poll(): ActionInput {
    const out = createEmptyInput();
    const pad = this.scene.input.gamepad?.pad1;

    // Physical codes make ZQSD (AZERTY) and WASD (QWERTY) work identically with zero conflicts!
    const kbLeft = this.has('ArrowLeft') || this.has('KeyA');
    const kbRight = this.has('ArrowRight') || this.has('KeyD');
    const kbUp = this.has('ArrowUp') || this.has('KeyW');
    const kbDown = this.has('ArrowDown') || this.has('KeyS');
    const kbJump = this.has('Space') || this.has('KeyZ'); // KeyZ = 'W' on AZERTY!
    const kbDash = this.has('ShiftLeft') || this.has('ShiftRight') || this.has('KeyL');
    const kbAttack = this.has('KeyJ') || this.has('KeyX') || this.mouseLeftDown;
    const kbParry = this.has('KeyK') || this.has('KeyC') || this.mouseRightDown;
    const kbImpulse = this.has('KeyE') || this.has('KeyU') || this.has('KeyV') || this.mouseSideDown;
    const kbConstruct = this.has('KeyF') || this.has('KeyQ') || this.has('KeyI'); // KeyQ = 'A' on AZERTY!
    const kbJournal = this.has('Tab');
    const kbMap = this.has('KeyM');
    const kbMenu = this.has('Escape');
    const kbDebug = this.has('F3');

    const padLeft = Boolean(pad && (pad.left || pad.leftStick.x < -0.35));
    const padRight = Boolean(pad && (pad.right || pad.leftStick.x > 0.35));
    const padUp = Boolean(pad && (pad.up || pad.leftStick.y < -0.5));
    const padDown = Boolean(pad && (pad.down || pad.leftStick.y > 0.5));
    const padJump = Boolean(pad && pad.A);
    const padDash = Boolean(pad && (pad.B || pad.R1));
    const padAttack = Boolean(pad && pad.X);
    const padParry = Boolean(pad && pad.L1);
    const padImpulse = Boolean(pad && pad.Y);
    const padConstruct = Boolean(pad && pad.R2 > 0.35);
    const padJournal = Boolean(pad && pad.buttons[8]?.pressed);

    out.left = kbLeft || padLeft || this.touchLeft.isDown;
    out.right = kbRight || padRight || this.touchRight.isDown;
    out.up = kbUp || padUp;
    out.down = kbDown || padDown;
    out.jumpHeld = kbJump || padJump || this.touchJump.isDown;

    const dashHeld = kbDash || padDash || this.touchDash.isDown;
    const attackHeld = kbAttack || padAttack || this.touchAttack.isDown;
    const parryHeld = kbParry || padParry || this.touchParry.isDown;
    const impulseHeld = kbImpulse || padImpulse || this.touchImpulse.isDown;
    const constructHeld = kbConstruct || padConstruct || this.touchConstruct.isDown;
    const journalHeld = kbJournal || padJournal;

    out.jumpJustPressed = out.jumpHeld && !this.prevJump;
    out.dashJustPressed = dashHeld && !this.prevDash;
    out.attackJustPressed = attackHeld && !this.prevAttack;
    out.parryJustPressed = parryHeld && !this.prevParry;
    out.impulseJustPressed = impulseHeld && !this.prevImpulse;
    out.constructJustPressed = constructHeld && !this.prevConstruct;
    out.powerJustPressed = out.impulseJustPressed;
    out.journalJustPressed = journalHeld && !this.prevJournal;
    out.mapJustPressed = kbMap && !this.prevMap;
    out.menuJustPressed = kbMenu && !this.prevMenu;
    out.debugJustPressed = kbDebug && !this.prevDebug;

    this.prevJump = out.jumpHeld;
    this.prevDash = dashHeld;
    this.prevAttack = attackHeld;
    this.prevParry = parryHeld;
    this.prevImpulse = impulseHeld;
    this.prevConstruct = constructHeld;
    this.prevJournal = journalHeld;
    this.prevMap = kbMap;
    this.prevMenu = kbMenu;
    this.prevDebug = kbDebug;

    return out;
  }
}
