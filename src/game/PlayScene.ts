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
import { initVisualAssets, preloadBlenderSprites } from './VisualAssets';

const ABILITY_LABELS: Record<AbilityId, string> = {
  symmetry: 'Symétrie',
  rotation: 'Rotation',
  translation: 'Translation',
  scale: 'Échelle',
  probability: 'Probabilités'
};

const BOSS_NAMES: Record<string, string> = {
  'mirror-boss': 'LE MIROIR',
  'boss-sequence': 'GARDIEN DE LA SUITE',
  'boss-croupier': 'LE CROUPIER',
  'boss-graph': 'LE GRAND GRAPHE'
};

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

  private hudCam!: Phaser.Cameras.Scene2D.Camera;
  private bgFar!: Phaser.GameObjects.Image;
  private bgMid!: Phaser.GameObjects.TileSprite;
  private staticSprites: Phaser.GameObjects.GameObject[] = [];
  private worldGfx!: Phaser.GameObjects.Graphics;
  private dynamicGfx!: Phaser.GameObjects.Graphics;
  private debugGfx!: Phaser.GameObjects.Graphics;
  private hudGfx!: Phaser.GameObjects.Graphics;
  private mapGfx!: Phaser.GameObjects.Graphics;

  private playerSprite!: Phaser.GameObjects.Sprite;
  private enemySprites = new Map<string, Phaser.GameObjects.Sprite>();
  private sparkEmitter!: Phaser.GameObjects.Particles.ParticleEmitter;
  private dustEmitter!: Phaser.GameObjects.Particles.ParticleEmitter;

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
  private lastTeleportFrom: Vec2 | null = null;
  private cameraTarget = { x: 0, y: 0 };

  constructor() {
    super('PlayScene');
  }

  preload(): void {
    preloadBlenderSprites(this);
  }

  create(): void {
    initVisualAssets(this);
    this.inputCtrl = new InputController(this);
    this.saveData = this.saveStore.load(ROOMS[0].id);

    this.input.keyboard?.on('keydown', () => this.sfx.unlock());
    this.input.on('pointerdown', () => this.sfx.unlock());

    const mainCam = this.cameras.main;
    mainCam.setZoom(2);
    this.hudCam = this.cameras.add(0, 0, 960, 540);
    this.hudCam.setScroll(0, 0).setZoom(1);

    if (this.game.renderer.type === Phaser.WEBGL) {
      Phaser.Actions.AddEffectBloom(mainCam, {
        threshold: 0.78,
        blurRadius: 2,
        blurSteps: 3,
        blurQuality: 1,
        blendAmount: 0.35
      });
      mainCam.filters.external.addVignette(0.5, 0.5, 0.45, 0.32);
    }

    // Parallax backdrop (world camera only)
    this.bgFar = this.add
      .image(480, 270, 'bg-far')
      .setScale(0.5)
      .setScrollFactor(0)
      .setDepth(-20);
    this.bgMid = this.add
      .tileSprite(480, 270, 960, 540, 'bg-mid')
      .setScale(0.5)
      .setScrollFactor(0)
      .setDepth(-15)
      .setAlpha(0.75);

    this.worldGfx = this.add.graphics().setDepth(2);
    this.dynamicGfx = this.add.graphics().setDepth(12);
    this.debugGfx = this.add.graphics().setDepth(25);

    this.dustEmitter = this.add
      .particles(320, 135, 'particle-spark', {
        x: { min: -360, max: 360 },
        y: { min: -130, max: 130 },
        speedY: { min: -10, max: -2 },
        speedX: { min: -5, max: 5 },
        scale: { start: 0.35, end: 0 },
        alpha: { start: 0.35, end: 0 },
        tint: [0x38bdf8, 0xfde047],
        lifespan: 3400,
        frequency: 180
      })
      .setDepth(5);

    this.sparkEmitter = this.add
      .particles(0, 0, 'particle-spark', {
        speed: { min: 40, max: 140 },
        scale: { start: 0.65, end: 0 },
        alpha: { start: 0.95, end: 0 },
        lifespan: 320,
        emitting: false
      })
      .setDepth(22);

    this.playerSprite = this.add.sprite(0, 0, 'hero-x').setScale(0.5).setDepth(15);
    if (this.game.renderer.type === Phaser.WEBGL) {
      this.playerSprite.enableFilters();
      this.playerSprite.filters?.internal.addGlow(0x38bdf8, 1.8, 0, 1);
    }

    this.powerCueText = this.add
      .text(0, 0, '', {
        fontFamily: 'monospace',
        fontSize: '9px',
        color: '#fef08a',
        backgroundColor: '#0f172add',
        padding: { x: 4, y: 2 }
      })
      .setOrigin(0.5, 1)
      .setDepth(40)
      .setVisible(false);

    this.endingBanner = this.add
      .text(240, 112, '', {
        fontFamily: 'monospace',
        fontSize: '10px',
        color: '#e0f2fe',
        align: 'center',
        backgroundColor: '#0f172add',
        padding: { x: 10, y: 8 }
      })
      .setOrigin(0.5)
      .setDepth(45)
      .setVisible(false);

    this.hudCam.ignore([
      this.bgFar,
      this.bgMid,
      this.worldGfx,
      this.dynamicGfx,
      this.debugGfx,
      this.dustEmitter,
      this.sparkEmitter,
      this.playerSprite,
      this.powerCueText,
      this.endingBanner
    ]);

    // HD HUD objects (hudCam only, 960x540)
    this.hudGfx = this.add.graphics().setScrollFactor(0).setDepth(80);
    this.roomLabel = this.add
      .text(944, 14, '', { fontFamily: 'monospace', fontSize: '15px', color: '#e2e8f0' })
      .setOrigin(1, 0)
      .setScrollFactor(0)
      .setDepth(81);

    this.powerHudLabel = this.add
      .text(18, 42, '', { fontFamily: 'monospace', fontSize: '13px', color: '#38bdf8' })
      .setScrollFactor(0)
      .setDepth(81);

    this.bossHudLabel = this.add
      .text(480, 492, '', { fontFamily: 'monospace', fontSize: '14px', color: '#e2e8f0' })
      .setOrigin(0.5, 1)
      .setScrollFactor(0)
      .setDepth(82)
      .setVisible(false);

    this.toastLabel = this.add
      .text(480, 72, '', {
        fontFamily: 'monospace',
        fontSize: '14px',
        color: '#fde047',
        backgroundColor: '#0f172add',
        padding: { x: 10, y: 5 }
      })
      .setOrigin(0.5)
      .setScrollFactor(0)
      .setDepth(85)
      .setVisible(false);

    this.debugLabel = this.add
      .text(18, 66, '', {
        fontFamily: 'monospace',
        fontSize: '12px',
        color: '#38bdf8',
        backgroundColor: '#0f172acc',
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
    const bg = this.add.rectangle(480, 270, 740, 380, 0x0b1222, 0.95).setStrokeStyle(2, 0x38bdf8);
    this.journalText = this.add
      .text(136, 106, '', {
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
    const bg = this.add.rectangle(480, 270, 620, 380, 0x0b1222, 0.95).setStrokeStyle(2, 0x818cf8);
    const title = this.add
      .text(480, 102, 'CARTE DES RUINES (M pour fermer)', {
        fontFamily: 'monospace',
        fontSize: '17px',
        color: '#e2e8f0'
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

  private loadRoom(roomId: string, spawnOverride?: Vec2, preserveHp?: number): void {
    this.room = getRoomById(roomId);
    this.saveData.currentRoomId = this.room.id;
    if (!this.saveData.visitedRooms.includes(this.room.id)) {
      this.saveData.visitedRooms.push(this.room.id);
    }
    this.saveStore.save(this.saveData);

    this.rotBlocks = (this.room.rotatableBlocks ?? []).map((b) => ({ ...b }));
    this.transBlocks = (this.room.translatableBlocks ?? []).map((b) => ({ ...b }));
    this.scaleBlocks = (this.room.scalableBlocks ?? []).map((b) => ({ ...b }));
    this.fields = roomToSymmetryFields(this.room);
    this.enemies = (this.room.enemies ?? []).map(createEnemyState);

    const sx = spawnOverride?.x ?? this.room.spawn.x;
    const sy = spawnOverride?.y ?? this.room.spawn.y;
    const freshPlayer = createPlayerState(sx, sy);
    this.player = preserveHp !== undefined ? { ...freshPlayer, hp: preserveHp } : freshPlayer;

    this.rebuildWorld();
    this.syncEnemySprites();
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
          `TU ES X = LA SOLUTION DE L'ORIGINE\n\n` +
            `Vitrine Ruines géométriques terminée !\n` +
            `Règles comprises : ${count} · Boss vaincu : Le Miroir\n` +
            `Prends le portail à droite pour revenir à l'Origine.`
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
            color: '#fde047'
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
          color: '#22d3ee'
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
      if (e.kind === 'mirror') {
        const s = this.add.sprite(e.x, e.y, 'enemy-mirror').setScale(0.45).setDepth(14).play('mirror-idle');
        this.hudCam.ignore(s);
        this.enemySprites.set(e.id, s);
      } else if (e.kind === 'sentinel') {
        const s = this.add.sprite(e.x, e.y, 'enemy-sentinel').setScale(0.45).setDepth(14).play('sentinel-idle');
        this.hudCam.ignore(s);
        this.enemySprites.set(e.id, s);
      } else if (e.kind === 'mirror-boss') {
        const s = this.add.sprite(e.x, e.y, 'boss-mirror').setScale(0.52).setDepth(14).play('boss-idle');
        if (this.game.renderer.type === Phaser.WEBGL) {
          s.enableFilters();
          s.filters?.internal.addGlow(0xc084fc, 2, 0, 1);
        }
        this.hudCam.ignore(s);
        this.enemySprites.set(e.id, s);
      }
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

    // Subtle geometric coordinates grid
    g.lineStyle(1, 0x1e293b, 0.3);
    for (let x = 0; x <= this.room.width; x += 32) g.lineBetween(x, 0, x, this.room.height);
    for (let y = 0; y <= this.room.height; y += 32) g.lineBetween(0, y, this.room.width, y);

    for (const r of this.room.platforms) {
      if (r.kind === 'hazard') {
        const ts = this.add
          .tileSprite(r.x + r.width / 2, r.y + r.height / 2, r.width, r.height, 'tile-hazard')
          .setDepth(3);
        this.hudCam.ignore(ts);
        this.staticSprites.push(ts);
        g.lineStyle(1, 0xf43f5e, 0.75);
        g.strokeRect(r.x, r.y, r.width, r.height);
      } else {
        const ts = this.add
          .tileSprite(r.x + r.width / 2, r.y + r.height / 2, r.width, r.height, 'tile-ruin')
          .setDepth(1);
        this.hudCam.ignore(ts);
        this.staticSprites.push(ts);
        g.lineStyle(1.4, 0x475569, 0.9);
        g.strokeRect(r.x, r.y, r.width, r.height);
        g.lineStyle(1.5, 0x38bdf8, 0.45);
        g.lineBetween(r.x, r.y, r.x + r.width, r.y);
      }
    }

    if (this.world.curveSegments.length > 0) {
      g.lineStyle(5, 0x10b981, 0.25);
      for (const seg of this.world.curveSegments) {
        g.lineBetween(seg.p0.x, seg.p0.y, seg.p1.x, seg.p1.y);
      }
      g.lineStyle(2, 0x34d399, 1);
      for (const seg of this.world.curveSegments) {
        g.lineBetween(seg.p0.x, seg.p0.y, seg.p1.x, seg.p1.y);
      }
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

    this.bgMid.tilePositionX = this.cameras.main.scrollX * 0.35;

    if (input.menuJustPressed) {
      this.saveStore.save(this.saveData);
      this.scene.start('TitleScene');
      return;
    }

    if (this.toastTimer > 0) {
      this.toastTimer -= dt;
      if (this.toastTimer <= 0) this.toastLabel.setVisible(false);
    }
    if (this.altarCooldown > 0) {
      this.altarCooldown -= dt;
    }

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

    if (wasDash <= 0 && this.player.dashTimer > 0) {
      this.sfx.dash();
      this.emitBurst(this.player.x, this.player.y, 0x38bdf8, 10);
    }
    if (wasGrounded && !this.player.grounded && this.player.vy < 0) {
      this.sfx.jump();
      this.emitBurst(this.player.x, this.player.y + 10, 0x94a3b8, 6);
    } else if (!wasGrounded && this.player.grounded) {
      this.emitBurst(this.player.x, this.player.y + 10, 0x64748b, 6);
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
          this.emitBurst(stele.x, stele.y, 0x22d3ee, 20);
          this.unlockJournal(stele.ability);
          this.showToast(`Pouvoir débloqué : ${ABILITY_LABELS[stele.ability]} [E / ✦]`);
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
          this.emitBurst(altar.x, altar.y, 0xfde047, 16);
          this.showToast('Autel : Vie & point de sauvegarde restaurés');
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
        if (powerTarget.kind === 'symmetry') {
          this.lastTeleportFrom = { x: this.player.x, y: this.player.y };
          this.flashTimer = 0.22;
          this.emitBurst(this.player.x, this.player.y, 0x22d3ee, 14);
          this.sfx.symmetry();
        } else {
          this.emitBurst(powerTarget.x, powerTarget.y, 0xf59e0b, 12);
          this.sfx.rotate();
        }
        const executed = executePowerTarget(this.player, powerTarget, powerCtx);
        this.player = executed.player;
        if (powerTarget.kind === 'symmetry') {
          this.emitBurst(this.player.x, this.player.y, 0x22d3ee, 14);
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

    // 4-Directional Slash
    if (input.attackJustPressed) {
      const aim: SlashAimDir = input.up
        ? 'up'
        : input.down && !this.player.grounded
          ? 'down'
          : this.player.facing === 1
            ? 'right'
            : 'left';
      this.slashAim = aim;
      this.slashTimer = 0.14;
      this.sfx.slash();
      const slashRes = applyPlayerSlash(this.player, this.enemies, aim);
      this.enemies = slashRes.enemies;
      if (slashRes.hitCount > 0) {
        this.sfx.hit();
        this.hitstopTimer = 0.045;
        this.cameras.main.shake(70, 0.005);
        this.emitBurst(this.player.x + this.player.facing * 14, this.player.y, 0xfef08a, 14);
        if (slashRes.pogoBounce) {
          this.player = { ...this.player, vy: -260, grounded: false };
        }
        for (const e of this.enemies) {
          if (isBossKind(e.kind) && !e.alive && !this.saveData.defeatedBosses.includes(e.kind)) {
            this.saveData.defeatedBosses.push(e.kind);
            this.saveStore.save(this.saveData);
            this.emitBurst(e.x, e.y, 0xc084fc, 28);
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
          this.emitBurst(this.player.x, this.player.y, 0xf43f5e, 14);
          this.cameras.main.shake(100, 0.007);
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

    this.updateSprites();
    this.drawDynamicLayer(powerTarget);
    this.drawHudLayer(powerTarget);
    this.drawDebugLayer(powerTarget);
  }

  private updateSprites(): void {
    // Player Blender sprite & animation state
    this.playerSprite.setPosition(this.player.x, this.player.y - 2);
    this.playerSprite.setFlipX(this.player.facing === -1);
    const blinkHide = this.player.invulnTimer > 0 && Math.floor(this.elapsedSeconds * 18) % 2 === 0;
    this.playerSprite.setVisible(!blinkHide);

    const animKey =
      this.slashTimer > 0
        ? 'x-attack'
        : this.player.dashTimer > 0
          ? 'x-dash'
          : !this.player.grounded && this.player.vy < 0
            ? 'x-jump'
            : !this.player.grounded
              ? 'x-fall'
              : Math.abs(this.player.vx) > 16
                ? 'x-run'
                : 'x-idle';

    if (this.playerSprite.anims.currentAnim?.key !== animKey) {
      this.playerSprite.play(animKey);
    }

    // Enemy Blender sprites
    for (const e of this.enemies) {
      const sprite = this.enemySprites.get(e.id);
      if (!sprite) continue;
      if (!e.alive) {
        sprite.setVisible(false);
        continue;
      }
      sprite.setVisible(true).setPosition(e.x, e.y);
      if (e.hitFlashTimer > 0 || e.invulnTimer > 0) {
        sprite.setTint(0xffffff);
        sprite.setTintFill();
      } else {
        sprite.clearTint();
      }
      if (e.kind === 'mirror-boss') {
        const bKey =
          e.stunTimer > 0
            ? 'boss-stun'
            : e.telegraphTimer > 0
              ? 'boss-telegraph'
              : e.dashTimer <= 0
                ? 'boss-dash'
                : 'boss-idle';
        if (sprite.anims.currentAnim?.key !== bKey) {
          sprite.play(bKey);
        }
      }
    }
  }

  private drawDynamicLayer(powerTarget: PowerTarget | null): void {
    const g = this.dynamicGfx;
    g.clear();

    // Visual evolution on X based on unlocked powers
    if (this.saveData.unlockedAbilities.includes('symmetry')) {
      const r = 15 + Math.sin(this.elapsedSeconds * 4) * 1.5;
      g.lineStyle(1, 0x22d3ee, 0.35);
      g.strokeCircle(this.player.x, this.player.y, r);
    }
    if (this.saveData.unlockedAbilities.includes('rotation')) {
      const a = this.elapsedSeconds * 1.8;
      const rad = 18;
      g.lineStyle(1, 0xfbbf24, 0.45);
      for (let k = 0; k < 4; k++) {
        const t0 = a + (k * Math.PI) / 2;
        const t1 = a + ((k + 1) * Math.PI) / 2;
        g.lineBetween(
          this.player.x + Math.cos(t0) * rad,
          this.player.y + Math.sin(t0) * rad,
          this.player.x + Math.cos(t1) * rad,
          this.player.y + Math.sin(t1) * rad
        );
      }
    }

    // Steles
    for (const s of this.room.steles ?? []) {
      const unlocked = this.saveData.unlockedAbilities.includes(s.ability);
      g.fillStyle(unlocked ? 0x0e7490 : 0x22d3ee, unlocked ? 0.35 : 0.75);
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
      g.fillStyle(0xf59e0b, targeted ? 0.38 : 0.22);
      g.fillRect(r.x, r.y, r.width, r.height);
      g.lineStyle(targeted ? 2.2 : 1.6, 0xf59e0b, targeted ? 1 : 0.7);
      g.strokeRect(r.x, r.y, r.width, r.height);
      g.fillStyle(0xfef08a, 1);
      g.fillCircle(b.cx, b.cy, 2.5);
    }

    // Translatable & Scalable blocks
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

    // Probabilistic tiles
    for (const t of this.room.probabilisticTiles ?? []) {
      const safe = isProbTileSafe(t, this.elapsedSeconds);
      g.fillStyle(safe ? 0x38bdf8 : 0xf43f5e, 0.35);
      g.fillRect(t.x, t.y, t.width, t.height);
      g.lineStyle(1.6, safe ? 0x38bdf8 : 0xf43f5e, 0.95);
      g.strokeRect(t.x, t.y, t.width, t.height);
    }

    // Symmetry axes
    for (const f of this.fields) {
      const active = powerTarget?.kind === 'symmetry' && powerTarget.id === f.id;
      g.lineStyle(active ? 2.2 : 1.3, active ? 0x22d3ee : 0x818cf8, active ? 0.95 : 0.5);
      if (f.axis.kind === 'vertical') {
        for (let y = 0; y < this.room.height; y += 12) {
          g.lineBetween(f.axis.x, y, f.axis.x, Math.min(y + 6, this.room.height));
        }
      } else {
        for (let x = 0; x < this.room.width; x += 12) {
          g.lineBetween(x, f.axis.y, Math.min(x + 6, this.room.width), f.axis.y);
        }
      }
    }

    // Diegetic target halo
    if (powerTarget) {
      const locked = powerTarget.kind === 'locked';
      g.lineStyle(1.8, locked ? 0x94a3b8 : 0xfef08a, 0.9);
      g.strokeCircle(powerTarget.x, powerTarget.y, 14);
      this.powerCueText
        .setPosition(powerTarget.x, powerTarget.y - 16)
        .setText(locked ? `🔒 ${ABILITY_LABELS[powerTarget.required]}` : '[E / ✦]')
        .setColor(locked ? '#94a3b8' : '#fef08a')
        .setVisible(true);
    } else {
      this.powerCueText.setVisible(false);
    }

    // Portals
    const pulse = 1 + 0.1 * Math.sin(this.time.now * 0.006);
    for (const p of [this.room.exit, ...(this.room.extraPortals ?? [])]) {
      const locked = this.isPortalLocked(p);
      const ex = p.x + p.width / 2;
      const ey = p.y + p.height / 2;
      g.lineStyle(2, locked ? 0x64748b : 0xfacc15, locked ? 0.45 : 0.95);
      g.strokeRect(
        ex - p.width * 0.4 * pulse,
        ey - p.height * 0.4 * pulse,
        p.width * 0.8 * pulse,
        p.height * 0.8 * pulse
      );
    }

    // Symmetry Ghost Preview
    if (powerTarget?.kind === 'symmetry') {
      g.lineStyle(1.5, 0x22d3ee, 0.5);
      g.strokeCircle(powerTarget.target.x, powerTarget.target.y, 9);
    }

    // Teleport beam
    if (this.flashTimer > 0 && this.lastTeleportFrom) {
      g.lineStyle(2.5, 0x22d3ee, (this.flashTimer / 0.22) * 0.85);
      g.lineBetween(this.lastTeleportFrom.x, this.lastTeleportFrom.y, this.player.x, this.player.y);
    }

    // Slash arc
    if (this.slashTimer > 0) {
      const alpha = this.slashTimer / 0.14;
      const sx =
        this.slashAim === 'right'
          ? this.player.x + 16
          : this.slashAim === 'left'
            ? this.player.x - 16
            : this.player.x;
      const sy =
        this.slashAim === 'up'
          ? this.player.y - 18
          : this.slashAim === 'down'
            ? this.player.y + 18
            : this.player.y;
      g.lineStyle(2.8, 0xfef08a, alpha);
      g.strokeCircle(sx, sy, 13);
    }
  }

  private drawHudLayer(powerTarget: PowerTarget | null): void {
    const g = this.hudGfx;
    g.clear();

    // 5 crystalline HP fragments top-left (960x540 HUD)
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

    // Fixed bottom-center Boss HP bar (960x540 HUD)
    const boss = this.enemies.find((e) => isBossKind(e.kind) && e.alive);
    if (boss) {
      const barW = 400;
      const barX = 480 - barW / 2;
      const barY = 500;
      const vulnerable = boss.phase === 1 || boss.stunTimer > 0;
      g.fillStyle(0x0f172a, 0.92);
      g.fillRect(barX - 3, barY - 3, barW + 6, 16);
      g.lineStyle(1.5, 0x475569, 1);
      g.strokeRect(barX - 3, barY - 3, barW + 6, 16);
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
        `tgt:${powerTarget ? powerTarget.kind : 'none'} deaths:${this.saveData.deaths}`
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
