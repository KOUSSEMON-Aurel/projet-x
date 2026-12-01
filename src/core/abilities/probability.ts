import type { RectPlatform } from '../physics/geometry';

export interface ProbabilisticTileSpec {
  id: string;
  x: number;
  y: number;
  width: number;
  height: number;
  /** Probability [0..1] that the tile is safe/solid during active phase */
  safeChance: number;
  /** Deterministic cycle offset in seconds */
  phaseOffset: number;
}

/**
 * Evaluates whether a probabilistic tile is currently solid or hazard-flickering.
 * Uses a deterministic periodic law so players can read and time the probability.
 */
export function isProbTileSafe(tile: ProbabilisticTileSpec, timeSeconds: number): boolean {
  const period = 3.0;
  const t = ((timeSeconds + tile.phaseOffset) % period + period) % period;
  return t < period * tile.safeChance;
}

export function probTileToRect(tile: ProbabilisticTileSpec, timeSeconds: number): RectPlatform {
  return {
    id: tile.id,
    x: tile.x,
    y: tile.y,
    width: tile.width,
    height: tile.height,
    kind: isProbTileSafe(tile, timeSeconds) ? 'solid' : 'hazard'
  };
}
