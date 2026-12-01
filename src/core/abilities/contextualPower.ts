import { reflectPoint, type Vec2 } from '../math/symmetry';
import { rectsOverlap } from '../physics/geometry';
import type { PhysicsWorld, PlayerState } from '../physics/PlayerController';
import type { AbilityId } from '../save/SaveData';
import type { RotatableBlockState } from './rotation';
import type { ScalableBlockSpec } from './scale';
import type { SymmetryField } from './symmetry';
import { translatableToRect, type TranslatableBlockSpec } from './translation';

export type PowerTarget =
  | { kind: 'symmetry'; id: string; x: number; y: number; dist: number; target: Vec2; field: SymmetryField }
  | { kind: 'rotation'; id: string; x: number; y: number; dist: number }
  | { kind: 'translation'; id: string; x: number; y: number; dist: number }
  | { kind: 'scale'; id: string; x: number; y: number; dist: number }
  | { kind: 'locked'; required: AbilityId; id: string; x: number; y: number; dist: number };

export interface PowerContext {
  fields: SymmetryField[];
  rotBlocks: RotatableBlockState[];
  transBlocks: TranslatableBlockSpec[];
  scaleBlocks: ScalableBlockSpec[];
}

function isTargetClear(target: Vec2, player: PlayerState, world: PhysicsWorld): boolean {
  const halfW = player.width / 2;
  const halfH = player.height / 2;
  if (
    target.x - halfW < 0 ||
    target.x + halfW > world.bounds.width ||
    target.y - halfH < 0 ||
    target.y + halfH > world.bounds.height
  ) {
    return false;
  }
  for (const r of world.rects) {
    if ((r.kind ?? 'solid') === 'solid') {
      if (
        rectsOverlap(
          target.x - halfW,
          target.y - halfH,
          player.width,
          player.height,
          r.x,
          r.y,
          r.width,
          r.height
        )
      ) {
        return false;
      }
    }
  }
  return true;
}

/**
 * Finds the best mathematical object in range for the single contextual power button.
 * Prioritizes unlocked targets; returns `{ kind: 'locked', ... }` if only locked mechanisms are in range.
 */
export function findBestPowerTarget(
  player: PlayerState,
  unlockedAbilities: readonly AbilityId[],
  ctx: PowerContext,
  world: PhysicsWorld
): PowerTarget | null {
  const unlocked = new Set<AbilityId>(unlockedAbilities);
  let bestUnlocked: PowerTarget | null = null;
  let bestLocked: Extract<PowerTarget, { kind: 'locked' }> | null = null;

  const considerUnlocked = (candidate: Exclude<PowerTarget, { kind: 'locked' }>): void => {
    if (!bestUnlocked || candidate.dist < bestUnlocked.dist) {
      bestUnlocked = candidate;
    }
  };

  const considerLocked = (required: AbilityId, id: string, x: number, y: number, dist: number): void => {
    if (!bestLocked || dist < bestLocked.dist) {
      bestLocked = { kind: 'locked', required, id, x, y, dist };
    }
  };

  for (const field of ctx.fields) {
    const dist =
      field.axis.kind === 'vertical'
        ? Math.abs(player.x - field.axis.x)
        : Math.abs(player.y - field.axis.y);
    if (dist > field.range) continue;

    const ix = field.axis.kind === 'vertical' ? field.axis.x : player.x;
    const iy = field.axis.kind === 'horizontal' ? field.axis.y : player.y;

    if (!unlocked.has('symmetry')) {
      considerLocked('symmetry', field.id, ix, iy, dist);
      continue;
    }

    const target = reflectPoint({ x: player.x, y: player.y }, field.axis);
    if (isTargetClear(target, player, world)) {
      considerUnlocked({ kind: 'symmetry', id: field.id, x: ix, y: iy, dist, target, field });
    }
  }

  for (const b of ctx.rotBlocks) {
    const dist = Math.hypot(player.x - b.cx, player.y - b.cy);
    if (dist > b.range) continue;
    if (!unlocked.has('rotation')) {
      considerLocked('rotation', b.id, b.cx, b.cy, dist);
    } else {
      considerUnlocked({ kind: 'rotation', id: b.id, x: b.cx, y: b.cy, dist });
    }
  }

  for (const b of ctx.transBlocks) {
    const r = translatableToRect(b);
    const cx = r.x + r.width / 2;
    const cy = r.y + r.height / 2;
    const dist = Math.hypot(player.x - cx, player.y - cy);
    if (dist > b.range) continue;
    if (!unlocked.has('translation')) {
      considerLocked('translation', b.id, cx, cy, dist);
    } else {
      considerUnlocked({ kind: 'translation', id: b.id, x: cx, y: cy, dist });
    }
  }

  for (const b of ctx.scaleBlocks) {
    const dist = Math.hypot(player.x - b.cx, player.y - b.cy);
    if (dist > b.range) continue;
    if (!unlocked.has('scale')) {
      considerLocked('scale', b.id, b.cx, b.cy, dist);
    } else {
      considerUnlocked({ kind: 'scale', id: b.id, x: b.cx, y: b.cy, dist });
    }
  }

  return bestUnlocked ?? bestLocked;
}

/**
 * Executes a resolved PowerTarget purely and returns updated player, context, and executed ability.
 */
export function executePowerTarget(
  player: PlayerState,
  target: PowerTarget | null,
  ctx: PowerContext
): { player: PlayerState; ctx: PowerContext; executedKind: AbilityId | null } {
  if (!target || target.kind === 'locked') {
    return { player, ctx, executedKind: null };
  }

  if (target.kind === 'symmetry') {
    return {
      player: {
        ...player,
        x: target.target.x,
        y: target.target.y,
        vy: Math.min(player.vy, 0),
        grounded: false,
        onCurve: false
      },
      ctx,
      executedKind: 'symmetry'
    };
  }

  if (target.kind === 'rotation') {
    return {
      player,
      ctx: {
        ...ctx,
        rotBlocks: ctx.rotBlocks.map((b) =>
          b.id === target.id
            ? { ...b, quarterTurns: ((b.quarterTurns + 1) % 4) as 0 | 1 | 2 | 3 }
            : b
        )
      },
      executedKind: 'rotation'
    };
  }

  if (target.kind === 'translation') {
    return {
      player,
      ctx: {
        ...ctx,
        transBlocks: ctx.transBlocks.map((b) =>
          b.id === target.id
            ? { ...b, currentStep: (b.currentStep + 1) % (b.maxSteps + 1) }
            : b
        )
      },
      executedKind: 'translation'
    };
  }

  return {
    player,
    ctx: {
      ...ctx,
      scaleBlocks: ctx.scaleBlocks.map((b) =>
        b.id === target.id ? { ...b, scale: (b.scale === 1 ? 2 : 1) as 1 | 2 } : b
      )
    },
    executedKind: 'scale'
  };
}
