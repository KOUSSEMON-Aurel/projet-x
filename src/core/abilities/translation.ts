import type { Vec2 } from '../math/symmetry';
import type { RectPlatform } from '../physics/geometry';

export interface TranslatableBlockSpec {
  id: string;
  x: number;
  y: number;
  width: number;
  height: number;
  /** Step vector per activation */
  stepX: number;
  stepY: number;
  maxSteps: number;
  currentStep: number;
  range: number;
}

export function translatableToRect(b: TranslatableBlockSpec): RectPlatform {
  return {
    id: b.id,
    x: b.x + b.stepX * b.currentStep,
    y: b.y + b.stepY * b.currentStep,
    width: b.width,
    height: b.height,
    kind: 'solid'
  };
}

/**
 * Translates the nearest translatable block by one step (cycling back to 0 after maxSteps).
 */
export function tryTranslateNearest(
  playerPos: Vec2,
  blocks: TranslatableBlockSpec[]
): { translatedId: string | null; blocks: TranslatableBlockSpec[] } {
  let nearestIdx = -1;
  let nearestDist = Infinity;

  for (let i = 0; i < blocks.length; i++) {
    const r = translatableToRect(blocks[i]);
    const cx = r.x + r.width / 2;
    const cy = r.y + r.height / 2;
    const d = Math.hypot(playerPos.x - cx, playerPos.y - cy);
    if (d <= blocks[i].range && d < nearestDist) {
      nearestDist = d;
      nearestIdx = i;
    }
  }

  if (nearestIdx === -1) {
    return { translatedId: null, blocks };
  }

  const next = blocks.map((b, idx) =>
    idx === nearestIdx
      ? { ...b, currentStep: (b.currentStep + 1) % (b.maxSteps + 1) }
      : b
  );
  return { translatedId: blocks[nearestIdx].id, blocks: next };
}
