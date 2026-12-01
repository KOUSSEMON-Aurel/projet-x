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

  private worldGfx!: Phaser.GameObjects.Graphics;
  private dynamicGfx!: Phaser.GameObjects.Graphics;
  private hudGfx!: Phaser.GameObjects.Graphics;
  private debugGfx!: Phaser.GameObjects.Graphics;
  private mapGfx!: Phaser.GameObjects.Graphics;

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

  create(): void {
    this.inputCtrl = new InputController(this);
    this.saveData = this.saveStore.load(ROOMS[0].id);

    this.input.keyboard?.on('keydown', () => this.sfx.unlock());
    this.input.on('pointerdown', () => this.sfx.unlock());

    this.worldGfx = this.add.graphics();
    this.dynamicGfx = this.add.graphics().setDepth(10);
    this.debugGfx = this.add.graphics().setDepth(20);
    this.hudGfx = this.add.graphics().setScrollFactor(0).setDepth(80);

    this.roomLabel = this.add
      .text(392, 6, '', { fontFamily: 'monospace', fontSize: '9px', color: '#cbd5e1' })
      .setOrigin(1, 0)
      .setScrollFactor(0)
      .setDepth(81);

    this.powerHudLabel = this.add
      .text(8, 22, '', { fontFamily: 'monospace', fontSize: '8.5px', color: '#38bdf8' })
      .setScrollFactor(0)
      .setDepth(81);

    this.bossHudLabel = this.add
      .text(240, 240, '', { fontFamily: 'monospace', fontSize: '8.5px', color: '#e2e8f0' })
      .setOrigin(0.5, 1)
      .setScrollFactor(0)
      .setDepth(82)
      .setVisible(false);

    this.powerCueText = this.add
      .text(0, 0, '', {
        fontFamily: 'monospace',
        fontSize: '8.5px',
        color: '#fef08a',
        backgroundColor: '#0f172acc',
        padding: { x: 3, y: 2 }
      })
      .setOrigin(0.5, 1)
      .setDepth(40)
      .setVisible(false);

    this.toastLabel = this.add
      .text(240, 40, '', {
        fontFamily: 'monospace',
        fontSize: '9px',
        color: '#fde047',
        backgroundColor: '#0f172add',
        padding: { x: 6, y: 3 }
      })
      .setOrigin(0.5)
      .setScrollFactor(0)
      .setDepth(85)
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

    this.debugLabel = this.add
      .text(8, 36, '', {
        fontFamily: 'monospace',
        fontSize: '8px',
        color: '#38bdf8',
        backgroundColor: '#0f172acc',
        padding: { x: 4, y: 3 }
      })
      .setScrollFactor(0)
      .setDepth(85)
      .setVisible(false);

    this.createJournalOverlay();
    this.createMapOverlay();

    const startId = ROOMS.some((r) => r.id === this.saveData.currentRoomId)
      ? this.saveData.currentRoomId
      : ROOMS[0].id;
    this.loadRoom(startId);
  }

  private createJournalOverlay(): void {
    const bg = this.add.rectangle(240, 135, 430, 220, 0x0f172a, 0.95).setStrokeStyle(1.5, 0x38bdf8);
    this.journalText = this.add
      .text(38, 36, '', {
        fontFamily: 'monospace',
        fontSize: '8.5px',
        color: '#e2e8f0',
        wordWrap: { width: 404 }
      })
      .setOrigin(0, 0);

    this.journalPanel = this.add
      .container(0, 0, [bg, this.journalText])
      .setScrollFactor(0)
      .setDepth(90)
      .setVisible(false);
  }

  private createMapOverlay(): void {
    const bg = this.add.rectangle(240, 135, 340, 210, 0x0f172a, 0.95).setStrokeStyle(1.5, 0x818cf8);
    const title = this.add
      .text(240, 40, 'CARTE DE L’ORIGINE (M pour fermer)', {
        fontFamily: 'monospace',
        fontSize: '10px',
        color: '#e2e8f0'
      })
      .setOrigin(0.5, 0);
    this.mapGfx = this.add.graphics();
    const legend = this.add
      .text(240, 222, 'Cyan: position · Bleu: visité · Or: boss vaincus', {
        fontFamily: 'monospace',
        fontSize: '8px',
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
    const cellW = 42;
    const cellH = 24;
    const baseX = 135;
    const baseY = 66;

    for (const r of ROOMS) {
      if (!r.mapPos) continue;
      const visited = this.saveData.visitedRooms.includes(r.id);
      if (!visited) continue;
      const x = baseX + r.mapPos.gx * (cellW + 8);
      const y = baseY + r.mapPos.gy * (cellH + 6);
      const isCurrent = r.id === this.room.id;
      const fill = isCurrent ? 0x38bdf8 : 0x1e293b;
      const stroke = isCurrent ? 0xfef08a : 0x64748b;
      g.fillStyle(fill, 0.9);
      g.fillRect(x, y, cellW, cellH);
      g.lineStyle(1.5, stroke, 1);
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
      `CARNET DE X (${this.saveData.discoveredJournal.length}/11) · Boss V1: ${this.saveData.defeatedBosses.length}/4 · C/Tab fermer`,
      ''
    ];
    for (const id of this.saveData.discoveredJournal) {
      const e = JOURNAL_CATALOG[id];
      lines.push(`• ${e.title}: ${e.intuitiveRule} [${e.mathNote}]`);
    }
    this.journalText.setText(lines.join('\n'));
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
    this.player =
      preserveHp !== undefined ? { ...freshPlayer, hp: preserveHp } : freshPlayer;

    this.rebuildWorld();
    this.lastTeleportFrom = null;
    this.flashTimer = 0;
    this.slashTimer = 0;
    this.hitstopTimer = 0;

    if ((this.room.curves?.length ?? 0) > 0) this.unlockJournal('curves');
    if (this.enemies.some((e) => e.kind === 'mirror')) this.unlockJournal('mirror_enemy');
    if (this.enemies.some((e) => e.kind === 'mirror-boss')) this.unlockJournal('mirror_boss');
    if (this.enemies.some((e) => e.kind === 'boss-sequence')) this.unlockJournal('boss_sequence');
    if (this.enemies.some((e) => e.kind === 'boss-croupier')) this.unlockJournal('boss_croupier');
    if (this.enemies.some((e) => e.kind === 'boss-graph')) this.unlockJournal('boss_graph');

    this.roomLabel.setText(this.room.name);

    if (this.room.zone === 'ending') {
      const count = this.saveData.discoveredJournal.length;
      this.endingBanner
        .setText(
          `TU ES X = LA SOLUTION DE L'ORIGINE\n\n` +
            `Règles comprises : ${count} / 11 · Boss V1 vaincus : ${this.saveData.defeatedBosses.length} / 4\n` +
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
        this.portalLabels.push(lbl);
      }
    }

    for (const l of this.steleLabels) l.destroy();
    this.steleLabels = (this.room.steles ?? []).map((s) =>
      this.add
        .text(s.x, s.y - 24, s.label, {
          fontFamily: 'monospace',
          fontSize: '8px',
          color: '#22d3ee'
        })
        .setOrigin(0.5)
        .setDepth(30)
    );

    for (const l of this.probLabels) l.destroy();
    this.probLabels = (this.room.probabilisticTiles ?? []).map((t) =>
      this.add
        .text(t.x + t.width / 2, t.y - 8, `${Math.round(t.safeChance * 100)}%`, {
          fontFamily: 'monospace',
          fontSize: '8px',
          color: '#38bdf8'
        })
        .setOrigin(0.5)
        .setDepth(30)
    );

    this.cameraTarget.x = this.player.x;
    this.cameraTarget.y = this.player.y;
    const cam = this.cameras.main;
    cam.setBounds(0, 0, this.room.width, this.room.height);
    cam.startFollow(this.cameraTarget, true, 0.14, 0.14);

    this.drawStaticWorld();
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
    const g = this.worldGfx;
    g.clear();

    g.lineStyle(1, 0x1e293b, 0.45);
    for (let x = 0; x <= this.room.width; x += 32) g.lineBetween(x, 0, x, this.room.height);
    for (let y = 0; y <= this.room.height; y += 32) g.lineBetween(0, y, this.room.width, y);

    for (const r of this.room.platforms) {
      if (r.kind === 'hazard') {
        g.fillStyle(0xf43f5e, 0.35);
        g.fillRect(r.x, r.y, r.width, r.height);
        g.lineStyle(1.5, 0xf43f5e, 0.95);
        g.strokeRect(r.x, r.y, r.width, r.height);
      } else {
        g.fillStyle(0x1e293b, 0.95);
        g.fillRect(r.x, r.y, r.width, r.height);
        g.lineStyle(1.5, 0x475569, 1);
        g.strokeRect(r.x, r.y, r.width, r.height);
      }
    }

    if (this.world.curveSegments.length > 0) {
      g.lineStyle(2.5, 0x10b981, 1);
      for (const seg of this.world.curveSegments) {
        g.lineBetween(seg.p0.x, seg.p0.y, seg.p1.x, seg.p1.y);
      }
    }
  }

  private isPortalLocked(p: RoomExit): boolean {
    if (p.requiresBossDefeated && this.enemies.some((e) => isBossKind(e.kind) && e.alive)) {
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
    }
    if (wasGrounded && !this.player.grounded && this.player.vy < 0) {
      this.sfx.jump();
    }

    // Steles (unlock abilities & journal)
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
          this.unlockJournal(stele.ability);
          this.showToast(`Pouvoir débloqué : ${ABILITY_LABELS[stele.ability]} [E / ✦]`);
        }
      }
    }

    // Altars (checkpoint + full heal)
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
          this.showToast('Autel : Vie & point de sauvegarde restaurés');
        }
      }
    }

    // Contextual Power (single key E/F/✦)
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
          this.sfx.symmetry();
        } else {
          this.sfx.rotate();
        }
        const executed = executePowerTarget(this.player, powerTarget, powerCtx);
        this.player = executed.player;
        this.rotBlocks = executed.ctx.rotBlocks;
        this.transBlocks = executed.ctx.transBlocks;
        this.scaleBlocks = executed.ctx.scaleBlocks;
        this.rebuildWorld();
        if (executed.executedKind) {
          this.unlockJournal(executed.executedKind);
        }
      }
    }

    // 4-Directional Melee Slash (X / J / Enter)
    if (input.attackJustPressed) {
      const aim: SlashAimDir = input.up
        ? 'up'
        : input.down && !this.player.grounded
          ? 'down'
          : this.player.facing === 1
            ? 'right'
            : 'left';
      this.slashAim = aim;
      this.slashTimer = 0.13;
      this.sfx.slash();
      const slashRes = applyPlayerSlash(this.player, this.enemies, aim);
      this.enemies = slashRes.enemies;
      if (slashRes.hitCount > 0) {
        this.sfx.hit();
        this.hitstopTimer = 0.045;
        this.cameras.main.shake(70, 0.005);
        if (slashRes.pogoBounce) {
          this.player = { ...this.player, vy: -260, grounded: false };
        }
        for (const e of this.enemies) {
          if (isBossKind(e.kind) && !e.alive && !this.saveData.defeatedBosses.includes(e.kind)) {
            this.saveData.defeatedBosses.push(e.kind);
            this.saveStore.save(this.saveData);
            this.showToast(`Boss vaincu ! (${this.saveData.defeatedBosses.length}/4)`);
          }
        }
      }
    }

    // Enemies & player damage
    this.enemies = this.enemies.map((e) => stepEnemy(e, this.player, dt));
    for (const e of this.enemies) {
      if (playerTouchesEnemy(this.player, e)) {
        const beforeHp = this.player.hp;
        this.player = damagePlayer(this.player, 1, e.x);
        if (this.player.hp < beforeHp || !this.player.alive) {
          this.sfx.hit();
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

    // Check all portals (bidirectional exits)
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

    this.drawDynamicLayer(powerTarget);
    this.drawHudLayer(powerTarget);
    this.drawDebugLayer(powerTarget);
  }

  private drawDynamicLayer(powerTarget: PowerTarget | null): void {
    const g = this.dynamicGfx;
    g.clear();

    // Steles (ability unlock pillars)
    for (const s of this.room.steles ?? []) {
      const unlocked = this.saveData.unlockedAbilities.includes(s.ability);
      g.fillStyle(unlocked ? 0x0e7490 : 0x22d3ee, unlocked ? 0.35 : 0.7);
      g.fillRect(s.x - 6, s.y - 14, 12, 24);
      g.lineStyle(1.5, 0x67e8f9, 1);
      g.strokeRect(s.x - 6, s.y - 14, 12, 24);
    }

    // Altars (checkpoint diamonds)
    for (const a of this.room.altars ?? []) {
      g.lineStyle(1.8, 0xfde047, 0.95);
      g.strokeTriangle(a.x, a.y - 12, a.x - 9, a.y + 8, a.x + 9, a.y + 8);
      g.fillStyle(0xfef08a, 0.45);
      g.fillCircle(a.x, a.y, 4);
    }

    // Rotatable blocks (amber)
    for (const b of this.rotBlocks) {
      const r = rotatableToRect(b);
      const targeted = powerTarget?.id === b.id;
      g.fillStyle(0xf59e0b, targeted ? 0.4 : 0.2);
      g.fillRect(r.x, r.y, r.width, r.height);
      g.lineStyle(targeted ? 2.2 : 1.6, 0xf59e0b, targeted ? 1 : 0.65);
      g.strokeRect(r.x, r.y, r.width, r.height);
      g.fillStyle(0xfef08a, 1);
      g.fillCircle(b.cx, b.cy, 2.5);
    }

    // Translatable blocks (cyan)
    for (const b of this.transBlocks) {
      const r = translatableToRect(b);
      const targeted = powerTarget?.id === b.id;
      g.fillStyle(0x06b6d4, targeted ? 0.4 : 0.25);
      g.fillRect(r.x, r.y, r.width, r.height);
      g.lineStyle(targeted ? 2.2 : 1.6, 0x22d3ee, 0.95);
      g.strokeRect(r.x, r.y, r.width, r.height);
    }

    // Scalable blocks (emerald)
    for (const b of this.scaleBlocks) {
      const r = scalableToRect(b);
      const targeted = powerTarget?.id === b.id;
      g.fillStyle(0x10b981, targeted ? 0.4 : 0.25);
      g.fillRect(r.x, r.y, r.width, r.height);
      g.lineStyle(targeted ? 2.2 : 1.6, 0x34d399, 0.95);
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
      g.lineStyle(active ? 2.2 : 1.2, active ? 0x22d3ee : 0x818cf8, active ? 0.95 : 0.45);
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

    // Diegetic target halo + label
    if (powerTarget) {
      const locked = powerTarget.kind === 'locked';
      g.lineStyle(1.8, locked ? 0x94a3b8 : 0xfef08a, 0.85);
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

    // Enemies & Bosses (with telegraph ring and hit flash)
    for (const e of this.enemies) {
      if (!e.alive) continue;
      const hw = e.width / 2;
      const hh = e.height / 2;
      if (isBossKind(e.kind)) {
        const vulnerable = e.phase === 1 || e.stunTimer > 0;
        const color =
          e.hitFlashTimer > 0 || e.invulnTimer > 0
            ? 0xffffff
            : vulnerable
              ? 0x22d3ee
              : 0xc084fc;
        if (e.telegraphTimer > 0) {
          g.lineStyle(2, 0xf43f5e, 0.9);
          g.strokeCircle(e.x, e.y, 24);
        }
        g.lineStyle(2.5, color, 1);
        g.strokeRect(e.x - hw, e.y - hh, e.width, e.height);
        g.lineBetween(e.x - hw, e.y - hh, e.x + hw, e.y + hh);
      } else {
        const color =
          e.hitFlashTimer > 0 || e.invulnTimer > 0
            ? 0xffffff
            : e.kind === 'mirror'
              ? 0xa855f7
              : e.kind === 'dice'
                ? 0x38bdf8
                : 0xfb923c;
        g.lineStyle(2, color, 1);
        g.strokeRect(e.x - hw, e.y - hh, e.width, e.height);
      }
    }

    // Symmetry Ghost Preview
    if (powerTarget?.kind === 'symmetry') {
      g.lineStyle(1.5, 0x22d3ee, 0.45);
      g.lineBetween(powerTarget.target.x - 6, powerTarget.target.y - 9, powerTarget.target.x + 6, powerTarget.target.y + 9);
      g.lineBetween(powerTarget.target.x + 6, powerTarget.target.y - 9, powerTarget.target.x - 6, powerTarget.target.y + 9);
    }

    if (this.flashTimer > 0 && this.lastTeleportFrom) {
      g.lineStyle(2, 0x22d3ee, (this.flashTimer / 0.22) * 0.8);
      g.lineBetween(this.lastTeleportFrom.x, this.lastTeleportFrom.y, this.player.x, this.player.y);
    }

    // 4-Directional Slash visual
    if (this.slashTimer > 0) {
      const alpha = this.slashTimer / 0.13;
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
      g.lineStyle(2.5, 0xfef08a, alpha);
      g.strokeCircle(sx, sy, 13);
    }

    // Player X (flickers during invulnerability, streaks during dash)
    const blinkHide = this.player.invulnTimer > 0 && Math.floor(this.elapsedSeconds * 18) % 2 === 0;
    if (!blinkHide) {
      if (this.player.dashTimer > 0) {
        g.lineStyle(2, 0x67e8f9, 0.65);
        g.lineBetween(
          this.player.x - this.player.dashDir * 14,
          this.player.y,
          this.player.x,
          this.player.y
        );
      }
      const tilt = Phaser.Math.Clamp(this.player.vx / 155, -1, 1) * 2.5;
      const px = this.player.x;
      const py = this.player.y;
      const hw = this.player.width / 2;
      const hh = this.player.height / 2;
      g.lineStyle(2.4, this.player.wallSlide ? 0x67e8f9 : 0x38bdf8, 1);
      g.lineBetween(px - hw + tilt, py - hh, px + hw + tilt, py + hh);
      g.lineBetween(px + hw + tilt, py - hh, px - hw + tilt, py + hh);
      g.fillStyle(0xe0f2fe, 1);
      g.fillCircle(px + tilt * 0.5, py, 2);
    }
  }

  private drawHudLayer(powerTarget: PowerTarget | null): void {
    const g = this.hudGfx;
    g.clear();

    // 5 HP fragments top-left (scrollFactor 0)
    for (let i = 0; i < this.player.maxHp; i++) {
      const hx = 14 + i * 14;
      const hy = 12;
      if (i < this.player.hp) {
        g.fillStyle(0x38bdf8, 1);
        g.fillRect(hx - 4, hy - 4, 8, 8);
      } else {
        g.lineStyle(1.4, 0x475569, 0.9);
        g.strokeRect(hx - 4, hy - 4, 8, 8);
      }
    }

    // Contextual power / unlocked abilities summary
    if (powerTarget && powerTarget.kind !== 'locked') {
      this.powerHudLabel.setText(`✦ ${ABILITY_LABELS[powerTarget.kind]} [E]`);
    } else {
      this.powerHudLabel.setText(
        `Pouvoirs: ${this.saveData.unlockedAbilities.length}/5 · [M]Carte · [C]Carnet`
      );
    }

    // Fixed bottom-center Boss HP bar
    const boss = this.enemies.find((e) => isBossKind(e.kind) && e.alive);
    if (boss) {
      const barW = 200;
      const barX = 240 - barW / 2;
      const barY = 244;
      const vulnerable = boss.phase === 1 || boss.stunTimer > 0;
      g.fillStyle(0x0f172a, 0.9);
      g.fillRect(barX - 2, barY - 2, barW + 4, 10);
      g.lineStyle(1, 0x475569, 1);
      g.strokeRect(barX - 2, barY - 2, barW + 4, 10);
      g.fillStyle(vulnerable ? 0x22d3ee : 0xc084fc, 1);
      g.fillRect(barX, barY, (barW * boss.hp) / boss.maxHp, 6);

      const baseName = BOSS_NAMES[boss.kind] ?? 'GARDIEN';
      const suffix =
        boss.kind === 'boss-croupier'
          ? ` · DÉ [${boss.dieValue}] (${boss.dieValue % 2 === 0 ? 'PAIR: OUVERT' : 'IMPAIR: CHARGE'})`
          : '';
      this.bossHudLabel.setText(`${baseName}${suffix}`).setVisible(true);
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
