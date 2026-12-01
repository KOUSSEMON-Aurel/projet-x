import Phaser from 'phaser';
import {
  executePowerTarget,
  findBestPowerTarget,
  type PowerTarget
} from '../core/abilities/contextualPower';
import { isProbTileSafe } from '../core/abilities/probability';
import { rotatableToRect, type RotatableBlockState } from '../core/abilities/rotation';
import { scalableToRect, type ScalableBlockSpec } from '../core/abilities/scale';
import { type SymmetryField } from '../core/abilities/symmetry';
import { translatableToRect, type TranslatableBlockSpec } from '../core/abilities/translation';
import {
  applyPlayerSlash,
  createEnemyState,
  isBossKind,
  playerTouchesEnemy,
  stepEnemy,
  type EnemyState,
  type SlashAimDir
} from '../core/entities/Enemy';
import { JOURNAL_CATALOG, type JournalEntryId } from '../core/journal/Journal';
import type { Vec2 } from '../core/math/symmetry';
import { rectsOverlap } from '../core/physics/geometry';
import {
  createPlayerState,
  damagePlayer,
  stepPlayer,
  type PhysicsWorld,
  type PlayerState
} from '../core/physics/PlayerController';
import {
  roomToPhysicsWorld,
  roomToSymmetryFields,
  type RoomDefinition,
  type RoomExit
} from '../core/rooms/RoomSchema';
import type { AbilityId, SaveData } from '../core/save/SaveData';
import { getRoomById, ROOMS } from '../data/rooms';
import { InputController } from './InputController';
import { LocalSaveStore } from './LocalSaveStore';
import { SoundFX } from './SoundFX';
import { initVisualAssets, preloadPaintedAssets } from './VisualAssets';

const ABILITY_LABELS: Record<AbilityId, string> = {
  symmetry: 'Symétrie',
  rotation: 'Rotation',
  translation: 'Translation',
  scale: 'Échelle',
  probability: 'Probabilités'
};

const BOSS_NAMES: Record<string, string> = {
  'mirror-boss': 'LE MIROIR · GARDIEN DES AXES',
  'boss-sequence': 'GARDIEN DE LA SUITE',
  'boss-croupier': 'LE CROUPIER',
  'boss-graph': 'LE GRAND GRAPHE'
};

interface AfterimageGhost {
  x: number;
  y: number;
  flipX: boolean;
  alpha: number;
  sprite: Phaser.GameObjects.Image;
}

export class PlayScene extends Phaser.Scene {
  private inputCtrl!: InputController;
  private sfx = new SoundFX();
  private saveStore = new LocalSaveStore();
  private saveData!: SaveData;

  private room!: RoomDefinition;
  private world!: PhysicsWorld;
  private fields: SymmetryField[] = [];
  private rotBlocks: RotatableBlockState[] = [];
  private transBlocks: TranslatableBlockSpec[] = [];
  private scaleBlocks: ScalableBlockSpec[] = [];
  private enemies: EnemyState[] = [];
  private player!: PlayerState;

  private isWebGL = false;
  private hudCam!: Phaser.Cameras.Scene2D.Camera;
  private bgCathedral!: Phaser.GameObjects.Image;
  private fogBand!: Phaser.GameObjects.TileSprite;
  private godRays: Phaser.GameObjects.Image[] = [];
  private fgPillars: Phaser.GameObjects.Image[] = [];
  private staticSprites: Phaser.GameObjects.GameObject[] = [];
  private worldGfx!: Phaser.GameObjects.Graphics;
  private dynamicGfx!: Phaser.GameObjects.Graphics;
  private slashGfx!: Phaser.GameObjects.Graphics;
  private debugGfx!: Phaser.GameObjects.Graphics;
  private hudGfx!: Phaser.GameObjects.Graphics;
  private mapGfx!: Phaser.GameObjects.Graphics;

  private playerSprite!: Phaser.GameObjects.Image;
  private enemySprites = new Map<string, Phaser.GameObjects.Image>();
  private sparkEmitter!: Phaser.GameObjects.Particles.ParticleEmitter;
  private emberEmitter!: Phaser.GameObjects.Particles.ParticleEmitter;
  private dustEmitter!: Phaser.GameObjects.Particles.ParticleEmitter;

  private playerLight: Phaser.GameObjects.Light | null = null;
  private bossLight: Phaser.GameObjects.Light | null = null;
  private roomLights: Phaser.GameObjects.Light[] = [];
  private torchLights: Array<{ light: Phaser.GameObjects.Light; base: number; phase: number }> = [];

  // Expressive animation state (Verlet scarf, squash/stretch, afterimages)
  private scarfNodes: Vec2[] = [];
  private visualScaleX = 0.28;
  private visualScaleY = 0.28;
  private readonly baseHeroScale = 0.28;
  private afterimages: AfterimageGhost[] = [];
  private ghostSpawnTimer = 0;

  private roomLabel!: Phaser.GameObjects.Text;
  private powerHudLabel!: Phaser.GameObjects.Text;
  private bossHudLabel!: Phaser.GameObjects.Text;
  private powerCueText!: Phaser.GameObjects.Text;
  private toastLabel!: Phaser.GameObjects.Text;
  private debugLabel!: Phaser.GameObjects.Text;
  private endingBanner!: Phaser.GameObjects.Text;
  private portalLabels: Phaser.GameObjects.Text[] = [];
  private probLabels: Phaser.GameObjects.Text[] = [];
  private steleLabels: Phaser.GameObjects.Text[] = [];
  private journalPanel!: Phaser.GameObjects.Container;
  private journalText!: Phaser.GameObjects.Text;
  private mapPanel!: Phaser.GameObjects.Container;

  private showDebug = false;
  private showJournal = false;
  private showMap = false;
  private elapsedSeconds = 0;
  private flashTimer = 0;
  private slashTimer = 0;
  private slashAim: SlashAimDir = 'right';
  private hitstopTimer = 0;
  private toastTimer = 0;
  private altarCooldown = 0;
  private lightFlareTimer = 0;
  private lastTeleportFrom: Vec2 | null = null;
  private cameraTarget = { x: 0, y: 0 };

  constructor() {
    super('PlayScene');
  }

  preload(): void {
    preloadPaintedAssets(this);
  }

  create(): void {
    initVisualAssets(this);
    this.isWebGL = this.game.renderer.type === Phaser.WEBGL;
    this.inputCtrl = new InputController(this);
    this.saveData = this.saveStore.load(ROOMS[0].id);

    this.input.keyboard?.on('keydown', () => this.sfx.unlock());
    this.input.on('pointerdown', () => this.sfx.unlock());

    const mainCam = this.cameras.main;
    mainCam.setZoom(2);
    this.hudCam = this.cameras.add(0, 0, 960, 540);
    this.hudCam.setScroll(0, 0).setZoom(1);

    if (this.isWebGL) {
      this.lights.enable().setAmbientColor(0x46587a);
      this.playerLight = this.lights.addLight(0, 0, 170, 0x38bdf8, 1.9);
      Phaser.Actions.AddEffectBloom(mainCam, {
        threshold: 0.78,
        blurRadius: 2,
        blurSteps: 3,
        blurQuality: 1,
        blendAmount: 0.38
      });
      mainCam.filters.external.addVignette(0.5, 0.5, 0.45, 0.38);
    }

    // Painted Gothic Cathedral backdrop (scrollFactor 0, shifted subtly for parallax)
    this.bgCathedral = this.add
      .image(480, 270, 'bg-cathedral')
      .setScale(0.56)
      .setScrollFactor(0)
      .setDepth(-20);
    if (this.isWebGL) this.bgCathedral.setLighting(true);

    // Volumetric light shafts
    this.godRays = [
      this.add
        .image(390, 240, 'god-ray')
        .setScale(0.5, 0.6)
        .setAngle(22)
        .setScrollFactor(0)
        .setBlendMode(Phaser.BlendModes.ADD)
        .setAlpha(0.16)
        .setDepth(-10),
      this.add
        .image(560, 240, 'god-ray')
        .setScale(0.62, 0.6)
        .setAngle(22)
        .setScrollFactor(0)
        .setBlendMode(Phaser.BlendModes.ADD)
        .setAlpha(0.12)
        .setDepth(-10)
    ];

    this.worldGfx = this.add.graphics().setDepth(3);
    this.fogBand = this.add
      .tileSprite(480, 382, 960, 128, 'fog-band')
      .setScale(0.55)
      .setScrollFactor(0)
      .setBlendMode(Phaser.BlendModes.ADD)
      .setAlpha(0.36)
      .setDepth(5);
    this.dynamicGfx = this.add.graphics().setDepth(12);
    this.slashGfx = this.add.graphics().setBlendMode(Phaser.BlendModes.ADD).setDepth(21);
    this.debugGfx = this.add.graphics().setDepth(28);

    this.dustEmitter = this.add
      .particles(320, 135, 'particle-spark', {
        x: { min: -360, max: 360 },
        y: { min: -130, max: 130 },
        speedY: { min: -10, max: -2 },
        speedX: { min: -5, max: 5 },
        scale: { start: 0.35, end: 0 },
        alpha: { start: 0.45, end: 0 },
        tint: [0x38bdf8, 0xfde047],
        lifespan: 3400,
        frequency: 140,
        blendMode: Phaser.BlendModes.ADD
      })
      .setDepth(6);

    this.emberEmitter = this.add
      .particles(0, 0, 'particle-spark', {
        speedY: { min: -32, max: -12 },
        speedX: { min: -10, max: 10 },
        scale: { start: 0.42, end: 0 },
        alpha: { start: 0.9, end: 0 },
        tint: [0xfbbf24, 0xf97316],
        lifespan: 650,
        emitting: false,
        blendMode: Phaser.BlendModes.ADD
      })
      .setDepth(11);

    this.sparkEmitter = this.add
      .particles(0, 0, 'particle-spark', {
        speed: { min: 45, max: 155 },
        scale: { start: 0.65, end: 0 },
        alpha: { start: 0.95, end: 0 },
        lifespan: 340,
        emitting: false,
        blendMode: Phaser.BlendModes.ADD
      })
      .setDepth(24);

    // Painted Hero X
    this.playerSprite = this.add
      .image(0, 0, 'hero-x-art')
      .setScale(this.baseHeroScale)
      .setDepth(16);
    if (this.isWebGL) {
      this.playerSprite.setLighting(true);
    }

    // Foreground dark gothic silhouettes (Hollow Knight depth effect)
    this.fgPillars = [
      this.add.image(60, 135, 'fg-pillar').setScale(0.45, 0.55).setScrollFactor(1.22, 1).setAlpha(0.55).setDepth(35),
      this.add.image(560, 135, 'fg-pillar').setScale(0.5, 0.55).setScrollFactor(1.22, 1).setAlpha(0.5).setDepth(35)
    ];

    this.powerCueText = this.add
      .text(0, 0, '', {
        fontFamily: 'monospace',
        fontSize: '9px',
        color: '#fef08a',
        backgroundColor: '#050814dd',
        padding: { x: 4, y: 2 }
      })
      .setOrigin(0.5, 1)
      .setDepth(40)
      .setVisible(false);

    this.endingBanner = this.add
      .text(240, 112, '', {
        fontFamily: 'Georgia, serif',
        fontSize: '11px',
        color: '#f0f9ff',
        align: 'center',
        backgroundColor: '#050814dd',
        padding: { x: 12, y: 10 }
      })
      .setOrigin(0.5)
      .setDepth(45)
      .setVisible(false);

    this.hudCam.ignore([
      this.bgCathedral,
      ...this.godRays,
      this.worldGfx,
      this.fogBand,
      this.dynamicGfx,
      this.slashGfx,
      this.debugGfx,
      this.dustEmitter,
      this.emberEmitter,
      this.sparkEmitter,
      this.playerSprite,
      ...this.fgPillars,
      this.powerCueText,
      this.endingBanner
    ]);

    // HD HUD (hudCam only, 960x540)
    this.hudGfx = this.add.graphics().setScrollFactor(0).setDepth(80);
    this.roomLabel = this.add
      .text(940, 16, '', {
        fontFamily: 'Georgia, serif',
        fontSize: '16px',
        color: '#f1f5f9',
        stroke: '#040711',
        strokeThickness: 3
      })
      .setOrigin(1, 0)
      .setScrollFactor(0)
      .setDepth(81);

    this.powerHudLabel = this.add
      .text(18, 44, '', {
        fontFamily: 'monospace',
        fontSize: '13px',
        color: '#7dd3fc',
        stroke: '#040711',
        strokeThickness: 3
      })
      .setScrollFactor(0)
      .setDepth(81);

    this.bossHudLabel = this.add
      .text(480, 490, '', {
        fontFamily: 'Georgia, serif',
        fontSize: '15px',
        color: '#f8fafc',
        stroke: '#040711',
        strokeThickness: 4
      })
      .setOrigin(0.5, 1)
      .setScrollFactor(0)
      .setDepth(82)
      .setVisible(false);

    this.toastLabel = this.add
      .text(480, 74, '', {
        fontFamily: 'Georgia, serif',
        fontSize: '15px',
        color: '#fde047',
        backgroundColor: '#050814dd',
        padding: { x: 12, y: 6 }
      })
      .setOrigin(0.5)
      .setScrollFactor(0)
      .setDepth(85)
      .setVisible(false);

    this.debugLabel = this.add
      .text(18, 68, '', {
        fontFamily: 'monospace',
        fontSize: '12px',
        color: '#38bdf8',
        backgroundColor: '#050814cc',
        padding: { x: 6, y: 4 }
      })
      .setScrollFactor(0)
      .setDepth(85)
      .setVisible(false);

    this.createJournalOverlay();
    this.createMapOverlay();

    mainCam.ignore([
      this.hudGfx,
      this.roomLabel,
      this.powerHudLabel,
      this.bossHudLabel,
      this.toastLabel,
      this.debugLabel,
      this.journalPanel,
      this.mapPanel,
      ...this.inputCtrl.getHudObjects()
    ]);

    const startId = ROOMS.some((r) => r.id === this.saveData.currentRoomId)
      ? this.saveData.currentRoomId
      : ROOMS[0].id;
    this.loadRoom(startId);
  }

  private createJournalOverlay(): void {
    const bg = this.add.rectangle(480, 270, 740, 390, 0x060a16, 0.96).setStrokeStyle(2, 0x38bdf8);
    this.journalText = this.add
      .text(136, 102, '', {
        fontFamily: 'monospace',
        fontSize: '14px',
        color: '#e2e8f0',
        wordWrap: { width: 688 }
      })
      .setOrigin(0, 0);

    this.journalPanel = this.add
      .container(0, 0, [bg, this.journalText])
      .setScrollFactor(0)
      .setDepth(90)
      .setVisible(false);
  }

  private createMapOverlay(): void {
    const bg = this.add.rectangle(480, 270, 620, 380, 0x060a16, 0.96).setStrokeStyle(2, 0x818cf8);
    const title = this.add
      .text(480, 102, 'CARTE DES RUINES (M pour fermer)', {
        fontFamily: 'Georgia, serif',
        fontSize: '18px',
        color: '#f8fafc'
      })
      .setOrigin(0.5, 0);
    this.mapGfx = this.add.graphics();
    const legend = this.add
      .text(480, 424, 'Cyan : position actuelle · Ardoise : salles visitées', {
        fontFamily: 'monospace',
        fontSize: '13px',
        color: '#94a3b8'
      })
      .setOrigin(0.5, 0);

    this.mapPanel = this.add
      .container(0, 0, [bg, title, this.mapGfx, legend])
      .setScrollFactor(0)
      .setDepth(90)
      .setVisible(false);
  }

  private refreshMapGraphics(): void {
    const g = this.mapGfx;
    g.clear();
    const cellW = 76;
    const cellH = 44;
    const baseX = 280;
    const baseY = 148;

    for (const r of ROOMS) {
      if (!r.mapPos) continue;
      if (!this.saveData.visitedRooms.includes(r.id)) continue;
      const x = baseX + r.mapPos.gx * (cellW + 12);
      const y = baseY + r.mapPos.gy * (cellH + 10);
      const isCurrent = r.id === this.room.id;
      g.fillStyle(isCurrent ? 0x38bdf8 : 0x1e293b, 0.92);
      g.fillRect(x, y, cellW, cellH);
      g.lineStyle(2, isCurrent ? 0xfef08a : 0x64748b, 1);
      g.strokeRect(x, y, cellW, cellH);
    }
  }

  private unlockJournal(id: JournalEntryId): void {
    if (this.saveData.discoveredJournal.includes(id)) return;
    this.saveData.discoveredJournal.push(id);
    this.saveStore.save(this.saveData);
    this.showToast(`Carnet : ${JOURNAL_CATALOG[id].title} (C / Tab)`);
  }

  private showToast(msg: string): void {
    this.toastLabel.setText(msg).setVisible(true);
    this.toastTimer = 2.6;
  }

  private refreshJournalText(): void {
    if (this.saveData.discoveredJournal.length === 0) {
      this.journalText.setText(
        'CARNET DE X (C / Tab pour fermer)\n\nAucune règle découverte pour le moment.'
      );
      return;
    }
    const lines = [
      `CARNET DE X (${this.saveData.discoveredJournal.length} règles) · C / Tab pour fermer`,
      ''
    ];
    for (const id of this.saveData.discoveredJournal) {
      const e = JOURNAL_CATALOG[id];
      lines.push(`• ${e.title} : ${e.intuitiveRule}`);
      lines.push(`  [Math] ${e.mathNote}`);
      lines.push('');
    }
    this.journalText.setText(lines.join('\n'));
  }

  private emitBurst(x: number, y: number, color: number, count = 12): void {
    this.sparkEmitter.setParticleTint(color);
    this.sparkEmitter.explode(count, x, y);
  }

  private resetScarf(x: number, y: number): void {
    this.scarfNodes = Array.from({ length: 10 }, (_, i) => ({ x: x - i * 2.5, y }));
  }

  private updateScarf(dt: number): void {
    if (this.scarfNodes.length === 0) return;
    this.scarfNodes[0].x = this.player.x - this.player.facing * 4;
    this.scarfNodes[0].y = this.player.y - 2;

    const segLen = 3.2;
    const windX = -this.player.facing * 26 - this.player.vx * 0.25;
    for (let i = 1; i < this.scarfNodes.length; i++) {
      const prev = this.scarfNodes[i - 1];
      const cur = this.scarfNodes[i];
      cur.x += windX * dt;
      cur.y += (14 + Math.sin(this.elapsedSeconds * 7 + i * 0.7) * 18) * dt;
      const dx = cur.x - prev.x;
      const dy = cur.y - prev.y;
      const dist = Math.hypot(dx, dy) || 0.001;
      cur.x = prev.x + (dx / dist) * segLen;
      cur.y = prev.y + (dy / dist) * segLen;
    }
  }

  private spawnAfterimage(x: number, y: number, flipX: boolean, tint = 0x38bdf8): void {
    const s = this.add
      .image(x, y, 'hero-x-art')
      .setScale(this.baseHeroScale)
      .setFlipX(flipX)
      .setTint(tint)
      .setBlendMode(Phaser.BlendModes.ADD)
      .setAlpha(0.55)
      .setDepth(14);
    this.hudCam.ignore(s);
    this.afterimages.push({ x, y, flipX, alpha: 0.55, sprite: s });
  }

  private clearRoomLights(): void {
    if (!this.isWebGL) return;
    for (const l of this.roomLights) {
      this.lights.removeLight(l);
    }
    this.roomLights = [];
    this.torchLights = [];
    if (this.bossLight) {
      this.lights.removeLight(this.bossLight);
      this.bossLight = null;
    }
  }

  private setupRoomLights(): void {
    this.clearRoomLights();
    if (!this.isWebGL) return;

    for (let i = 0; i < (this.room.torches ?? []).length; i++) {
      const t = this.room.torches![i];
      const light = this.lights.addLight(t.x, t.y, 145, 0xfbbf24, 1.75);
      this.roomLights.push(light);
      this.torchLights.push({ light, base: 1.75, phase: i * 1.9 });
    }
    for (const s of this.room.steles ?? []) {
      this.roomLights.push(this.lights.addLight(s.x, s.y, 110, 0x22d3ee, 1.5));
    }
    for (const a of this.room.altars ?? []) {
      this.roomLights.push(this.lights.addLight(a.x, a.y, 125, 0xfde047, 1.6));
    }
    for (const p of [this.room.exit, ...(this.room.extraPortals ?? [])]) {
      const px = p.x + p.width / 2;
      const py = p.y + p.height / 2;
      this.roomLights.push(this.lights.addLight(px, py, 100, 0xfacc15, 1.1));
    }
    const boss = this.enemies.find((e) => isBossKind(e.kind) && e.alive);
    if (boss) {
      this.bossLight = this.lights.addLight(boss.x, boss.y, 185, 0xa855f7, 2.2);
    }
  }

  private loadRoom(roomId: string, spawnOverride?: Vec2, preserveHp?: number): void {
    this.room = getRoomById(roomId);
    this.saveData.currentRoomId = this.room.id;
    if (!this.saveData.visitedRooms.includes(this.room.id)) {
      this.saveData.visitedRooms.push(this.room.id);
    }
    this.saveStore.save(this.saveData);

    for (const g of this.afterimages) g.sprite.destroy();
    this.afterimages = [];

    this.rotBlocks = (this.room.rotatableBlocks ?? []).map((b) => ({ ...b }));
    this.transBlocks = (this.room.translatableBlocks ?? []).map((b) => ({ ...b }));
    this.scaleBlocks = (this.room.scalableBlocks ?? []).map((b) => ({ ...b }));
    this.fields = roomToSymmetryFields(this.room);
    this.enemies = (this.room.enemies ?? []).map(createEnemyState);

    const sx = spawnOverride?.x ?? this.room.spawn.x;
    const sy = spawnOverride?.y ?? this.room.spawn.y;
    const freshPlayer = createPlayerState(sx, sy);
    this.player = preserveHp !== undefined ? { ...freshPlayer, hp: preserveHp } : freshPlayer;

    this.resetScarf(this.player.x, this.player.y);
    this.rebuildWorld();
    this.syncEnemySprites();
    this.setupRoomLights();

    this.lastTeleportFrom = null;
    this.flashTimer = 0;
    this.slashTimer = 0;
    this.hitstopTimer = 0;

    if ((this.room.curves?.length ?? 0) > 0) this.unlockJournal('curves');
    if (this.enemies.some((e) => e.kind === 'mirror')) this.unlockJournal('mirror_enemy');
    if (this.enemies.some((e) => e.kind === 'mirror-boss')) this.unlockJournal('mirror_boss');

    this.roomLabel.setText(this.room.name);

    if (this.room.zone === 'ending') {
      const count = this.saveData.discoveredJournal.length;
      this.endingBanner
        .setText(
          `TU ES X — LA SOLUTION DE L'ORIGINE\n\n` +
            `Vitrine Ruines géométriques terminée\n` +
            `Règles comprises : ${count} · Gardien vaincu : Le Miroir\n` +
            `Emprunte le portail à droite pour revenir à l'Origine.`
        )
        .setVisible(true);
    } else {
      this.endingBanner.setVisible(false);
    }

    for (const l of this.portalLabels) l.destroy();
    this.portalLabels = [];
    for (const p of [this.room.exit, ...(this.room.extraPortals ?? [])]) {
      if (p.label) {
        const lbl = this.add
          .text(p.x + p.width / 2, p.y - 8, p.label, {
            fontFamily: 'monospace',
            fontSize: '8px',
            color: '#fde047',
            stroke: '#040711',
            strokeThickness: 2
          })
          .setOrigin(0.5)
          .setDepth(30);
        this.hudCam.ignore(lbl);
        this.portalLabels.push(lbl);
      }
    }

    for (const l of this.steleLabels) l.destroy();
    this.steleLabels = (this.room.steles ?? []).map((s) => {
      const lbl = this.add
        .text(s.x, s.y - 24, s.label, {
          fontFamily: 'monospace',
          fontSize: '8px',
          color: '#67e8f9',
          stroke: '#040711',
          strokeThickness: 2
        })
        .setOrigin(0.5)
        .setDepth(30);
      this.hudCam.ignore(lbl);
      return lbl;
    });

    for (const l of this.probLabels) l.destroy();
    this.probLabels = (this.room.probabilisticTiles ?? []).map((t) => {
      const lbl = this.add
        .text(t.x + t.width / 2, t.y - 8, `${Math.round(t.safeChance * 100)}%`, {
          fontFamily: 'monospace',
          fontSize: '8px',
          color: '#38bdf8'
        })
        .setOrigin(0.5)
        .setDepth(30);
      this.hudCam.ignore(lbl);
      return lbl;
    });

    this.cameraTarget.x = this.player.x;
    this.cameraTarget.y = this.player.y;
    const cam = this.cameras.main;
    cam.setBounds(0, 0, this.room.width, this.room.height);
    cam.startFollow(this.cameraTarget, true, 0.14, 0.14);

    this.drawStaticWorld();
  }

  private syncEnemySprites(): void {
    for (const sprite of this.enemySprites.values()) {
      sprite.destroy();
    }
    this.enemySprites.clear();

    for (const e of this.enemies) {
      let tex = 'enemy-sentinel-art';
      let scale = 0.25;
      if (e.kind === 'mirror') {
        tex = 'enemy-mirror-art';
        scale = 0.25;
      } else if (e.kind === 'mirror-boss') {
        tex = 'boss-mirror-art';
        scale = 0.34;
      }
      const s = this.add.image(e.x, e.y, tex).setScale(scale).setDepth(15);
      if (this.isWebGL) {
        s.setLighting(true);
      }
      this.hudCam.ignore(s);
      this.enemySprites.set(e.id, s);
    }
  }

  private rebuildWorld(): void {
    this.world = roomToPhysicsWorld(this.room, {
      rotBlocks: this.rotBlocks,
      transBlocks: this.transBlocks,
      scaleBlocks: this.scaleBlocks,
      timeSeconds: this.elapsedSeconds
    });
  }

  private drawStaticWorld(): void {
    for (const obj of this.staticSprites) obj.destroy();
    this.staticSprites = [];

    const g = this.worldGfx;
    g.clear();

    // Closed cathedral carved stone ceiling
    if (this.room.hasCeiling) {
      const ceil = this.add
        .tileSprite(this.room.width / 2, 7, this.room.width, 14, 'tile-stone')
        .setTileScale(0.32, 0.32)
        .setDepth(2);
      if (this.isWebGL) ceil.setLighting(true);
      this.hudCam.ignore(ceil);
      this.staticSprites.push(ceil);
      g.lineStyle(1.5, 0xfbbf24, 0.25);
      g.lineBetween(0, 14, this.room.width, 14);
    }

    // Solid stone masonry & crystal hazards
    for (const r of this.room.platforms) {
      if (r.kind === 'hazard') {
        const ts = this.add
          .tileSprite(r.x + r.width / 2, r.y + r.height / 2, r.width, r.height, 'tile-hazard')
          .setDepth(4);
        this.hudCam.ignore(ts);
        this.staticSprites.push(ts);
        g.lineStyle(1, 0xf43f5e, 0.65);
        g.strokeRect(r.x, r.y, r.width, r.height);
      } else {
        const ts = this.add
          .tileSprite(r.x + r.width / 2, r.y + r.height / 2, r.width, r.height, 'tile-stone')
          .setTileScale(0.32, 0.32)
          .setDepth(1);
        if (this.isWebGL) {
          ts.setLighting(true);
          ts.setSelfShadow(true, 0.45, 0.35);
        }
        this.hudCam.ignore(ts);
        this.staticSprites.push(ts);

        // Chiseled top highlight & dark grounding shadow rim
        g.lineStyle(1.5, 0x050814, 0.9);
        g.strokeRect(r.x, r.y, r.width, r.height);
        g.lineStyle(1.6, 0x7dd3fc, 0.42);
        g.lineBetween(r.x + 1, r.y + 0.5, r.x + r.width - 1, r.y + 0.5);
        g.lineStyle(1, 0xfbbf24, 0.22);
        g.lineBetween(r.x + 2, r.y + 2.5, r.x + r.width - 2, r.y + 2.5);
      }
    }

    // Mathematical curves (living glowing emerald-cyan ribbon)
    if (this.world.curveSegments.length > 0) {
      g.lineStyle(6, 0x10b981, 0.22);
      for (const seg of this.world.curveSegments) g.lineBetween(seg.p0.x, seg.p0.y, seg.p1.x, seg.p1.y);
      g.lineStyle(2.4, 0x34d399, 0.95);
      for (const seg of this.world.curveSegments) g.lineBetween(seg.p0.x, seg.p0.y, seg.p1.x, seg.p1.y);
      g.lineStyle(1, 0xecfdf5, 0.9);
      for (const seg of this.world.curveSegments) g.lineBetween(seg.p0.x, seg.p0.y, seg.p1.x, seg.p1.y);
    }
  }

  private isPortalLocked(p: RoomExit): boolean {
    if (p.requiresBossDefeated && this.enemies.some((e) => isBossKind(e.kind) && e.alive)) {
      return true;
    }
    if (p.requiresBossId && !this.saveData.defeatedBosses.includes(p.requiresBossId)) {
      return true;
    }
    if (p.requiresAllV1Bosses && this.saveData.defeatedBosses.length < 4) {
      return true;
    }
    return false;
  }

  update(_time: number, delta: number): void {
    const dt = Math.min(delta / 1000, 0.05);
    this.elapsedSeconds += dt;
    const input = this.inputCtrl.poll();

    // Parallax cathedral & drifting ground mist
    this.bgCathedral.setPosition(480 - this.cameras.main.scrollX * 0.08, 270);
    this.fogBand.tilePositionX += delta * 0.018;

    // Flicker warm cathedral torches & occasional rising embers
    for (const t of this.torchLights) {
      t.light.intensity = t.base + Math.sin(this.elapsedSeconds * 9.5 + t.phase) * 0.25;
      if (Math.random() < dt * 4.5) {
        this.emberEmitter.explode(1, t.light.x, t.light.y - 4);
      }
    }

    if (input.menuJustPressed) {
      this.saveStore.save(this.saveData);
      this.scene.start('TitleScene');
      return;
    }

    if (this.toastTimer > 0) {
      this.toastTimer -= dt;
      if (this.toastTimer <= 0) this.toastLabel.setVisible(false);
    }
    if (this.altarCooldown > 0) this.altarCooldown -= dt;
    if (this.lightFlareTimer > 0) this.lightFlareTimer -= dt;

    if (input.journalJustPressed) {
      this.showJournal = !this.showJournal;
      if (this.showJournal) {
        this.showMap = false;
        this.mapPanel.setVisible(false);
        this.refreshJournalText();
      }
      this.journalPanel.setVisible(this.showJournal);
    }

    if (input.mapJustPressed) {
      this.showMap = !this.showMap;
      if (this.showMap) {
        this.showJournal = false;
        this.journalPanel.setVisible(false);
        this.refreshMapGraphics();
      }
      this.mapPanel.setVisible(this.showMap);
    }

    if (this.showJournal || this.showMap) return;

    if (input.debugJustPressed) {
      this.showDebug = !this.showDebug;
      this.debugLabel.setVisible(this.showDebug);
    }

    if (this.hitstopTimer > 0) {
      this.hitstopTimer -= dt;
      return;
    }

    if ((this.room.probabilisticTiles?.length ?? 0) > 0) {
      this.rebuildWorld();
    }

    const wasGrounded = this.player.grounded;
    const wasDash = this.player.dashTimer;
    this.player = stepPlayer(this.player, input, this.world, dt);

    // Squash & stretch + particles on movement events
    if (wasDash <= 0 && this.player.dashTimer > 0) {
      this.sfx.dash();
      this.visualScaleX = this.baseHeroScale * 1.32;
      this.visualScaleY = this.baseHeroScale * 0.78;
      this.lightFlareTimer = 0.22;
      this.emitBurst(this.player.x, this.player.y, 0x38bdf8, 12);
    }
    if (wasGrounded && !this.player.grounded && this.player.vy < 0) {
      this.sfx.jump();
      this.visualScaleX = this.baseHeroScale * 0.82;
      this.visualScaleY = this.baseHeroScale * 1.24;
      this.emitBurst(this.player.x, this.player.y + 10, 0x94a3b8, 7);
    } else if (!wasGrounded && this.player.grounded) {
      this.visualScaleX = this.baseHeroScale * 1.26;
      this.visualScaleY = this.baseHeroScale * 0.78;
      this.emitBurst(this.player.x, this.player.y + 10, 0x7dd3fc, 7);
    }

    // Dash afterimages
    if (this.player.dashTimer > 0) {
      this.ghostSpawnTimer -= dt;
      if (this.ghostSpawnTimer <= 0) {
        this.spawnAfterimage(this.player.x, this.player.y - 3, this.player.facing === -1, 0x38bdf8);
        this.ghostSpawnTimer = 0.032;
      }
    }

    // Steles
    for (const stele of this.room.steles ?? []) {
      if (
        rectsOverlap(
          this.player.x - this.player.width / 2,
          this.player.y - this.player.height / 2,
          this.player.width,
          this.player.height,
          stele.x - 10,
          stele.y - 16,
          20,
          28
        )
      ) {
        if (!this.saveData.unlockedAbilities.includes(stele.ability)) {
          this.saveData.unlockedAbilities.push(stele.ability);
          this.saveStore.save(this.saveData);
          this.sfx.stele();
          this.lightFlareTimer = 0.45;
          this.emitBurst(stele.x, stele.y, 0x22d3ee, 24);
          this.unlockJournal(stele.ability);
          this.showToast(`Pouvoir acquis : ${ABILITY_LABELS[stele.ability]} [E / ✦]`);
        }
      }
    }

    // Altars
    for (const altar of this.room.altars ?? []) {
      if (
        this.altarCooldown <= 0 &&
        rectsOverlap(
          this.player.x - this.player.width / 2,
          this.player.y - this.player.height / 2,
          this.player.width,
          this.player.height,
          altar.x - 12,
          altar.y - 14,
          24,
          26
        )
      ) {
        const needsUpdate =
          this.player.hp < this.player.maxHp ||
          this.saveData.checkpointRoomId !== this.room.id;
        this.player = { ...this.player, hp: this.player.maxHp };
        this.saveData.checkpointRoomId = this.room.id;
        this.saveStore.save(this.saveData);
        if (needsUpdate) {
          this.altarCooldown = 2.0;
          this.sfx.stele();
          this.emitBurst(altar.x, altar.y, 0xfde047, 20);
          this.showToast('Autel : Vie & progression sauvegardées');
        }
      }
    }

    // Contextual Power
    const powerCtx = {
      fields: this.fields,
      rotBlocks: this.rotBlocks,
      transBlocks: this.transBlocks,
      scaleBlocks: this.scaleBlocks
    };
    const powerTarget = findBestPowerTarget(
      this.player,
      this.saveData.unlockedAbilities,
      powerCtx,
      this.world
    );

    if (input.powerJustPressed && powerTarget) {
      if (powerTarget.kind === 'locked') {
        this.showToast(`Verrouillé : trouve la Stèle ${ABILITY_LABELS[powerTarget.required]}`);
      } else {
        this.lightFlareTimer = 0.25;
        if (powerTarget.kind === 'symmetry') {
          this.lastTeleportFrom = { x: this.player.x, y: this.player.y };
          this.flashTimer = 0.26;
          this.spawnAfterimage(this.player.x, this.player.y - 3, this.player.facing === -1, 0x22d3ee);
          this.emitBurst(this.player.x, this.player.y, 0x22d3ee, 16);
          this.sfx.symmetry();
        } else {
          this.emitBurst(powerTarget.x, powerTarget.y, 0xfbbf24, 14);
          this.sfx.rotate();
        }
        const executed = executePowerTarget(this.player, powerTarget, powerCtx);
        this.player = executed.player;
        if (powerTarget.kind === 'symmetry') {
          this.resetScarf(this.player.x, this.player.y);
          this.emitBurst(this.player.x, this.player.y, 0x67e8f9, 16);
        }
        this.rotBlocks = executed.ctx.rotBlocks;
        this.transBlocks = executed.ctx.transBlocks;
        this.scaleBlocks = executed.ctx.scaleBlocks;
        this.rebuildWorld();
        if (executed.executedKind) {
          this.unlockJournal(executed.executedKind);
        }
      }
    }

    // 4-Directional Calligraphic Slash
    if (input.attackJustPressed) {
      const aim: SlashAimDir = input.up
        ? 'up'
        : input.down && !this.player.grounded
          ? 'down'
          : this.player.facing === 1
            ? 'right'
            : 'left';
      this.slashAim = aim;
      this.slashTimer = 0.16;
      this.lightFlareTimer = 0.14;
      this.sfx.slash();
      const slashRes = applyPlayerSlash(this.player, this.enemies, aim);
      this.enemies = slashRes.enemies;
      if (slashRes.hitCount > 0) {
        this.sfx.hit();
        this.hitstopTimer = 0.048;
        this.cameras.main.shake(80, 0.006);
        const hitX = aim === 'right' ? this.player.x + 18 : aim === 'left' ? this.player.x - 18 : this.player.x;
        const hitY = aim === 'up' ? this.player.y - 18 : aim === 'down' ? this.player.y + 18 : this.player.y;
        this.emitBurst(hitX, hitY, 0xfef08a, 16);
        if (slashRes.pogoBounce) {
          this.player = { ...this.player, vy: -260, grounded: false };
        }
        for (const e of this.enemies) {
          if (isBossKind(e.kind) && !e.alive && !this.saveData.defeatedBosses.includes(e.kind)) {
            this.saveData.defeatedBosses.push(e.kind);
            this.saveStore.save(this.saveData);
            this.emitBurst(e.x, e.y, 0xc084fc, 34);
            this.emitBurst(e.x, e.y, 0xfde047, 22);
            this.showToast(`Gardien vaincu : ${BOSS_NAMES[e.kind] ?? e.kind} !`);
          }
        }
      }
    }

    // Enemies
    this.enemies = this.enemies.map((e) => stepEnemy(e, this.player, dt));
    for (const e of this.enemies) {
      if (playerTouchesEnemy(this.player, e)) {
        const beforeHp = this.player.hp;
        this.player = damagePlayer(this.player, 1, e.x);
        if (this.player.hp < beforeHp || !this.player.alive) {
          this.sfx.hit();
          this.emitBurst(this.player.x, this.player.y, 0xf43f5e, 16);
          this.cameras.main.shake(110, 0.008);
        }
        break;
      }
    }

    if (!this.player.alive) {
      this.saveData.deaths += 1;
      this.saveStore.save(this.saveData);
      this.sfx.death();
      this.cameras.main.shake(140, 0.01);
      const respawnRoom = ROOMS.some((r) => r.id === this.saveData.checkpointRoomId)
        ? this.saveData.checkpointRoomId
        : ROOMS[0].id;
      this.loadRoom(respawnRoom);
      return;
    }

    // Portals
    for (const p of [this.room.exit, ...(this.room.extraPortals ?? [])]) {
      if (
        !this.isPortalLocked(p) &&
        rectsOverlap(
          this.player.x - this.player.width / 2,
          this.player.y - this.player.height / 2,
          this.player.width,
          this.player.height,
          p.x,
          p.y,
          p.width,
          p.height
        )
      ) {
        this.sfx.portal();
        this.loadRoom(p.targetRoomId, p.targetSpawn, this.player.hp);
        return;
      }
    }

    this.cameraTarget.x = this.player.x;
    this.cameraTarget.y = this.player.y;
    this.flashTimer = Math.max(0, this.flashTimer - dt);
    this.slashTimer = Math.max(0, this.slashTimer - dt);

    // Smoothly recover squash & stretch and update Verlet scarf + afterimages
    this.visualScaleX = Phaser.Math.Linear(this.visualScaleX, this.baseHeroScale, Math.min(1, dt * 14));
    this.visualScaleY = Phaser.Math.Linear(this.visualScaleY, this.baseHeroScale, Math.min(1, dt * 14));
    this.updateScarf(dt);

    for (let i = this.afterimages.length - 1; i >= 0; i--) {
      const g = this.afterimages[i];
      g.alpha -= dt * 2.8;
      if (g.alpha <= 0) {
        g.sprite.destroy();
        this.afterimages.splice(i, 1);
      } else {
        g.sprite.setAlpha(g.alpha);
      }
    }

    this.updateSpritesAndLights();
    this.drawDynamicLayer(powerTarget);
    this.drawSlashArc();
    this.drawHudLayer(powerTarget);
    this.drawDebugLayer(powerTarget);
  }

  private updateSpritesAndLights(): void {
    const hover = this.player.grounded ? Math.sin(this.elapsedSeconds * 5) * 1.4 : 0;
    this.playerSprite
      .setPosition(this.player.x, this.player.y - 4 + hover)
      .setFlipX(this.player.facing === -1)
      .setScale(this.visualScaleX, this.visualScaleY)
      .setRotation(Phaser.Math.Clamp(this.player.vx / 155, -1, 1) * 0.14);

    const blinkHide = this.player.invulnTimer > 0 && Math.floor(this.elapsedSeconds * 18) % 2 === 0;
    this.playerSprite.setVisible(!blinkHide);

    if (this.playerLight) {
      this.playerLight.setPosition(this.player.x, this.player.y - 4);
      const flare = this.lightFlareTimer > 0 ? 1 : 0;
      this.playerLight.radius = flare ? 225 : 170;
      this.playerLight.intensity = flare ? 2.7 : 1.9 + Math.sin(this.elapsedSeconds * 4) * 0.15;
    }

    for (const e of this.enemies) {
      const sprite = this.enemySprites.get(e.id);
      if (!sprite) continue;
      if (!e.alive) {
        sprite.setVisible(false);
        if (isBossKind(e.kind) && this.bossLight) {
          this.bossLight.intensity = 0;
        }
        continue;
      }
      const bob = Math.sin(this.elapsedSeconds * 4.5 + e.x * 0.02) * 2.2;
      sprite.setVisible(true).setPosition(e.x, e.y - 4 + bob);

      if (e.kind === 'mirror-boss') {
        const sc = e.stunTimer > 0 ? 0.37 : e.telegraphTimer > 0 ? 0.31 : 0.34;
        sprite.setScale(sc);
        sprite.setRotation(e.dashTimer <= 0 && e.stunTimer <= 0 ? (e.vx >= 0 ? 0.22 : -0.22) : 0);
        if (this.bossLight) {
          this.bossLight.setPosition(e.x, e.y);
          if (e.stunTimer > 0) {
            this.bossLight.setColor(0x22d3ee).setIntensity(2.8);
          } else if (e.telegraphTimer > 0) {
            this.bossLight.setColor(0xf43f5e).setIntensity(3.0);
          } else {
            this.bossLight.setColor(0xa855f7).setIntensity(2.1);
          }
        }
      }

      if (e.hitFlashTimer > 0 || e.invulnTimer > 0) {
        sprite.setTint(0xffffff);
        sprite.setTintFill();
      } else {
        sprite.clearTint();
      }
    }
  }

  private drawSlashArc(): void {
    const g = this.slashGfx;
    g.clear();
    if (this.slashTimer <= 0) return;

    const t = this.slashTimer / 0.16;
    const baseAngle =
      this.slashAim === 'right'
        ? 0
        : this.slashAim === 'left'
          ? Math.PI
          : this.slashAim === 'up'
            ? -Math.PI / 2
            : Math.PI / 2;

    const rOuter = 26;
    const rInner = 15;
    const span = 1.25;
    const steps = 10;

    // Outer glowing cyan-gold crescent
    g.fillStyle(0x38bdf8, t * 0.8);
    g.beginPath();
    for (let i = 0; i <= steps; i++) {
      const a = baseAngle - span + (i / steps) * (span * 2);
      const px = this.player.x + Math.cos(a) * rOuter;
      const py = this.player.y + Math.sin(a) * rOuter;
      if (i === 0) g.moveTo(px, py);
      else g.lineTo(px, py);
    }
    for (let i = steps; i >= 0; i--) {
      const a = baseAngle - span + (i / steps) * (span * 2);
      const pinch = Math.sin((i / steps) * Math.PI);
      const r = rOuter - (rOuter - rInner) * pinch;
      g.lineTo(this.player.x + Math.cos(a) * r, this.player.y + Math.sin(a) * r);
    }
    g.closePath();
    g.fillPath();

    // Bright white-gold razor edge
    g.lineStyle(2, 0xfef9c3, t);
    g.beginPath();
    for (let i = 0; i <= steps; i++) {
      const a = baseAngle - span + (i / steps) * (span * 2);
      const px = this.player.x + Math.cos(a) * (rOuter - 1);
      const py = this.player.y + Math.sin(a) * (rOuter - 1);
      if (i === 0) g.moveTo(px, py);
      else g.lineTo(px, py);
    }
    g.strokePath();
  }

  private drawDynamicLayer(powerTarget: PowerTarget | null): void {
    const g = this.dynamicGfx;
    g.clear();

    // Wall torches / crystal braziers
    for (const t of this.room.torches ?? []) {
      const flick = Math.sin(this.elapsedSeconds * 11 + t.x) * 1.6;
      g.fillStyle(0x1e293b, 0.95);
      g.fillRect(t.x - 3, t.y + 2, 6, 8);
      g.lineStyle(1, 0xfbbf24, 0.65);
      g.strokeRect(t.x - 4, t.y + 1, 8, 3);
      g.fillStyle(0xf97316, 0.7);
      g.fillCircle(t.x, t.y - 2, 4.5 + flick * 0.4);
      g.fillStyle(0xfef08a, 0.95);
      g.fillCircle(t.x, t.y - 3, 2.2);
    }

    // Living Verlet ink-and-cyan scarf behind X
    for (let i = 0; i < this.scarfNodes.length - 1; i++) {
      const a = this.scarfNodes[i];
      const b = this.scarfNodes[i + 1];
      const ratio = 1 - i / this.scarfNodes.length;
      g.lineStyle(1 + ratio * 3.2, 0x0ea5e9, ratio * 0.55);
      g.lineBetween(a.x, a.y, b.x, b.y);
      g.lineStyle(0.8 + ratio * 1.4, 0xe0f2fe, ratio * 0.65);
      g.lineBetween(a.x, a.y, b.x, b.y);
    }

    // Visual evolution on X (Symmetry halo + Rotation astrolabe)
    if (this.saveData.unlockedAbilities.includes('symmetry')) {
      const r = 17 + Math.sin(this.elapsedSeconds * 4) * 1.5;
      g.lineStyle(1.1, 0x22d3ee, 0.42);
      g.strokeCircle(this.player.x, this.player.y - 2, r);
    }
    if (this.saveData.unlockedAbilities.includes('rotation')) {
      const a = this.elapsedSeconds * 1.6;
      const rad = 21;
      g.lineStyle(1.1, 0xfbbf24, 0.48);
      for (let k = 0; k < 4; k++) {
        const t0 = a + (k * Math.PI) / 2;
        const t1 = a + ((k + 1) * Math.PI) / 2;
        g.lineBetween(
          this.player.x + Math.cos(t0) * rad,
          this.player.y - 2 + Math.sin(t0) * rad,
          this.player.x + Math.cos(t1) * rad,
          this.player.y - 2 + Math.sin(t1) * rad
        );
      }
    }

    // Living Animation-vs-Math construction lines for Le Miroir boss
    const boss = this.enemies.find((e) => e.kind === 'mirror-boss' && e.alive);
    if (boss) {
      g.lineStyle(1.2, boss.telegraphTimer > 0 ? 0xf43f5e : 0xc084fc, 0.35);
      g.lineBetween(this.player.x, this.player.y, boss.mirrorAxisX, this.player.y);
      g.lineBetween(boss.mirrorAxisX, this.player.y, boss.x, boss.y);
      if (boss.telegraphTimer > 0) {
        g.lineStyle(2, 0xf43f5e, 0.9);
        g.strokeCircle(boss.x, boss.y, 30);
      }
    }

    // Steles
    for (const s of this.room.steles ?? []) {
      const unlocked = this.saveData.unlockedAbilities.includes(s.ability);
      g.fillStyle(unlocked ? 0x0e7490 : 0x22d3ee, unlocked ? 0.35 : 0.78);
      g.fillRect(s.x - 6, s.y - 14, 12, 24);
      g.lineStyle(1.5, 0x67e8f9, 1);
      g.strokeRect(s.x - 6, s.y - 14, 12, 24);
    }

    // Altars
    for (const a of this.room.altars ?? []) {
      g.lineStyle(1.8, 0xfde047, 0.95);
      g.strokeTriangle(a.x, a.y - 12, a.x - 9, a.y + 8, a.x + 9, a.y + 8);
      g.fillStyle(0xfef08a, 0.55);
      g.fillCircle(a.x, a.y, 4);
    }

    // Rotatable blocks
    for (const b of this.rotBlocks) {
      const r = rotatableToRect(b);
      const targeted = powerTarget?.id === b.id;
      g.fillStyle(0xf59e0b, targeted ? 0.42 : 0.24);
      g.fillRect(r.x, r.y, r.width, r.height);
      g.lineStyle(targeted ? 2.2 : 1.6, 0xf59e0b, targeted ? 1 : 0.75);
      g.strokeRect(r.x, r.y, r.width, r.height);
      g.fillStyle(0xfef08a, 1);
      g.fillCircle(b.cx, b.cy, 2.8);
    }

    // Translatable, Scalable & Probabilistic blocks
    for (const b of this.transBlocks) {
      const r = translatableToRect(b);
      g.fillStyle(0x06b6d4, 0.3);
      g.fillRect(r.x, r.y, r.width, r.height);
      g.lineStyle(1.8, 0x22d3ee, 0.95);
      g.strokeRect(r.x, r.y, r.width, r.height);
    }
    for (const b of this.scaleBlocks) {
      const r = scalableToRect(b);
      g.fillStyle(0x10b981, 0.3);
      g.fillRect(r.x, r.y, r.width, r.height);
      g.lineStyle(1.8, 0x34d399, 0.95);
      g.strokeRect(r.x, r.y, r.width, r.height);
    }
    for (const t of this.room.probabilisticTiles ?? []) {
      const safe = isProbTileSafe(t, this.elapsedSeconds);
      g.fillStyle(safe ? 0x38bdf8 : 0xf43f5e, 0.35);
      g.fillRect(t.x, t.y, t.width, t.height);
      g.lineStyle(1.6, safe ? 0x38bdf8 : 0xf43f5e, 0.95);
      g.strokeRect(t.x, t.y, t.width, t.height);
    }

    // Vibrant living Symmetry axes
    for (const f of this.fields) {
      const active = powerTarget?.kind === 'symmetry' && powerTarget.id === f.id;
      const offset = (this.elapsedSeconds * 28) % 12;
      g.lineStyle(active ? 2.4 : 1.3, active ? 0x22d3ee : 0x818cf8, active ? 0.95 : 0.55);
      if (f.axis.kind === 'vertical') {
        for (let y = -12 + offset; y < this.room.height; y += 12) {
          g.lineBetween(f.axis.x, Math.max(0, y), f.axis.x, Math.min(y + 6, this.room.height));
        }
      } else {
        for (let x = -12 + offset; x < this.room.width; x += 12) {
          g.lineBetween(Math.max(0, x), f.axis.y, Math.min(x + 6, this.room.width), f.axis.y);
        }
      }
    }

    // Diegetic target halo
    if (powerTarget) {
      const locked = powerTarget.kind === 'locked';
      g.lineStyle(1.8, locked ? 0x94a3b8 : 0xfef08a, 0.9);
      g.strokeCircle(powerTarget.x, powerTarget.y, 15);
      this.powerCueText
        .setPosition(powerTarget.x, powerTarget.y - 17)
        .setText(locked ? `🔒 ${ABILITY_LABELS[powerTarget.required]}` : '[E / ✦]')
        .setColor(locked ? '#94a3b8' : '#fef08a')
        .setVisible(true);
    } else {
      this.powerCueText.setVisible(false);
    }

    // Portals (glowing runic archway frame)
    const pulse = 1 + 0.08 * Math.sin(this.time.now * 0.006);
    for (const p of [this.room.exit, ...(this.room.extraPortals ?? [])]) {
      const locked = this.isPortalLocked(p);
      const ex = p.x + p.width / 2;
      const ey = p.y + p.height / 2;
      g.fillStyle(locked ? 0x334155 : 0xfacc15, locked ? 0.12 : 0.16);
      g.fillRect(p.x, p.y, p.width, p.height);
      g.lineStyle(2, locked ? 0x64748b : 0xfacc15, locked ? 0.5 : 0.95);
      g.strokeRect(
        ex - p.width * 0.42 * pulse,
        ey - p.height * 0.42 * pulse,
        p.width * 0.84 * pulse,
        p.height * 0.84 * pulse
      );
    }

    // Symmetry ghost target & teleport energy beam
    if (powerTarget?.kind === 'symmetry') {
      g.lineStyle(1.5, 0x22d3ee, 0.55);
      g.strokeCircle(powerTarget.target.x, powerTarget.target.y, 10);
    }
    if (this.flashTimer > 0 && this.lastTeleportFrom) {
      g.lineStyle(3, 0x22d3ee, (this.flashTimer / 0.26) * 0.9);
      g.lineBetween(this.lastTeleportFrom.x, this.lastTeleportFrom.y, this.player.x, this.player.y);
      g.lineStyle(1.2, 0xffffff, (this.flashTimer / 0.26) * 0.95);
      g.lineBetween(this.lastTeleportFrom.x, this.lastTeleportFrom.y, this.player.x, this.player.y);
    }
  }

  private drawHudLayer(powerTarget: PowerTarget | null): void {
    const g = this.hudGfx;
    g.clear();

    // 5 crystalline HP shards top-left (960x540 HUD)
    for (let i = 0; i < this.player.maxHp; i++) {
      const hx = 26 + i * 24;
      const hy = 22;
      g.beginPath();
      g.moveTo(hx, hy - 8);
      g.lineTo(hx + 8, hy);
      g.lineTo(hx, hy + 8);
      g.lineTo(hx - 8, hy);
      g.closePath();
      if (i < this.player.hp) {
        g.fillStyle(0x38bdf8, 1);
        g.fillPath();
        g.lineStyle(1.2, 0xe0f2fe, 0.9);
        g.strokePath();
      } else {
        g.lineStyle(1.6, 0x475569, 0.9);
        g.strokePath();
      }
    }

    if (powerTarget && powerTarget.kind !== 'locked') {
      this.powerHudLabel.setText(`✦ ${ABILITY_LABELS[powerTarget.kind]} [E]`);
    } else {
      this.powerHudLabel.setText(
        `Pouvoirs : ${this.saveData.unlockedAbilities.length}/2 · [M] Carte · [C] Carnet`
      );
    }

    // Fixed bottom-center Boss HP bar
    const boss = this.enemies.find((e) => isBossKind(e.kind) && e.alive);
    if (boss) {
      const barW = 420;
      const barX = 480 - barW / 2;
      const barY = 498;
      const vulnerable = boss.phase === 1 || boss.stunTimer > 0;
      g.fillStyle(0x040711, 0.92);
      g.fillRect(barX - 4, barY - 4, barW + 8, 18);
      g.lineStyle(1.5, 0xfbbf24, 0.75);
      g.strokeRect(barX - 4, barY - 4, barW + 8, 18);
      g.fillStyle(vulnerable ? 0x22d3ee : 0xc084fc, 1);
      g.fillRect(barX, barY, (barW * boss.hp) / boss.maxHp, 10);

      const baseName = BOSS_NAMES[boss.kind] ?? 'GARDIEN';
      this.bossHudLabel.setText(baseName).setVisible(true);
    } else {
      this.bossHudLabel.setVisible(false);
    }
  }

  private drawDebugLayer(powerTarget: PowerTarget | null): void {
    this.debugGfx.clear();
    if (!this.showDebug) return;

    const fps = Math.round(this.game.loop.actualFps);
    this.debugLabel.setText(
      `FPS:${fps} HP:${this.player.hp}/${this.player.maxHp} pos:(${this.player.x.toFixed(0)},${this.player.y.toFixed(0)}) ` +
        `g:${this.player.grounded} wall:${this.player.wallDir} dash:${this.player.dashTimer > 0} ` +
        `tgt:${powerTarget ? powerTarget.kind : 'none'} lights:${this.roomLights.length + 1}`
    );

    this.debugGfx.lineStyle(1, 0xfacc15, 0.9);
    this.debugGfx.strokeRect(
      this.player.x - this.player.width / 2,
      this.player.y - this.player.height / 2,
      this.player.width,
      this.player.height
    );
  }
}
