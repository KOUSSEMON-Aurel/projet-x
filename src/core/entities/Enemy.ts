import { rectsOverlap } from '../physics/geometry';
import type { PlayerState } from '../physics/PlayerController';

export type EnemyKind =
  | 'mirror'
  | 'sentinel'
  | 'dice'
  | 'tangent'
  | 'mirror-boss'
  | 'boss-sequence'
  | 'boss-croupier'
  | 'boss-graph';

export type SlashAimDir = 'left' | 'right' | 'up' | 'down';

export interface EnemySpec {
  id: string;
  kind: EnemyKind;
  x: number;
  y: number;
  mirrorAxisX?: number;
  patrolMinX?: number;
  patrolMaxX?: number;
}

export interface EnemyState {
  id: string;
  kind: EnemyKind;
  x: number;
  y: number;
  baseY: number;
  vx: number;
  width: number;
  height: number;
  hp: number;
  maxHp: number;
  mirrorAxisX: number;
  patrolMinX: number;
  patrolMaxX: number;
  invulnTimer: number;
  stunTimer: number;
  dashTimer: number;
  telegraphTimer: number;
  hitFlashTimer: number;
  cycleCount: number;
  dieValue: number;
  phase: 1 | 2 | 3;
  alive: boolean;
}

export function isBossKind(kind: EnemyKind): boolean {
  return (
    kind === 'mirror-boss' ||
    kind === 'boss-sequence' ||
    kind === 'boss-croupier' ||
    kind === 'boss-graph'
  );
}

export function createEnemyState(spec: EnemySpec): EnemyState {
  const boss = isBossKind(spec.kind);
  const hp = boss ? 6 : 2;
  return {
    id: spec.id,
    kind: spec.kind,
    x: spec.x,
    y: spec.y,
    baseY: spec.y,
    vx: spec.kind === 'sentinel' || spec.kind === 'tangent' ? 56 : 0,
    width: boss ? 22 : 16,
    height: boss ? 30 : 20,
    hp,
    maxHp: hp,
    mirrorAxisX: spec.mirrorAxisX ?? spec.x,
    patrolMinX: spec.patrolMinX ?? spec.x - 60,
    patrolMaxX: spec.patrolMaxX ?? spec.x + 60,
    invulnTimer: 0,
    stunTimer: 0,
    dashTimer: boss ? 1.8 : 1.0,
    telegraphTimer: 0,
    hitFlashTimer: 0,
    cycleCount: 0,
    dieValue: 2,
    phase: 1,
    alive: true
  };
}

/**
 * Advances an enemy or V1 boss deterministically according to its mathematical rule.
 */
export function stepEnemy(enemy: EnemyState, player: PlayerState, dt: number): EnemyState {
  if (!enemy.alive) return enemy;
  const safeDt = Math.min(Math.max(dt, 0), 0.05);

  let {
    x,
    y,
    vx,
    invulnTimer,
    stunTimer,
    dashTimer,
    telegraphTimer,
    hitFlashTimer,
    cycleCount,
    dieValue,
    phase
  } = enemy;

  invulnTimer = Math.max(0, invulnTimer - safeDt);
  stunTimer = Math.max(0, stunTimer - safeDt);
  telegraphTimer = Math.max(0, telegraphTimer - safeDt);
  hitFlashTimer = Math.max(0, hitFlashTimer - safeDt);

  if (enemy.kind === 'mirror') {
    const targetX = 2 * enemy.mirrorAxisX - player.x;
    const clampedX = Math.max(enemy.patrolMinX, Math.min(enemy.patrolMaxX, targetX));
    vx = (clampedX - x) * 6;
    x += vx * safeDt;
  } else if (enemy.kind === 'sentinel') {
    x += vx * safeDt;
    if (x <= enemy.patrolMinX) {
      x = enemy.patrolMinX;
      vx = Math.abs(vx);
    } else if (x >= enemy.patrolMaxX) {
      x = enemy.patrolMaxX;
      vx = -Math.abs(vx);
    }
  } else if (enemy.kind === 'dice') {
    dashTimer -= safeDt;
    if (dashTimer <= 0) {
      cycleCount = (cycleCount + 1) % 6;
      dieValue = cycleCount + 1;
      dashTimer = 1.2;
      vx = dieValue % 2 === 0 ? 40 : -40;
    }
    x = Math.max(enemy.patrolMinX, Math.min(enemy.patrolMaxX, x + vx * safeDt));
  } else if (enemy.kind === 'tangent') {
    x += vx * safeDt;
    if (x <= enemy.patrolMinX) {
      x = enemy.patrolMinX;
      vx = 95;
    } else if (x >= enemy.patrolMaxX) {
      x = enemy.patrolMaxX;
      vx = -95;
    }
  } else if (enemy.kind === 'mirror-boss') {
    phase = enemy.hp <= 2 ? 3 : enemy.hp <= 4 ? 2 : 1;
    if (stunTimer > 0) {
      vx = 0;
    } else {
      const prevDash = dashTimer;
      dashTimer -= safeDt;
      if (prevDash > 0.35 && dashTimer <= 0.35) {
        telegraphTimer = 0.35;
      }
      if (dashTimer <= 0) {
        const targetX = 2 * enemy.mirrorAxisX - player.x;
        const dir = targetX >= x ? 1 : -1;
        const speed = phase === 3 ? 210 : phase === 2 ? 175 : 140;
        vx = dir * speed;
        x += vx * safeDt;
        if (Math.abs(x - targetX) < 10 || x <= enemy.patrolMinX || x >= enemy.patrolMaxX) {
          x = Math.max(enemy.patrolMinX, Math.min(enemy.patrolMaxX, x));
          stunTimer = phase === 3 ? 0.85 : 1.15;
          dashTimer = phase === 3 ? 1.1 : phase === 2 ? 1.5 : 1.9;
        }
      } else {
        const targetX = 2 * enemy.mirrorAxisX - player.x;
        const clampedX = Math.max(enemy.patrolMinX, Math.min(enemy.patrolMaxX, targetX));
        vx = (clampedX - x) * (phase === 1 ? 3.5 : 5);
        x += vx * safeDt;
      }
    }
  } else if (enemy.kind === 'boss-sequence') {
    phase = enemy.hp <= 2 ? 3 : enemy.hp <= 4 ? 2 : 1;
    const fib = [1, 1, 2, 3];
    if (stunTimer > 0) {
      vx = 0;
    } else {
      const prevDash = dashTimer;
      dashTimer -= safeDt;
      if (prevDash > 0.35 && dashTimer <= 0.35) {
        telegraphTimer = 0.35;
      }
      if (dashTimer <= 0) {
        const stepSize = fib[cycleCount % fib.length] * 28;
        const dir = player.x >= x ? 1 : -1;
        x = Math.max(enemy.patrolMinX, Math.min(enemy.patrolMaxX, x + dir * stepSize));
        cycleCount++;
        if (cycleCount % fib.length === 0) {
          stunTimer = phase === 3 ? 0.9 : 1.3;
        }
        dashTimer = phase === 3 ? 0.45 : 0.6;
      }
    }
  } else if (enemy.kind === 'boss-croupier') {
    phase = enemy.hp <= 2 ? 3 : enemy.hp <= 4 ? 2 : 1;
    const prevDash = dashTimer;
    dashTimer -= safeDt;
    if (prevDash > 0.35 && dashTimer <= 0.35) {
      telegraphTimer = 0.35;
    }
    if (dashTimer <= 0) {
      cycleCount++;
      dieValue = ((cycleCount * 5 + 1) % 6) + 1;
      stunTimer = dieValue % 2 === 0 ? (phase === 3 ? 0.95 : 1.3) : 0;
      dashTimer = phase === 3 ? 1.0 : 1.35;
    }
    if (stunTimer > 0) {
      vx = 0;
    } else {
      const dir = player.x >= x ? 1 : -1;
      vx = dir * (phase === 3 ? 150 : 115);
      x = Math.max(enemy.patrolMinX, Math.min(enemy.patrolMaxX, x + vx * safeDt));
    }
  } else if (enemy.kind === 'boss-graph') {
    phase = enemy.hp <= 2 ? 3 : enemy.hp <= 4 ? 2 : 1;
    if (stunTimer > 0) {
      vx = 0;
    } else {
      const speed = phase === 3 ? 130 : phase === 2 ? 105 : 85;
      if (vx === 0) vx = speed;
      x += (vx > 0 ? 1 : -1) * speed * safeDt;
      if (x <= enemy.patrolMinX) {
        x = enemy.patrolMinX;
        vx = speed;
        stunTimer = 1.0;
      } else if (x >= enemy.patrolMaxX) {
        x = enemy.patrolMaxX;
        vx = -speed;
        stunTimer = 1.0;
      }
      const norm = (x - enemy.patrolMinX) / Math.max(1, enemy.patrolMaxX - enemy.patrolMinX);
      y = enemy.baseY - Math.sin(norm * Math.PI * (phase + 1)) * 34;
    }
  }

  return {
    ...enemy,
    x,
    y,
    vx,
    invulnTimer,
    stunTimer,
    dashTimer,
    telegraphTimer,
    hitFlashTimer,
    cycleCount,
    dieValue,
    phase
  };
}

export function playerTouchesEnemy(player: PlayerState, enemy: EnemyState): boolean {
  if (!enemy.alive || !player.alive) return false;
  return rectsOverlap(
    player.x - player.width / 2 + 2,
    player.y - player.height / 2 + 2,
    player.width - 4,
    player.height - 4,
    enemy.x - enemy.width / 2,
    enemy.y - enemy.height / 2,
    enemy.width,
    enemy.height
  );
}

/**
 * Applies a 4-directional melee slash, returning updated enemies, hit count, and pogo-bounce flag.
 */
export function applyPlayerSlash(
  player: PlayerState,
  enemies: EnemyState[],
  aimDir: SlashAimDir = player.facing === 1 ? 'right' : 'left'
): { enemies: EnemyState[]; hitCount: number; pogoBounce: boolean } {
  const slashW = 28;
  const slashH = 26;
  let slashX: number;
  let slashY: number;

  if (aimDir === 'up') {
    slashX = player.x - slashW / 2;
    slashY = player.y - player.height / 2 - slashH + 4;
  } else if (aimDir === 'down') {
    slashX = player.x - slashW / 2;
    slashY = player.y + player.height / 2 - 4;
  } else if (aimDir === 'right') {
    slashX = player.x + 2;
    slashY = player.y - slashH / 2;
  } else {
    slashX = player.x - 2 - slashW;
    slashY = player.y - slashH / 2;
  }

  let hitCount = 0;
  const next = enemies.map((e) => {
    if (!e.alive || e.invulnTimer > 0) return e;
    const hit = rectsOverlap(
      slashX,
      slashY,
      slashW,
      slashH,
      e.x - e.width / 2,
      e.y - e.height / 2,
      e.width,
      e.height
    );
    if (!hit) return e;

    if (isBossKind(e.kind) && e.phase > 1 && e.stunTimer <= 0) {
      return e;
    }

    hitCount++;
    const nextHp = e.hp - 1;
    const boss = isBossKind(e.kind);
    const knockX = boss ? 0 : (e.x >= player.x ? 1 : -1) * 12;
    const nextX = Math.max(e.patrolMinX, Math.min(e.patrolMaxX, e.x + knockX));
    return {
      ...e,
      x: nextX,
      hp: nextHp,
      alive: nextHp > 0,
      invulnTimer: 0.35,
      hitFlashTimer: 0.14
    };
  });

  const pogoBounce = hitCount > 0 && aimDir === 'down' && !player.grounded;
  return { enemies: next, hitCount, pogoBounce };
}
