import type { ActiveConstruction, MathProperty } from '../combat/PropertySystem';
import type { CoreDomainId } from '../domains/DomainTypes';
import type { Vec2 } from '../math/symmetry';
import { buildCurveSegments, type CurveSpec, type RectPlatform } from '../physics/geometry';
import type { PhysicsWorld } from '../physics/PlayerController';
import type { GlyphRigSpawnSpec } from '../rig/GlyphRig';

export type ScreenEdge = 'west' | 'east' | 'north' | 'south';

/**
 * Seamless portal-free edge connection between adjacent continuous screens (6A).
 */
export interface ContinuumEdgeLink {
  edge: ScreenEdge;
  targetScreenId: string;
  /** Spawn coordinates when arriving via this edge into targetScreenId */
  targetSpawn: Vec2;
  /** Optional vertical/horizontal trigger band along the edge */
  minCoord?: number;
  maxCoord?: number;
}

/**
 * 5A / 5C — Equality-linked platform pair bound by a luminous central '=' glyph.
 * Stepping on or hitting member A immediately reacts on member B without any text!
 */
export interface EqualityMechanismSpec {
  id: string;
  /** 'inverted' behaves like a balance scale (A down => B up); 'equal' moves together */
  initialMode: 'equal' | 'inverted';
  platformA: { x: number; baseY: number; width: number; height: number };
  platformB: { x: number; baseY: number; width: number; height: number };
  /** Max vertical travel in pixels */
  travelY: number;
  /** Initial displacement (-1..+1): e.g. -1 means A is high, B is low in 'inverted' mode */
  initialOffset: number;
}

export interface EqualityMechanismState {
  spec: EqualityMechanismSpec;
  mode: 'equal' | 'inverted';
  offset: number;
  targetOffset: number;
  pulseTimer: number;
}

/**
 * Calm geometric beacon emitting a slow parryable property wave (used in alg-03 for 5C puzzle).
 */
export interface PropertyEmitterSpec {
  id: string;
  x: number;
  y: number;
  dir: 1 | -1;
  property: MathProperty;
  interval: number;
}

/**
 * 6B — Superposition Node: dashed gray silhouette when dormant; solidifies on Axiom Wave.
 */
export interface SuperpositionNode {
  id: string;
  requiredDomain: CoreDomainId;
  dormantVisual: 'dashed';
  effect: 'platform' | 'bridge' | 'curve' | 'shortcut';
  rect?: RectPlatform;
  curve?: CurveSpec;
  rewardTag?: string;
}

export interface ContinuumScreenDefinition {
  id: string;
  name: string;
  domain: CoreDomainId;
  mapPos: { gx: number; gy: number };
  width: number;
  height: number;
  defaultSpawn: Vec2;
  edges: ContinuumEdgeLink[];
  platforms: RectPlatform[];
  curves?: CurveSpec[];
  mechanisms?: EqualityMechanismSpec[];
  emitters?: PropertyEmitterSpec[];
  superpositionNodes?: SuperpositionNode[];
  enemies?: GlyphRigSpawnSpec[];
  /** Triggers 1C Combat Focus (-50% parallax dimming + reactive local grid) when enemies are alive */
  isCombatZone?: boolean;
  /** Renders the monumental 4-seal Origin Core in parallax */
  hasOriginSealCore?: boolean;
  /** Optional secret belvedere trigger zone reachable only when its SuperpositionNode awakens */
  belvedereZone?: { x: number; y: number; width: number; height: number; requiredDomain: CoreDomainId };
}

export function createMechanismStates(screen: ContinuumScreenDefinition): EqualityMechanismState[] {
  return (screen.mechanisms ?? []).map((spec) => ({
    spec,
    mode: spec.initialMode,
    offset: spec.initialOffset,
    targetOffset: spec.initialOffset,
    pulseTimer: 0
  }));
}

export function mechanismToRects(m: EqualityMechanismState): [RectPlatform, RectPlatform] {
  const dyA = m.offset * m.spec.travelY;
  const dyB = (m.mode === 'inverted' ? -m.offset : m.offset) * m.spec.travelY;
  return [
    {
      id: `${m.spec.id}-a`,
      x: m.spec.platformA.x,
      y: m.spec.platformA.baseY + dyA,
      width: m.spec.platformA.width,
      height: m.spec.platformA.height,
      kind: 'solid'
    },
    {
      id: `${m.spec.id}-b`,
      x: m.spec.platformB.x,
      y: m.spec.platformB.baseY + dyB,
      width: m.spec.platformB.width,
      height: m.spec.platformB.height,
      kind: 'solid'
    }
  ];
}

export function stepMechanismStates(
  mechanisms: EqualityMechanismState[],
  playerX: number,
  playerBottomY: number,
  playerGrounded: boolean,
  dt: number
): { mechanisms: EqualityMechanismState[]; movedSignificantly: boolean } {
  const safeDt = Math.min(Math.max(dt, 0), 0.05);
  let movedSignificantly = false;

  const next = mechanisms.map((m) => {
    const [rA, rB] = mechanismToRects(m);
    let targetOffset = m.targetOffset;
    let pulseTimer = Math.max(0, m.pulseTimer - safeDt);

    const onA =
      playerGrounded &&
      playerX >= rA.x - 4 &&
      playerX <= rA.x + rA.width + 4 &&
      Math.abs(playerBottomY - rA.y) <= 8;
    const onB =
      playerGrounded &&
      playerX >= rB.x - 4 &&
      playerX <= rB.x + rB.width + 4 &&
      Math.abs(playerBottomY - rB.y) <= 8;

    if (onA) {
      // Standing on platform A presses A downward (+1), lifting B upward in inverted mode!
      if (targetOffset < 0.95) {
        targetOffset = 1;
        pulseTimer = 0.35;
        movedSignificantly = true;
      }
    } else if (onB && m.mode === 'inverted') {
      if (targetOffset > -0.95) {
        targetOffset = -1;
        pulseTimer = 0.35;
        movedSignificantly = true;
      }
    }

    const offset = m.offset + (targetOffset - m.offset) * Math.min(1, safeDt * 3.2);
    return { ...m, offset, targetOffset, pulseTimer };
  });

  return { mechanisms: next, movedSignificantly };
}

/**
 * Applies a martial strike or 3C Impulse on an equality mechanism (5A / 5C).
 */
export function interactWithMechanism(
  m: EqualityMechanismState,
  action: 'strike' | 'invert' | 'balance'
): EqualityMechanismState {
  if (action === 'invert') {
    const nextMode = m.mode === 'inverted' ? 'equal' : 'inverted';
    return {
      ...m,
      mode: nextMode,
      targetOffset: nextMode === 'equal' ? 0 : -m.targetOffset,
      pulseTimer: 0.5
    };
  }
  if (action === 'balance') {
    return {
      ...m,
      targetOffset: 0,
      pulseTimer: 0.5
    };
  }
  // Martial strike toggles offset cleanly
  const nextTarget = m.targetOffset >= 0 ? -1 : 1;
  return {
    ...m,
    targetOffset: nextTarget,
    pulseTimer: 0.45
  };
}

/**
 * Builds the PhysicsWorld for a continuous screen, activating SuperpositionNodes only for awakenedDomains.
 */
export function continuumScreenToPhysicsWorld(
  screen: ContinuumScreenDefinition,
  awakenedDomains: ReadonlySet<string>,
  mechanisms: EqualityMechanismState[] = createMechanismStates(screen),
  constructions: ActiveConstruction[] = []
): PhysicsWorld {
  const rects: RectPlatform[] = [...screen.platforms];
  const curveSpecs: CurveSpec[] = [...(screen.curves ?? [])];

  for (const m of mechanisms) {
    const [rA, rB] = mechanismToRects(m);
    rects.push(rA, rB);
  }

  for (const node of screen.superpositionNodes ?? []) {
    if (!awakenedDomains.has(node.requiredDomain)) continue;
    if (node.rect) rects.push(node.rect);
    if (node.curve) curveSpecs.push(node.curve);
  }

  for (const c of constructions) {
    if (c.kind === 'equality-link' || c.kind === 'echo-step') {
      rects.push({
        id: c.id,
        x: c.x - c.width / 2,
        y: c.y - c.height / 2,
        width: c.width,
        height: c.height,
        kind: 'solid'
      });
    }
  }

  return {
    rects,
    curveSegments: curveSpecs.flatMap((c) => buildCurveSegments(c)),
    bounds: { width: screen.width, height: screen.height }
  };
}
