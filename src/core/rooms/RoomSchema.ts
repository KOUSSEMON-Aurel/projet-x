import type { ProbabilisticTileSpec } from '../abilities/probability';
import { probTileToRect } from '../abilities/probability';
import type { RotatableBlockSpec, RotatableBlockState } from '../abilities/rotation';
import { rotatableToRect } from '../abilities/rotation';
import type { ScalableBlockSpec } from '../abilities/scale';
import { scalableToRect } from '../abilities/scale';
import type { SymmetryField } from '../abilities/symmetry';
import type { TranslatableBlockSpec } from '../abilities/translation';
import { translatableToRect } from '../abilities/translation';
import type { EnemySpec } from '../entities/Enemy';
import type { SymmetryAxis, Vec2 } from '../math/symmetry';
import type { CurveSpec, RectPlatform } from '../physics/geometry';
import { buildCurveSegments } from '../physics/geometry';
import type { PhysicsWorld } from '../physics/PlayerController';
import type { AbilityId } from '../save/SaveData';

export interface SymmetryAxisSpec {
  id: string;
  kind: 'vertical' | 'horizontal';
  value: number;
  range: number;
}

export interface RuleSteleSpec {
  id: string;
  x: number;
  y: number;
  ability: AbilityId;
  label: string;
}

export interface AltarSpec {
  id: string;
  x: number;
  y: number;
}

export interface TorchSpec {
  x: number;
  y: number;
}

export interface RoomExit {
  x: number;
  y: number;
  width: number;
  height: number;
  targetRoomId: string;
  targetSpawn?: Vec2;
  label?: string;
  requiresBossDefeated?: boolean;
  requiresBossId?: string;
  requiresAllV1Bosses?: boolean;
}

export interface RoomDefinition {
  id: string;
  name: string;
  zone?: 'hub' | 'geometry' | 'sequences' | 'probability' | 'functions' | 'ending';
  mapPos?: { gx: number; gy: number };
  width: number;
  height: number;
  spawn: Vec2;
  exit: RoomExit;
  extraPortals?: RoomExit[];
  requiredAbility?: AbilityId;
  platforms: RectPlatform[];
  curves?: CurveSpec[];
  symmetryAxes?: SymmetryAxisSpec[];
  rotatableBlocks?: RotatableBlockSpec[];
  translatableBlocks?: TranslatableBlockSpec[];
  scalableBlocks?: ScalableBlockSpec[];
  probabilisticTiles?: ProbabilisticTileSpec[];
  steles?: RuleSteleSpec[];
  altars?: AltarSpec[];
  torches?: TorchSpec[];
  hasCeiling?: boolean;
  enemies?: EnemySpec[];
}

export interface DynamicWorldOverrides {
  rotBlocks?: RotatableBlockState[];
  transBlocks?: TranslatableBlockSpec[];
  scaleBlocks?: ScalableBlockSpec[];
  timeSeconds?: number;
}

export function roomToPhysicsWorld(
  room: RoomDefinition,
  overrides?: DynamicWorldOverrides
): PhysicsWorld {
  const curveSegments = (room.curves ?? []).flatMap((c) => buildCurveSegments(c));
  const rotatedRects = (overrides?.rotBlocks ?? room.rotatableBlocks ?? []).map(rotatableToRect);
  const transRects = (overrides?.transBlocks ?? room.translatableBlocks ?? []).map(translatableToRect);
  const scaleRects = (overrides?.scaleBlocks ?? room.scalableBlocks ?? []).map(scalableToRect);
  const probRects = (room.probabilisticTiles ?? []).map((t) =>
    probTileToRect(t, overrides?.timeSeconds ?? 0)
  );
  return {
    rects: [...room.platforms, ...rotatedRects, ...transRects, ...scaleRects, ...probRects],
    curveSegments,
    bounds: { width: room.width, height: room.height }
  };
}

export function roomToSymmetryFields(room: RoomDefinition): SymmetryField[] {
  return (room.symmetryAxes ?? []).map((spec) => {
    const axis: SymmetryAxis =
      spec.kind === 'vertical'
        ? { kind: 'vertical', x: spec.value }
        : { kind: 'horizontal', y: spec.value };
    return { id: spec.id, axis, range: spec.range };
  });
}
