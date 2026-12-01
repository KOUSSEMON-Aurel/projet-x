import type { Vec2 } from '../math/symmetry';
import type { RectPlatform } from '../physics/geometry';

export interface ScalableBlockSpec {
  id: string;
  /** Anchor center X */
  cx: number;
  /** Anchor bottom Y (or center Y) */
  cy: number;
  baseWidth: number;
  baseHeight: number;
  /** Scale factor: 1 = normal, 2 = enlarged */
  scale: 1 | 2;
  range: number;
}

export function scalableToRect(b: ScalableBlockSpec): RectPlatform {
  const w = b.baseWidth * b.scale;
  const h = b.baseHeight * b.scale;
  return {
    id: b.id,
    x: b.cx - w / 2,
    y: b.cy - h / 2,
    width: w,
    height: h,
    kind: 'solid'
  };
}

/**
 * Toggles scale (1x <-> 2x) on the nearest scalable block within range.
 */
export function tryScaleNearest(
  playerPos: Vec2,
  blocks: ScalableBlockSpec[]
): { scaledId: string | null; blocks: ScalableBlockSpec[] } {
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
    return { scaledId: null, blocks };
  }

  const next = blocks.map((b, idx) =>
    idx === nearestIdx ? { ...b, scale: (b.scale === 1 ? 2 : 1) as 1 | 2 } : b
  );
  return { scaledId: blocks[nearestIdx].id, blocks: next };
}
