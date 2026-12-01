import { reflectPoint, type SymmetryAxis, type Vec2 } from '../math/symmetry';
import { rectsOverlap } from '../physics/geometry';
import type { PhysicsWorld, PlayerState } from '../physics/PlayerController';

export interface SymmetryField {
  id: string;
  axis: SymmetryAxis;
  range: number;
}

export type SymmetryResult =
  | { ok: true; target: Vec2; field: SymmetryField }
  | { ok: false; reason: 'no_field' | 'blocked' | 'out_of_bounds' };

function distanceToAxis(point: Vec2, axis: SymmetryAxis): number {
  return axis.kind === 'vertical' ? Math.abs(point.x - axis.x) : Math.abs(point.y - axis.y);
}

/**
 * Evaluates whether the player can use the Symmetry ability right now
 * and returns the safe reflected target position.
 */
export function evaluateSymmetry(
  player: PlayerState,
  fields: SymmetryField[],
  world: PhysicsWorld
): SymmetryResult {
  let nearest: SymmetryField | null = null;
  let nearestDist = Infinity;

  for (const field of fields) {
    const d = distanceToAxis({ x: player.x, y: player.y }, field.axis);
    if (d <= field.range && d < nearestDist) {
      nearest = field;
      nearestDist = d;
    }
  }

  if (!nearest) {
    return { ok: false, reason: 'no_field' };
  }

  const target = reflectPoint({ x: player.x, y: player.y }, nearest.axis);
  const halfW = player.width / 2;
  const halfH = player.height / 2;

  if (
    target.x - halfW < 0 ||
    target.x + halfW > world.bounds.width ||
    target.y - halfH < 0 ||
    target.y + halfH > world.bounds.height
  ) {
    return { ok: false, reason: 'out_of_bounds' };
  }

  for (const r of world.rects) {
    if ((r.kind ?? 'solid') === 'solid') {
      if (rectsOverlap(target.x - halfW, target.y - halfH, player.width, player.height, r.x, r.y, r.width, r.height)) {
        return { ok: false, reason: 'blocked' };
      }
    }
  }

  return { ok: true, target, field: nearest };
}
