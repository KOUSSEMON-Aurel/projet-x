import type { Vec2 } from '../math/symmetry';
import type { RectPlatform } from '../physics/geometry';

export interface RotatableBlockSpec {
  id: string;
  /** Pivot center X */
  cx: number;
  /** Pivot center Y */
  cy: number;
  width: number;
  height: number;
  /** Initial angle in multiples of 90 degrees (0, 1, 2, 3) */
  quarterTurns: 0 | 1 | 2 | 3;
  range: number;
}

export interface RotatableBlockState extends RotatableBlockSpec {}

/**
 * Converts a rotatable block into an axis-aligned RectPlatform based on its current 90-degree orientation.
 */
export function rotatableToRect(block: RotatableBlockState): RectPlatform {
  const isOdd = block.quarterTurns % 2 === 1;
  const w = isOdd ? block.height : block.width;
  const h = isOdd ? block.width : block.height;
  return {
    id: block.id,
    x: block.cx - w / 2,
    y: block.cy - h / 2,
    width: w,
    height: h,
    kind: 'solid'
  };
}

/**
 * Rotates the nearest rotatable block within range by 90 degrees clockwise.
 */
export function tryRotateNearest(
  playerPos: Vec2,
  blocks: RotatableBlockState[]
): { rotatedId: string | null; blocks: RotatableBlockState[] } {
  let nearestIdx = -1;
  let nearestDist = Infinity;

  for (let i = 0; i < blocks.length; i++) {
    const b = blocks[i];
    const d = Math.hypot(playerPos.x - b.cx, playerPos.y - b.cy);
    if (d <= b.range && d < nearestDist) {
      nearestDist = d;
      nearestIdx = i;
    }
  }

  if (nearestIdx === -1) {
    return { rotatedId: null, blocks };
  }

  const next = blocks.map((b, idx) =>
    idx === nearestIdx
      ? { ...b, quarterTurns: ((b.quarterTurns + 1) % 4) as 0 | 1 | 2 | 3 }
      : b
  );
  return { rotatedId: blocks[nearestIdx].id, blocks: next };
}
