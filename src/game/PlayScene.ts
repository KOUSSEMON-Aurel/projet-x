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
  buildBossGraphArenaCurves,
  createEnemyState,
  isBossKind,
  playerTouchesEnemy,
  playerTouchesProjectile,
  spawnBossWaveProjectiles,
  stepEnemy,
  stepProjectiles,
  type EnemyProjectile,
  type EnemyState,
  type SlashAimDir
} from '../core/entities/Enemy';
import { JOURNAL_CATALOG, type JournalEntryId } from '../core/journal/Journal';
import type { Vec2 } from '../core/math/symmetry';
import { rectsOverlap } from '../core/physics/geometry';
import {
  createPlayerState,
  damagePlayer,
  gainAxiomOnHit,
  PLAYER_CONSTANTS,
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
  scale: 'Homothétie',
  probability: 'Lecture des Chances'
};

const BOSS_NAMES: Record<string, string> = {
  'mirror-boss': 'LE MIROIR · GARDIEN DES AXES',
  'boss-sequence': 'LE GARDIEN DE LA SUITE',
  'boss-croupier': 'LE CROUPIER DES LOIS',
  'boss-graph': 'LE GRAND GRAPHE'
};

const ZONE_PALETTES: Record<string, { bgTint: number; rayTint: number; title: string }> = {
  hub: { bgTint: 0xdbeafe, rayTint: 0xbae6fd, title: 'SANCTUAIRE DE L’ORIGINE' },
  geometry: { bgTint: 0xe0e7ff, rayTint: 0xfde68a, title: 'RUINES GÉOMÉTRIQUES' },
  sequences: { bgTint: 0xa7f3d0, rayTint: 0x5eead4, title: 'FORÊT DES SUITES' },
  probability: { bgTint: 0xe9d5ff, rayTint: 0xf0abfc, title: 'CAVERNES DES PROBABILITÉS' },
  functions: { bgTint: 0xbae6fd, rayTint: 0x38bdf8, title: 'CITÉ DES FONCTIONS' },
  ending: { bgTint: 0xfef08a, rayTint: 0xffffff, title: 'LA RÉVÉLATION' }
};

interface AfterimageGhost {
  alpha: number;
  sprite: Phaser.GameObjects.Image;
}

export class PlayScene extends Phaser.Scene {
  private inputCtrl!: InputController;
  private sfx = new SoundFX();
  private saveStore = new LocalSaveStore();
  private saveData!: SaveData;

  private room!: RoomDefinition;
  private lastZone = '';
  private world!: PhysicsWorld;
  private fields: SymmetryField[] = [];
  private rotBlocks: RotatableBlockState[] = [];
  private transBlocks: TranslatableBlockSpec[] = [];
  private scaleBlocks: ScalableBlockSpec[] = [];
  private enemies: EnemyState[] = [];
  private projectiles: EnemyProjectile[] = [];
  private player!: PlayerState;

  private isWebGL = false;
  private hudCam!: Phaser.Cameras.Scene2D.Camera;
  private bgCathedral!: Phaser.GameObjects.Image;
  private fogBand!: Phaser.GameObjects.TileSprite;
  private godRays: Phaser.GameObjects.Image[] = [];
  private fgPillars: Phaser.GameObjects.Image[] = [];
  private staticSprites: Phaser.GameObjects.GameObject[] = [];
  private dynBlockSprites = new Map<string, Phaser.GameObjects.TileSprite>();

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

  private scarfNodes: Vec2[] = [];
  private visualScaleX = 0.28;
  private visualScaleY = 0.28;
  private readonly baseHeroScale = 0.28;
  private afterimages: AfterimageGhost[] = [];
  private ghostSpawnTimer = 0;

  // Clean minimalist UI (no boxy debug backgrounds!)
  private cornerNavHint!: Phaser.GameObjects.Text;
  private bossHudLabel!: Phaser.GameObjects.Text;
  private zoneCardContainer!: Phaser.GameObjects.Container;
  private zoneCardTitle!: Phaser.GameObjects.Text;
  private zoneCardSub!: Phaser.GameObjects.Text;
  private zoneCardTimer = 0;
  private bannerText!: Phaser.GameObjects.Text;
  private bannerTimer = 0;
  private debugLabel!: Phaser.GameObjects.Text;
  private endingBanner!: Phaser.GameObjects.Text;
  private probLabels: Phaser.GameObjects.Text[] = [];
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
      // Bright, crisp ambient so carved stone & painted props are rich and luminous (no dark tunnel!)
      this.lights.enable().setAmbientColor(0x889cc4);
      this.playerLight = this.lights.addLight(0, 0, 250, 0x38bdf8, 1.45);
      Phaser.Actions.AddEffectBloom(mainCam, {
        threshold: 0.78,
        blurRadius: 2,
        blurSteps: 3,
        blurQuality: 1,
        blendAmount: 0.36
      });
    }

    // Unlit full-luminosity painted cathedral backdrop (prevents moving oval spotlight on sky!)
    this.bgCathedral = this.add
      .image(480, 270, 'bg-cathedral')
      .setScale(0.56)
      .setScrollFactor(0)
      .setDepth(-20);

    this.godRays = [
      this.add
        .image(390, 240, 'god-ray')
        .setScale(0.55, 0.6)
        .setAngle(20)
        .setScrollFactor(0)
        .setBlendMode(Phaser.BlendModes.ADD)
        .setAlpha(0.18)
        .setDepth(-10),
      this.add
        .image(565, 240, 'god-ray')
        .setScale(0.65, 0.6)
        .setAngle(20)
        .setScrollFactor(0)
        .setBlendMode(Phaser.BlendModes.ADD)
        .setAlpha(0.14)
        .setDepth(-10)
    ];

    this.worldGfx = this.add.graphics().setDepth(3);
    this.fogBand = this.add
      .tileSprite(480, 386, 960, 128, 'fog-band')
      .setScale(0.55)
      .setScrollFactor(0)
      .setBlendMode(Phaser.BlendModes.ADD)
      .setAlpha(0.45)
      .setDepth(5);
    this.dynamicGfx = this.add.graphics().setDepth(12);
    this.slashGfx = this.add.graphics().setBlendMode(Phaser.BlendModes.ADD).setDepth(21);
    this.debugGfx = this.add.graphics().setDepth(28);

    this.dustEmitter = this.add
      .particles(360, 160, 'particle-spark', {
        x: { min: -400, max: 400 },
        y: { min: -160, max: 160 },
        speedY: { min: -12, max: -3 },
        speedX: { min: -6, max: 6 },
        scale: { start: 0.4, end: 0 },
        alpha: { start: 0.5, end: 0 },
        tint: [0x38bdf8, 0xfde047],
        lifespan: 3400,
        frequency: 130,
        blendMode: Phaser.BlendModes.ADD
      })
      .setDepth(6);

    this.emberEmitter = this.add
      .particles(0, 0, 'particle-spark', {
        speedY: { min: -34, max: -12 },
        speedX: { min: -10, max: 10 },
        scale: { start: 0.44, end: 0 },
        alpha: { start: 0.9, end: 0 },
        tint: [0xfbbf24, 0xf97316],
        lifespan: 650,
        emitting: false,
        blendMode: Phaser.BlendModes.ADD
      })
      .setDepth(11);

    this.sparkEmitter = this.add
      .particles(0, 0, 'particle-spark', {
        speed: { min: 45, max: 160 },
        scale: { start: 0.68, end: 0 },
        alpha: { start: 0.95, end: 0 },
        lifespan: 340,
        emitting: false,
        blendMode: Phaser.BlendModes.ADD
      })
      .setDepth(24);

    this.playerSprite = this.add
      .image(0, 0, 'hero-x-art')
      .setScale(this.baseHeroScale)
      .setDepth(16);
    if (this.isWebGL) this.playerSprite.setLighting(true);

    this.fgPillars = [
      this.add.image(50, 170, 'fg-pillar').setScale(0.42, 0.7).setScrollFactor(1.22, 1).setAlpha(0.45).setDepth(35),
      this.add.image(620, 170, 'fg-pillar').setScale(0.46, 0.7).setScrollFactor(1.22, 1).setAlpha(0.42).setDepth(35)
    ];

    this.endingBanner = this.add
      .text(240, 118, '', {
        fontFamily: 'Georgia, serif',
        fontSize: '11px',
        color: '#f8fafc',
        align: 'center',
        stroke: '#040711',
        strokeThickness: 3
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
      this.endingBanner
    ]);

    // Ornate Minimalist HD HUD (hudCam, 960x540)
    this.hudGfx = this.add.graphics().setScrollFactor(0).setDepth(80);

    this.cornerNavHint = this.add
      .text(942, 16, '[M] Carte   [Tab] Carnet', {
        fontFamily: 'Georgia, serif',
        fontSize: '13px',
        color: '#cbd5e1',
        stroke: '#040711',
        strokeThickness: 3
      })
      .setOrigin(1, 0)
      .setScrollFactor(0)
      .setDepth(81);

    this.bossHudLabel = this.add
      .text(480, 488, '', {
        fontFamily: 'Georgia, serif',
        fontSize: '16px',
        color: '#f8fafc',
        stroke: '#040711',
        strokeThickness: 4
      })
      .setOrigin(0.5, 1)
      .setScrollFactor(0)
      .setDepth(82)
      .setVisible(false);

    // Calligraphic Awakening / Discovery Banner (replaces boxy yellow toast!)
    this.bannerText = this.add
      .text(480, 118, '', {
        fontFamily: 'Georgia, serif',
        fontSize: '20px',
        color: '#fef08a',
        stroke: '#040711',
        strokeThickness: 5,
        align: 'center'
      })
      .setOrigin(0.5)
      .setScrollFactor(0)
      .setDepth(86)
      .setAlpha(0);

    // Hollow-Knight-style Zone Title Card
    const zLineTop = this.add.rectangle(480, 172, 320, 1.5, 0xfbbf24, 0.8);
    const zLineBot = this.add.rectangle(480, 232, 220, 1.5, 0xfbbf24, 0.6);
    this.zoneCardTitle = this.add
      .text(480, 196, '', {
        fontFamily: 'Georgia, serif',
        fontSize: '28px',
        color: '#f8fafc',
        stroke: '#040711',
        strokeThickness: 5
      })
      .setOrigin(0.5);
    this.zoneCardSub = this.add
      .text(480, 220, '', {
        fontFamily: 'Georgia, serif',
        fontSize: '13px',
        color: '#bae6fd',
        stroke: '#040711',
        strokeThickness: 3
      })
      .setOrigin(0.5);
    this.zoneCardContainer = this.add
      .container(0, 0, [zLineTop, zLineBot, this.zoneCardTitle, this.zoneCardSub])
      .setScrollFactor(0)
      .setDepth(84)
      .setAlpha(0);

    this.debugLabel = this.add
      .text(18, 72, '', {
        fontFamily: 'monospace',
        fontSize: '12px',
        color: '#38bdf8',
        backgroundColor: '#050814cc',
        padding: { x: 6, y: 4 }
      })
      .setScrollFactor(0)
      .setDepth(88)
      .setVisible(false);

    this.createJournalOverlay();
    this.createMapOverlay();

    mainCam.ignore([
      this.hudGfx,
      this.cornerNavHint,
      this.bossHudLabel,
      this.bannerText,
      this.zoneCardContainer,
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
    const bg = this.add.rectangle(480, 270, 760, 410, 0x060b18, 0.96).setStrokeStyle(2, 0xfbbf24);
    this.journalText = this.add
      .text(132, 92, '', {
        fontFamily: 'Georgia, serif',
        fontSize: '14px',
        color: '#e2e8f0',
        lineSpacing: 4,
        wordWrap: { width: 696 }
      })
      .setOrigin(0, 0);

    this.journalPanel = this.add
      .container(0, 0, [bg, this.journalText])
      .setScrollFactor(0)
      .setDepth(90)
      .setVisible(false);
  }

  private createMapOverlay(): void {
    const bg = this.add.rectangle(480, 270, 660, 400, 0x060b18, 0.96).setStrokeStyle(2, 0xfbbf24);
    const title = this.add
      .text(480, 96, '✦  CARTE DU MONDE DE L’ORIGINE  ✦', {
        fontFamily: 'Georgia, serif',
        fontSize: '20px',
        color: '#fde047'
      })
      .setOrigin(0.5, 0);
    this.mapGfx = this.add.graphics();
    const legend = this.add
      .text(480, 434, 'Cyan : X   ·   Or : Sanctuaire   ·   Ardoise : Salles explorées   ·   [M] Fermer', {
        fontFamily: 'Georgia, serif',
        fontSize: '13px',
        color: '#cbd5e1'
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
    const cellW = 74;
    const cellH = 38;
    const baseX = 272;
    const baseY = 148;

    const zoneFill: Record<string, number> = {
      hub: 0x3b2f1e,
      geometry: 0x172554,
      sequences: 0x064e3b,
      probability: 0x3b0764,
      functions: 0x0c4a6e,
      ending: 0x422006
    };
    const zoneStroke: Record<string, number> = {
      hub: 0xfbbf24,
      geometry: 0x818cf8,
      sequences: 0x34d399,
      probability: 0xe879f9,
      functions: 0x38bdf8,
      ending: 0xfef08a
    };

    const roomCenter = (r: RoomDefinition): Vec2 => ({
      x: baseX + (r.mapPos?.gx ?? 0) * (cellW + 10) + cellW / 2,
      y: baseY + (r.mapPos?.gy ?? 0) * (cellH + 8) + cellH / 2
    });

    // 1. Draw Metroidvania corridor links between visited rooms
    g.lineStyle(2.5, 0x94a3b8, 0.55);
    for (const r of ROOMS) {
      if (!r.mapPos || !this.saveData.visitedRooms.includes(r.id)) continue;
      const c0 = roomCenter(r);
      for (const p of [r.exit, ...(r.extraPortals ?? [])]) {
        if (!this.saveData.visitedRooms.includes(p.targetRoomId)) continue;
        const target = ROOMS.find((tr) => tr.id === p.targetRoomId);
        if (!target?.mapPos) continue;
        const dist =
          Math.abs(r.mapPos.gx - target.mapPos.gx) + Math.abs(r.mapPos.gy - target.mapPos.gy);
        if (dist === 1) {
          const c1 = roomCenter(target);
          g.lineBetween(c0.x, c0.y, c1.x, c1.y);
        }
      }
    }

    // 2. Draw zone-colored room cells, boss markers & X's diamond marker
    for (const r of ROOMS) {
      if (!r.mapPos) continue;
      if (!this.saveData.visitedRooms.includes(r.id)) continue;
      const x = baseX + r.mapPos.gx * (cellW + 10);
      const y = baseY + r.mapPos.gy * (cellH + 8);
      const zk = r.zone ?? 'geometry';
      const isCurrent = r.id === this.room.id;

      g.fillStyle(zoneFill[zk] ?? 0x16223b, 0.95);
      g.fillRoundedRect(x, y, cellW, cellH, 4);
      g.lineStyle(isCurrent ? 2.6 : 1.8, isCurrent ? 0xfef08a : zoneStroke[zk] ?? 0x64748b, 1);
      g.strokeRoundedRect(x, y, cellW, cellH, 4);

      const hasBoss = (r.enemies ?? []).some((e) => isBossKind(e.kind));
      if (hasBoss) {
        g.fillStyle(0xfbbf24, 0.95);
        g.fillCircle(x + cellW - 10, y + 10, 3.2);
      }

      if (isCurrent) {
        const cx = x + cellW / 2;
        const cy = y + cellH / 2;
        g.fillStyle(0x38bdf8, 1);
        g.beginPath();
        g.moveTo(cx, cy - 7);
        g.lineTo(cx + 7, cy);
        g.lineTo(cx, cy + 7);
        g.lineTo(cx - 7, cy);
        g.closePath();
        g.fillPath();
        g.lineStyle(1.4, 0xffffff, 1);
        g.strokePath();
      }
    }
  }

  private unlockJournal(id: JournalEntryId): void {
    if (this.saveData.discoveredJournal.includes(id)) return;
    this.saveData.discoveredJournal.push(id);
    this.saveStore.save(this.saveData);
    this.showBanner(`✦  Carnet enrichi : ${JOURNAL_CATALOG[id].title}  ✦`);
  }

  private showBanner(msg: string, duration = 2.6): void {
    this.bannerText.setText(msg);
    this.bannerTimer = duration;
  }

  private triggerZoneCard(zoneKey: string, roomSubtitle: string): void {
    const pal = ZONE_PALETTES[zoneKey] ?? ZONE_PALETTES.geometry;
    this.zoneCardTitle.setText(pal.title);
    this.zoneCardSub.setText(roomSubtitle);
    this.zoneCardTimer = 2.5;
  }

  private refreshJournalText(): void {
    if (this.saveData.discoveredJournal.length === 0) {
      this.journalText.setText(
        '✦  CARNET DE X  ✦   (Tab / C pour fermer)\n\nExplorez les ruines pour observer vos premières lois.'
      );
      return;
    }
    const lines = [
      `✦  CARNET DE X (${this.saveData.discoveredJournal.length}/11)  ·  Gardiens : ${this.saveData.defeatedBosses.length}/4  ✦`,
      ''
    ];
    for (const id of this.saveData.discoveredJournal) {
      const e = JOURNAL_CATALOG[id];
      lines.push(`◆ ${e.title} — ${e.intuitiveRule}   [${e.mathNote}]`);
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
    this.afterimages.push({ alpha: 0.55, sprite: s });
  }

  private clearRoomLights(): void {
    if (!this.isWebGL) return;
    for (const l of this.roomLights) this.lights.removeLight(l);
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
      const light = this.lights.addLight(t.x, t.y, 180, 0xfbbf24, 1.5);
      this.roomLights.push(light);
      this.torchLights.push({ light, base: 1.5, phase: i * 1.9 });
    }
    for (const s of this.room.steles ?? []) {
      this.roomLights.push(this.lights.addLight(s.x, s.y, 150, 0x22d3ee, 1.6));
    }
    for (const a of this.room.altars ?? []) {
      this.roomLights.push(this.lights.addLight(a.x, a.y, 175, 0xfde047, 1.7));
    }
    const boss = this.enemies.find((e) => isBossKind(e.kind) && e.alive);
    if (boss) {
      this.bossLight = this.lights.addLight(boss.x, boss.y, 220, 0xa855f7, 1.9);
    }
  }

  private loadRoom(
    roomId: string,
    spawnOverride?: Vec2,
    preserveHp?: number,
    preserveAxiom?: number
  ): void {
    this.room = getRoomById(roomId);
    this.saveData.currentRoomId = this.room.id;
    if (!this.saveData.visitedRooms.includes(this.room.id)) {
      this.saveData.visitedRooms.push(this.room.id);
    }
    this.saveStore.save(this.saveData);

    for (const g of this.afterimages) g.sprite.destroy();
    this.afterimages = [];
    for (const ts of this.dynBlockSprites.values()) ts.destroy();
    this.dynBlockSprites.clear();
    this.projectiles = [];

    // Apply zone atmospheric color palette
    const zoneKey = this.room.zone ?? 'geometry';
    const pal = ZONE_PALETTES[zoneKey] ?? ZONE_PALETTES.geometry;
    this.bgCathedral.setTint(pal.bgTint);
    for (const ray of this.godRays) ray.setTint(pal.rayTint);
    if (zoneKey !== this.lastZone) {
      this.lastZone = zoneKey;
      this.triggerZoneCard(zoneKey, this.room.name);
    }

    this.rotBlocks = (this.room.rotatableBlocks ?? []).map((b) => ({ ...b }));
    this.transBlocks = (this.room.translatableBlocks ?? []).map((b) => ({ ...b }));
    this.scaleBlocks = (this.room.scalableBlocks ?? []).map((b) => ({ ...b }));
    this.fields = roomToSymmetryFields(this.room);
    this.enemies = (this.room.enemies ?? []).map((spec) => {
      const st = createEnemyState(spec);
      if (isBossKind(st.kind) && this.saveData.defeatedBosses.includes(st.kind)) {
        return { ...st, hp: 0, alive: false };
      }
      return st;
    });

    const sx = spawnOverride?.x ?? this.room.spawn.x;
    const sy = spawnOverride?.y ?? this.room.spawn.y;
    const freshPlayer = createPlayerState(sx, sy);
    this.player = {
      ...freshPlayer,
      hp: preserveHp ?? freshPlayer.hp,
      axiom: preserveAxiom ?? 0
    };

    this.resetScarf(this.player.x, this.player.y);
    this.rebuildWorld();
    this.syncDynamicBlockSprites();
    this.syncEnemySprites();
    this.setupRoomLights();

    this.lastTeleportFrom = null;
    this.flashTimer = 0;
    this.slashTimer = 0;
    this.hitstopTimer = 0;

    if ((this.room.curves?.length ?? 0) > 0) this.unlockJournal('curves');
    if ((this.room.probabilisticTiles?.length ?? 0) > 0) this.unlockJournal('probability');
    if (this.enemies.some((e) => e.kind === 'mirror')) this.unlockJournal('mirror_enemy');
    if (this.enemies.some((e) => e.kind === 'mirror-boss')) this.unlockJournal('mirror_boss');
    if (this.enemies.some((e) => e.kind === 'boss-sequence')) this.unlockJournal('boss_sequence');
    if (this.enemies.some((e) => e.kind === 'boss-croupier')) this.unlockJournal('boss_croupier');
    if (this.enemies.some((e) => e.kind === 'boss-graph')) this.unlockJournal('boss_graph');

    if (this.room.zone === 'ending') {
      const count = this.saveData.discoveredJournal.length;
      this.endingBanner
        .setText(
          `✦  X  =  LA SOLUTION DE L’ORIGINE  ✦\n\n` +
            `Les quatre Gardiens se sont inclinés.\n` +
            `Lois comprises dans le Carnet : ${count} / 11\n` +
            `Franchissez l’arche dorée pour poursuivre l’exploration.`
        )
        .setVisible(true);
    } else {
      this.endingBanner.setVisible(false);
    }

    for (const l of this.probLabels) l.destroy();
    this.probLabels = (this.room.probabilisticTiles ?? []).map((t) => {
      const lbl = this.add
        .text(t.x + t.width / 2, t.y - 8, `${Math.round(t.safeChance * 100)}%`, {
          fontFamily: 'Georgia, serif',
          fontSize: '9px',
          color: '#e0f2fe',
          stroke: '#040711',
          strokeThickness: 2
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

  private syncDynamicBlockSprites(): void {
    const ensureTile = (id: string, x: number, y: number, w: number, h: number, tint: number): void => {
      let ts = this.dynBlockSprites.get(id);
      if (!ts) {
        ts = this.add
          .tileSprite(x + w / 2, y + h / 2, w, h, 'tile-stone')
          .setTileScale(0.32, 0.32)
          .setTint(tint)
          .setDepth(8);
        if (this.isWebGL) ts.setLighting(true);
        this.hudCam.ignore(ts);
        this.dynBlockSprites.set(id, ts);
      } else {
        ts.setPosition(x + w / 2, y + h / 2).setSize(w, h);
      }
    };

    for (const b of this.rotBlocks) {
      const r = rotatableToRect(b);
      ensureTile(b.id, r.x, r.y, r.width, r.height, 0xfde68a);
    }
    for (const b of this.transBlocks) {
      const r = translatableToRect(b);
      ensureTile(b.id, r.x, r.y, r.width, r.height, 0x99f6e4);
    }
    for (const b of this.scaleBlocks) {
      const r = scalableToRect(b);
      ensureTile(b.id, r.x, r.y, r.width, r.height, 0xbae6fd);
    }
  }

  private syncEnemySprites(): void {
    for (const sprite of this.enemySprites.values()) sprite.destroy();
    this.enemySprites.clear();

    for (const e of this.enemies) {
      let tex = 'enemy-sentinel-art';
      let scale = 0.25;
      if (e.kind === 'mirror' || e.kind === 'dice') {
        tex = 'enemy-mirror-art';
        scale = 0.25;
      } else if (e.kind === 'mirror-boss') {
        tex = 'boss-mirror-art';
        scale = 0.35;
      } else if (e.kind === 'boss-sequence') {
        tex = 'boss-sequence-art';
        scale = 0.35;
      } else if (e.kind === 'boss-croupier') {
        tex = 'boss-croupier-art';
        scale = 0.36;
      } else if (e.kind === 'boss-graph') {
        tex = 'boss-graph-art';
        scale = 0.36;
      }
      const s = this.add.image(e.x, e.y, tex).setScale(scale).setDepth(15);
      if (this.isWebGL) s.setLighting(true);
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

    // Dynamic arena floor for Le Grand Graphe!
    const graphBoss = this.enemies.find((e) => e.kind === 'boss-graph' && e.alive);
    if (graphBoss) {
      this.world.curveSegments = buildBossGraphArenaCurves(graphBoss.phase, this.elapsedSeconds);
    }
  }

  private drawStaticWorld(): void {
    for (const obj of this.staticSprites) obj.destroy();
    this.staticSprites = [];

    const g = this.worldGfx;
    g.clear();

    // Cathedral stone ceiling
    if (this.room.hasCeiling) {
      const ceil = this.add
        .tileSprite(this.room.width / 2, 7, this.room.width, 14, 'tile-stone')
        .setTileScale(0.32, 0.32)
        .setDepth(2);
      if (this.isWebGL) ceil.setLighting(true);
      this.hudCam.ignore(ceil);
      this.staticSprites.push(ceil);
      g.lineStyle(1.4, 0xfbbf24, 0.3);
      g.lineBetween(0, 14, this.room.width, 14);
    }

    // Painted Gothic Portals, Steles & Sanctuary Shrines
    for (const p of [this.room.exit, ...(this.room.extraPortals ?? [])]) {
      const locked = this.isPortalLocked(p);
      const arch = this.add
        .image(p.x + p.width / 2, p.y + p.height - 22, 'portal-arch')
        .setScale(0.34)
        .setTint(locked ? 0x475569 : 0xffffff)
        .setAlpha(locked ? 0.55 : 0.98)
        .setDepth(4);
      if (this.isWebGL) arch.setLighting(true);
      this.hudCam.ignore(arch);
      this.staticSprites.push(arch);
    }

    for (const s of this.room.steles ?? []) {
      const obelisk = this.add
        .image(s.x, s.y - 4, 'stele-obelisk')
        .setScale(0.34)
        .setDepth(7);
      if (this.isWebGL) obelisk.setLighting(true);
      this.hudCam.ignore(obelisk);
      this.staticSprites.push(obelisk);
    }

    for (const a of this.room.altars ?? []) {
      const shrine = this.add
        .image(a.x, a.y - 6, 'altar-shrine')
        .setScale(0.36)
        .setDepth(7);
      if (this.isWebGL) shrine.setLighting(true);
      this.hudCam.ignore(shrine);
      this.staticSprites.push(shrine);
    }

    // Solid carved masonry & crystal spikes
    for (const r of this.room.platforms) {
      if (r.kind === 'hazard') {
        const ts = this.add
          .tileSprite(r.x + r.width / 2, r.y + r.height / 2, r.width, r.height, 'tile-hazard')
          .setDepth(4);
        this.hudCam.ignore(ts);
        this.staticSprites.push(ts);
      } else {
        const ts = this.add
          .tileSprite(r.x + r.width / 2, r.y + r.height / 2, r.width, r.height, 'tile-stone')
          .setTileScale(0.32, 0.32)
          .setDepth(1);
        if (this.isWebGL) {
          ts.setLighting(true);
          ts.setSelfShadow(true, 0.4, 0.35);
        }
        this.hudCam.ignore(ts);
        this.staticSprites.push(ts);

        g.lineStyle(1.5, 0x050814, 0.85);
        g.strokeRect(r.x, r.y, r.width, r.height);
        g.lineStyle(1.6, 0xbae6fd, 0.45);
        g.lineBetween(r.x + 1, r.y + 0.5, r.x + r.width - 1, r.y + 0.5);
        g.lineStyle(1, 0xfbbf24, 0.28);
        g.lineBetween(r.x + 2, r.y + 2.5, r.x + r.width - 2, r.y + 2.5);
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

    this.bgCathedral.setPosition(
      480 - this.cameras.main.scrollX * 0.06,
      270 - this.cameras.main.scrollY * 0.04
    );
    this.fogBand.tilePositionX += delta * 0.018;

    for (const t of this.torchLights) {
      t.light.intensity = t.base + Math.sin(this.elapsedSeconds * 9 + t.phase) * 0.22;
      if (Math.random() < dt * 4.5) {
        this.emberEmitter.explode(1, t.light.x, t.light.y - 4);
      }
    }

    // Smooth fade for Zone Card & Awakening Banner
    if (this.zoneCardTimer > 0) {
      this.zoneCardTimer = Math.max(0, this.zoneCardTimer - dt);
      const a =
        this.zoneCardTimer > 2.0
          ? (2.5 - this.zoneCardTimer) / 0.5
          : Math.min(1, this.zoneCardTimer / 0.6);
      this.zoneCardContainer.setAlpha(Phaser.Math.Clamp(a, 0, 1));
    }
    if (this.bannerTimer > 0) {
      this.bannerTimer = Math.max(0, this.bannerTimer - dt);
      this.bannerText.setAlpha(Math.min(1, this.bannerTimer / 0.4));
    }

    if (input.menuJustPressed) {
      this.saveStore.save(this.saveData);
      this.scene.start('TitleScene');
      return;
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

    if (
      (this.room.probabilisticTiles?.length ?? 0) > 0 ||
      this.enemies.some((e) => e.kind === 'boss-graph' && e.alive)
    ) {
      this.rebuildWorld();
    }

    const wasGrounded = this.player.grounded;
    const wasDash = this.player.dashTimer;
    this.player = stepPlayer(this.player, input, this.world, dt);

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

    if (this.player.dashTimer > 0) {
      this.ghostSpawnTimer -= dt;
      if (this.ghostSpawnTimer <= 0) {
        this.spawnAfterimage(this.player.x, this.player.y - 3, this.player.facing === -1, 0x38bdf8);
        this.ghostSpawnTimer = 0.032;
      }
    }

    // Steles (Cinematic Awakening Moment!)
    for (const stele of this.room.steles ?? []) {
      if (
        rectsOverlap(
          this.player.x - this.player.width / 2,
          this.player.y - this.player.height / 2,
          this.player.width,
          this.player.height,
          stele.x - 12,
          stele.y - 18,
          24,
          32
        )
      ) {
        if (!this.saveData.unlockedAbilities.includes(stele.ability)) {
          this.saveData.unlockedAbilities.push(stele.ability);
          this.saveStore.save(this.saveData);
          this.sfx.stele();
          this.lightFlareTimer = 0.6;
          this.hitstopTimer = 0.08;
          this.cameras.main.shake(120, 0.005);
          this.emitBurst(stele.x, stele.y, 0x22d3ee, 30);
          this.emitBurst(stele.x, stele.y, 0xfde047, 18);
          this.unlockJournal(stele.ability);
          this.showBanner(`✦  LOI ÉVEILLÉE : ${ABILITY_LABELS[stele.ability].toUpperCase()}  ✦`, 3.4);
        }
      }
    }

    // Sanctuary Shrines (Altars)
    for (const altar of this.room.altars ?? []) {
      if (
        this.altarCooldown <= 0 &&
        rectsOverlap(
          this.player.x - this.player.width / 2,
          this.player.y - this.player.height / 2,
          this.player.width,
          this.player.height,
          altar.x - 14,
          altar.y - 16,
          28,
          30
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
          this.emitBurst(altar.x, altar.y - 8, 0xfde047, 22);
          this.showBanner('✦  Sanctuaire lié · Essence restaurée  ✦', 2.2);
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
        this.showBanner(`Scellé — Éveillez d’abord la loi : ${ABILITY_LABELS[powerTarget.required]}`, 2.2);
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
        this.syncDynamicBlockSprites();
        if (executed.executedKind) {
          this.unlockJournal(executed.executedKind);
        }
      }
    }

    // 4-Directional Calligraphic Slash (with crisp attack cadence + Axiom healing!)
    if (input.attackJustPressed && this.player.attackCooldown <= 0) {
      const aim: SlashAimDir = input.up
        ? 'up'
        : input.down && !this.player.grounded
          ? 'down'
          : this.player.facing === 1
            ? 'right'
            : 'left';
      this.player = { ...this.player, attackCooldown: PLAYER_CONSTANTS.attackCooldownTime };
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

        const axiomRes = gainAxiomOnHit(this.player, slashRes.hitCount);
        this.player = axiomRes.state;
        if (axiomRes.healed) {
          this.emitBurst(this.player.x, this.player.y, 0x38bdf8, 18);
          this.sfx.stele();
        }
        if (slashRes.pogoBounce) {
          this.player = { ...this.player, vy: -265, grounded: false };
        }
        for (const e of this.enemies) {
          if (isBossKind(e.kind) && !e.alive && !this.saveData.defeatedBosses.includes(e.kind)) {
            this.saveData.defeatedBosses.push(e.kind);
            this.saveStore.save(this.saveData);
            this.emitBurst(e.x, e.y, 0xc084fc, 34);
            this.emitBurst(e.x, e.y, 0xfde047, 24);
            this.drawStaticWorld(); // Refresh unlocked portal visuals!
            this.showBanner(`✦  GARDIEN VAINCU : ${BOSS_NAMES[e.kind] ?? e.kind}  ✦`, 3.4);
          }
        }
      }
    }

    // Step enemies & boss shockwave projectiles
    this.enemies = this.enemies.map((e) => {
      const stepped = stepEnemy(e, this.player, dt);
      if (stepped.justTriggeredWave) {
        this.projectiles.push(...spawnBossWaveProjectiles(stepped));
      }
      return stepped;
    });
    this.projectiles = stepProjectiles(this.projectiles, dt, this.room.width);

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
    for (const proj of this.projectiles) {
      if (playerTouchesProjectile(this.player, proj)) {
        const beforeHp = this.player.hp;
        this.player = damagePlayer(this.player, 1, proj.x);
        if (this.player.hp < beforeHp || !this.player.alive) {
          this.sfx.hit();
          this.emitBurst(this.player.x, this.player.y, 0xf43f5e, 14);
          this.cameras.main.shake(95, 0.007);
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

    // Portals (with directional look-ahead & smooth room transition)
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
        this.loadRoom(p.targetRoomId, p.targetSpawn, this.player.hp, this.player.axiom);
        return;
      }
    }

    // Subtle directional camera look-ahead
    this.cameraTarget.x = this.player.x + this.player.facing * 24;
    this.cameraTarget.y = this.player.y - 8;
    this.flashTimer = Math.max(0, this.flashTimer - dt);
    this.slashTimer = Math.max(0, this.slashTimer - dt);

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
      .setRotation(Phaser.Math.Clamp(this.player.vx / 160, -1, 1) * 0.14);

    const blinkHide = this.player.invulnTimer > 0 && Math.floor(this.elapsedSeconds * 18) % 2 === 0;
    this.playerSprite.setVisible(!blinkHide);

    if (this.playerLight) {
      this.playerLight.setPosition(this.player.x, this.player.y - 4);
      const flare = this.lightFlareTimer > 0 ? 1 : 0;
      this.playerLight.radius = flare ? 280 : 240;
      this.playerLight.intensity = flare ? 2.2 : 1.45 + Math.sin(this.elapsedSeconds * 4) * 0.1;
    }

    for (const e of this.enemies) {
      const sprite = this.enemySprites.get(e.id);
      if (!sprite) continue;
      if (!e.alive) {
        sprite.setVisible(false);
        if (isBossKind(e.kind) && this.bossLight) this.bossLight.intensity = 0;
        continue;
      }
      const bob = Math.sin(this.elapsedSeconds * 4.5 + e.x * 0.02) * 2.4;
      sprite.setVisible(true).setPosition(e.x, e.y - 5 + bob);

      if (isBossKind(e.kind)) {
        const sc = e.stunTimer > 0 ? 0.38 : e.telegraphTimer > 0 ? 0.33 : 0.35;
        sprite.setScale(sc);
        sprite.setRotation(Math.abs(e.vx) > 90 && e.stunTimer <= 0 ? (e.vx >= 0 ? 0.18 : -0.18) : 0);
        if (this.bossLight) {
          this.bossLight.setPosition(e.x, e.y);
          if (e.stunTimer > 0) {
            this.bossLight.setColor(0x22d3ee).setIntensity(2.4);
          } else if (e.telegraphTimer > 0) {
            this.bossLight.setColor(0xf43f5e).setIntensity(2.6);
          } else {
            this.bossLight.setColor(0xa855f7).setIntensity(1.8);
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

  private drawDieFace(g: Phaser.GameObjects.Graphics, cx: number, cy: number, val: number): void {
    const even = val % 2 === 0;
    g.fillStyle(0x091022, 0.9);
    g.fillRoundedRect(cx - 8, cy - 8, 16, 16, 3);
    g.lineStyle(1.4, even ? 0x22d3ee : 0xf43f5e, 0.95);
    g.strokeRoundedRect(cx - 8, cy - 8, 16, 16, 3);

    g.fillStyle(even ? 0x67e8f9 : 0xfda4af, 1);
    const pip = (dx: number, dy: number): void => {
      g.fillCircle(cx + dx, cy + dy, 1.4);
    };
    if (val % 2 === 1) pip(0, 0);
    if (val >= 2) {
      pip(-4, -4);
      pip(4, 4);
    }
    if (val >= 4) {
      pip(4, -4);
      pip(-4, 4);
    }
    if (val === 6) {
      pip(-4, 0);
      pip(4, 0);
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

    const rOuter = 28;
    const rInner = 15;
    const span = 1.28;
    const steps = 10;

    g.fillStyle(0x38bdf8, t * 0.82);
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

    // Living mathematical curves (drawn dynamically so Le Grand Graphe's floor morphs smoothly!)
    if (this.world.curveSegments.length > 0) {
      g.lineStyle(6, 0x10b981, 0.22);
      for (const seg of this.world.curveSegments) g.lineBetween(seg.p0.x, seg.p0.y, seg.p1.x, seg.p1.y);
      g.lineStyle(2.4, 0x34d399, 0.95);
      for (const seg of this.world.curveSegments) g.lineBetween(seg.p0.x, seg.p0.y, seg.p1.x, seg.p1.y);
      g.lineStyle(1, 0xecfdf5, 0.9);
      for (const seg of this.world.curveSegments) g.lineBetween(seg.p0.x, seg.p0.y, seg.p1.x, seg.p1.y);
    }

    // Wall braziers
    for (const t of this.room.torches ?? []) {
      const flick = Math.sin(this.elapsedSeconds * 11 + t.x) * 1.4;
      g.fillStyle(0x1e293b, 0.95);
      g.fillRect(t.x - 3, t.y + 2, 6, 8);
      g.lineStyle(1, 0xfbbf24, 0.65);
      g.strokeRect(t.x - 4, t.y + 1, 8, 3);
      g.fillStyle(0xf97316, 0.72);
      g.fillCircle(t.x, t.y - 2, 4.2 + flick * 0.35);
      g.fillStyle(0xfef08a, 0.95);
      g.fillCircle(t.x, t.y - 3, 2.1);
    }

    // 4 Dreamer-style Guardian Seals above the Zenith Gate in hub-origin!
    if (this.room.zone === 'hub') {
      const sealBosses: Array<{ id: string; color: number; dx: number }> = [
        { id: 'mirror-boss', color: 0xc084fc, dx: -30 },
        { id: 'boss-sequence', color: 0x2dd4bf, dx: -10 },
        { id: 'boss-croupier', color: 0xf43f5e, dx: 10 },
        { id: 'boss-graph', color: 0x38bdf8, dx: 30 }
      ];
      for (const seal of sealBosses) {
        const sx = 440 + seal.dx;
        const sy = 44;
        const lit = this.saveData.defeatedBosses.includes(seal.id);
        g.beginPath();
        g.moveTo(sx, sy - 6);
        g.lineTo(sx + 5, sy);
        g.lineTo(sx, sy + 6);
        g.lineTo(sx - 5, sy);
        g.closePath();
        if (lit) {
          g.fillStyle(seal.color, 0.95);
          g.fillPath();
          g.lineStyle(1, 0xffffff, 0.9);
          g.strokePath();
        } else {
          g.lineStyle(1.2, 0x64748b, 0.65);
          g.strokePath();
        }
      }
    }

    // Verlet scarf behind X
    for (let i = 0; i < this.scarfNodes.length - 1; i++) {
      const a = this.scarfNodes[i];
      const b = this.scarfNodes[i + 1];
      const ratio = 1 - i / this.scarfNodes.length;
      g.lineStyle(1 + ratio * 3.2, 0x0ea5e9, ratio * 0.55);
      g.lineBetween(a.x, a.y, b.x, b.y);
      g.lineStyle(0.8 + ratio * 1.4, 0xe0f2fe, ratio * 0.65);
      g.lineBetween(a.x, a.y, b.x, b.y);
    }

    // Visual evolution on X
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

    // Runic borders on dynamic stone monoliths
    for (const b of this.rotBlocks) {
      const r = rotatableToRect(b);
      const targeted = powerTarget?.id === b.id;
      g.lineStyle(targeted ? 2.2 : 1.4, 0xfbbf24, targeted ? 1 : 0.7);
      g.strokeRect(r.x, r.y, r.width, r.height);
      g.fillStyle(0xfef08a, 1);
      g.fillCircle(b.cx, b.cy, 3);
    }
    for (const b of this.transBlocks) {
      const r = translatableToRect(b);
      const targeted = powerTarget?.id === b.id;
      g.lineStyle(targeted ? 2.2 : 1.4, 0x2dd4bf, targeted ? 1 : 0.75);
      g.strokeRect(r.x, r.y, r.width, r.height);
    }
    for (const b of this.scaleBlocks) {
      const r = scalableToRect(b);
      const targeted = powerTarget?.id === b.id;
      g.lineStyle(targeted ? 2.2 : 1.4, 0x38bdf8, targeted ? 1 : 0.75);
      g.strokeRect(r.x, r.y, r.width, r.height);
    }
    for (const t of this.room.probabilisticTiles ?? []) {
      const safe = isProbTileSafe(t, this.elapsedSeconds);
      g.fillStyle(safe ? 0x0ea5e9 : 0xe11d48, safe ? 0.42 : 0.35);
      g.fillRect(t.x, t.y, t.width, t.height);
      g.lineStyle(1.6, safe ? 0x7dd3fc : 0xfda4af, 0.95);
      g.strokeRect(t.x, t.y, t.width, t.height);
    }

    // Living Symmetry axes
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

    // Boss construction lines, telegraph halos, die faces & projectiles
    for (const e of this.enemies) {
      if (!e.alive) continue;
      if (e.kind === 'mirror-boss') {
        g.lineStyle(1.2, e.telegraphTimer > 0 ? 0xf43f5e : 0xc084fc, 0.38);
        g.lineBetween(this.player.x, this.player.y, e.mirrorAxisX, this.player.y);
        g.lineBetween(e.mirrorAxisX, this.player.y, e.x, e.y);
      }
      if (e.telegraphTimer > 0) {
        g.lineStyle(2, 0xf43f5e, 0.9);
        g.strokeCircle(e.x, e.y - 4, 28);
      }
      if (e.kind === 'dice' || e.kind === 'boss-croupier') {
        this.drawDieFace(g, e.x, e.y - (isBossKind(e.kind) ? 32 : 20), e.dieValue);
      }
    }

    for (const proj of this.projectiles) {
      g.fillStyle(proj.color, 0.9);
      g.fillCircle(proj.x, proj.y, proj.radius);
      g.lineStyle(1.4, 0xffffff, 0.95);
      g.strokeCircle(proj.x, proj.y, proj.radius * 0.65);
    }

    // Pure Diegetic Floating Diamond Glyph (NO cheap text background box!)
    if (powerTarget) {
      const locked = powerTarget.kind === 'locked';
      const bob = Math.sin(this.elapsedSeconds * 6) * 2.5;
      const gx = powerTarget.x;
      const gy = powerTarget.y - 22 + bob;
      const col = locked ? 0x94a3b8 : 0xfef08a;

      g.fillStyle(0x060b18, 0.8);
      g.beginPath();
      g.moveTo(gx, gy - 8);
      g.lineTo(gx + 8, gy);
      g.lineTo(gx, gy + 8);
      g.lineTo(gx - 8, gy);
      g.closePath();
      g.fillPath();
      g.lineStyle(1.6, col, 0.95);
      g.strokePath();

      if (locked) {
        g.strokeCircle(gx, gy - 2, 2.2);
        g.fillStyle(col, 0.9);
        g.fillRect(gx - 2.5, gy - 0.5, 5, 4);
      } else {
        g.fillStyle(0x38bdf8, 1);
        g.fillCircle(gx, gy, 2.6);
      }
    }

    if (powerTarget?.kind === 'symmetry') {
      g.lineStyle(1.5, 0x22d3ee, 0.6);
      g.strokeCircle(powerTarget.target.x, powerTarget.target.y, 10);
    }
    if (this.flashTimer > 0 && this.lastTeleportFrom) {
      g.lineStyle(3, 0x22d3ee, (this.flashTimer / 0.26) * 0.9);
      g.lineBetween(this.lastTeleportFrom.x, this.lastTeleportFrom.y, this.player.x, this.player.y);
      g.lineStyle(1.2, 0xffffff, (this.flashTimer / 0.26) * 0.95);
      g.lineBetween(this.lastTeleportFrom.x, this.lastTeleportFrom.y, this.player.x, this.player.y);
    }
  }

  private drawHudLayer(_powerTarget: PowerTarget | null): void {
    const g = this.hudGfx;
    g.clear();

    // 1. Ornate Hollow-Knight-style Axiom Vessel Medallion (top-left)
    const vx = 36;
    const vy = 32;
    const vRad = 18;
    g.fillStyle(0x060b18, 0.88);
    g.fillCircle(vx, vy, vRad);
    const fillRatio = this.player.axiom / this.player.maxAxiom;
    if (fillRatio > 0) {
      g.fillStyle(0x38bdf8, 0.85);
      g.fillCircle(vx, vy, (vRad - 3) * Math.sqrt(fillRatio));
    }
    g.lineStyle(2, 0xfbbf24, 0.9);
    g.strokeCircle(vx, vy, vRad);
    g.lineStyle(1, 0x7dd3fc, 0.5);
    g.strokeCircle(vx, vy, vRad - 4);

    // Ornamental connecting bar under shards
    g.lineStyle(1.5, 0xfbbf24, 0.55);
    g.lineBetween(vx + vRad, vy + 6, 72 + this.player.maxHp * 26, vy + 6);

    // 2. 5 Sculpted Crystal Health Shards
    for (let i = 0; i < this.player.maxHp; i++) {
      const hx = 74 + i * 26;
      const hy = 26;
      g.beginPath();
      g.moveTo(hx, hy - 10);
      g.lineTo(hx + 8, hy - 1);
      g.lineTo(hx, hy + 9);
      g.lineTo(hx - 8, hy - 1);
      g.closePath();
      if (i < this.player.hp) {
        g.fillStyle(0x38bdf8, 0.95);
        g.fillPath();
        g.lineStyle(1.4, 0xe0f2fe, 1);
        g.strokePath();
      } else {
        g.fillStyle(0x091020, 0.75);
        g.fillPath();
        g.lineStyle(1.4, 0x475569, 0.8);
        g.strokePath();
      }
    }

    // 3. 5 Unlocked Ability Rune Gems below the bar (zero debug text!)
    const allAbilities: Array<{ id: AbilityId; color: number }> = [
      { id: 'symmetry', color: 0x22d3ee },
      { id: 'rotation', color: 0xfbbf24 },
      { id: 'translation', color: 0x2dd4bf },
      { id: 'probability', color: 0xc084fc },
      { id: 'scale', color: 0x38bdf8 }
    ];
    allAbilities.forEach((ab, idx) => {
      const rx = 74 + idx * 18;
      const ry = 48;
      const has = this.saveData.unlockedAbilities.includes(ab.id);
      if (has) {
        g.fillStyle(ab.color, 1);
        g.fillCircle(rx, ry, 4);
        g.lineStyle(1, 0xffffff, 0.85);
        g.strokeCircle(rx, ry, 4);
      } else {
        g.lineStyle(1, 0x334155, 0.7);
        g.strokeCircle(rx, ry, 3.5);
      }
    });

    // 4. Ornate Fixed Bottom-Center Boss HP Bar
    const boss = this.enemies.find((e) => isBossKind(e.kind) && e.alive);
    if (boss) {
      const barW = 440;
      const barX = 480 - barW / 2;
      const barY = 498;
      const vulnerable = boss.phase === 1 || boss.stunTimer > 0;
      g.fillStyle(0x040711, 0.92);
      g.fillRoundedRect(barX - 4, barY - 4, barW + 8, 18, 4);
      g.lineStyle(1.6, 0xfbbf24, 0.85);
      g.strokeRoundedRect(barX - 4, barY - 4, barW + 8, 18, 4);
      g.fillStyle(vulnerable ? 0x22d3ee : 0xc084fc, 1);
      g.fillRoundedRect(barX, barY, Math.max(4, (barW * boss.hp) / boss.maxHp), 10, 2);

      this.bossHudLabel.setText(BOSS_NAMES[boss.kind] ?? 'GARDIEN').setVisible(true);
    } else {
      this.bossHudLabel.setVisible(false);
    }
  }

  private drawDebugLayer(powerTarget: PowerTarget | null): void {
    this.debugGfx.clear();
    if (!this.showDebug) return;

    const fps = Math.round(this.game.loop.actualFps);
    this.debugLabel.setText(
      `FPS:${fps} HP:${this.player.hp}/${this.player.maxHp} Ax:${this.player.axiom}/4 pos:(${this.player.x.toFixed(0)},${this.player.y.toFixed(0)}) ` +
        `g:${this.player.grounded} wall:${this.player.wallDir} tgt:${powerTarget ? powerTarget.kind : 'none'}`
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
