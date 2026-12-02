import { getSegmentYAtX, rectsOverlap, type RectPlatform } from '../physics/geometry';
import { PLAYER_CONSTANTS } from '../physics/PlayerController';
import {
  continuumScreenToPhysicsWorld,
  createMechanismStates,
  interactWithMechanism,
  type ContinuumEdgeLink,
  type ContinuumScreenDefinition
} from './ContinuumSchema';

export interface ContinuumValidationResult {
  valid: boolean;
  errors: string[];
}

function isRectBlocked(x: number, y: number, rects: RectPlatform[], width: number, height: number): boolean {
  const halfW = PLAYER_CONSTANTS.width / 2;
  const halfH = PLAYER_CONSTANTS.height / 2;
  if (x - halfW < 0 || x + halfW > width || y - halfH < 0 || y + halfH > height) {
    return true;
  }
  return rects.some((p) =>
    rectsOverlap(x - halfW, y - halfH, PLAYER_CONSTANTS.width, PLAYER_CONSTANTS.height, p.x, p.y, p.width, p.height)
  );
}

function hasSupport(
  x: number,
  y: number,
  worldRects: RectPlatform[],
  curveSegments: ReturnType<typeof continuumScreenToPhysicsWorld>['curveSegments']
): boolean {
  const bottom = y + PLAYER_CONSTANTS.height / 2;
  const halfW = PLAYER_CONSTANTS.width / 2;

  for (const p of worldRects) {
    if ((p.kind ?? 'solid') !== 'solid') continue;
    if (x + halfW > p.x && x - halfW < p.x + p.width) {
      if (p.y >= bottom - 2 && p.y <= bottom + 18) return true;
    }
  }
  for (const seg of curveSegments) {
    const sy = getSegmentYAtX(seg, x);
    if (sy !== null && sy >= bottom - 4 && sy <= bottom + 18) return true;
  }
  return false;
}

function edgeTargetBox(edge: ContinuumEdgeLink, screen: ContinuumScreenDefinition): RectPlatform {
  if (edge.edge === 'west') {
    const y0 = edge.minCoord ?? 0;
    const y1 = edge.maxCoord ?? screen.height;
    return { id: 'e-w', x: 0, y: y0, width: 24, height: Math.max(24, y1 - y0), kind: 'solid' };
  }
  if (edge.edge === 'east') {
    const y0 = edge.minCoord ?? 0;
    const y1 = edge.maxCoord ?? screen.height;
    return { id: 'e-e', x: screen.width - 24, y: y0, width: 24, height: Math.max(24, y1 - y0), kind: 'solid' };
  }
  if (edge.edge === 'north') {
    const x0 = edge.minCoord ?? 0;
    const x1 = edge.maxCoord ?? screen.width;
    return { id: 'e-n', x: x0, y: 0, width: Math.max(24, x1 - x0), height: 24, kind: 'solid' };
  }
  const x0 = edge.minCoord ?? 0;
  const x1 = edge.maxCoord ?? screen.width;
  return { id: 'e-s', x: x0, y: screen.height - 24, width: Math.max(24, x1 - x0), height: 24, kind: 'solid' };
}

function runReachabilityBfs(
  screen: ContinuumScreenDefinition,
  awakenedDomains: ReadonlySet<string>,
  targetBox: { x: number; y: number; width: number; height: number },
  activateMechanisms = true
): boolean {
  const mechs = createMechanismStates(screen).map((m) =>
    activateMechanisms ? interactWithMechanism(m, 'balance') : m
  );
  const world = continuumScreenToPhysicsWorld(screen, awakenedDomains, mechs);

  const step = 16;
  const cols = Math.floor(screen.width / step);
  const rows = Math.floor(screen.height / step);
  const toCell = (x: number, y: number): [number, number] => [
    Math.max(0, Math.min(cols - 1, Math.floor(x / step))),
    Math.max(0, Math.min(rows - 1, Math.floor(y / step)))
  ];
  const cellCenter = (cx: number, cy: number): [number, number] => [
    cx * step + step / 2,
    cy * step + step / 2
  ];
  const key = (cx: number, cy: number): string => `${cx},${cy}`;

  const start = toCell(screen.defaultSpawn.x, screen.defaultSpawn.y);
  const visited = new Set<string>([key(start[0], start[1])]);
  const queue: Array<[number, number]> = [start];

  while (queue.length > 0) {
    const [cx, cy] = queue.shift()!;
    const [wx, wy] = cellCenter(cx, cy);

    if (
      rectsOverlap(
        wx - PLAYER_CONSTANTS.width / 2,
        wy - PLAYER_CONSTANTS.height / 2,
        PLAYER_CONSTANTS.width,
        PLAYER_CONSTANTS.height,
        targetBox.x,
        targetBox.y,
        targetBox.width,
        targetBox.height
      )
    ) {
      return true;
    }

    const grounded = hasSupport(wx, wy, world.rects, world.curveSegments);
    const candidates: Array<[number, number]> = [
      [cx - 1, cy],
      [cx + 1, cy],
      [cx, cy + 1]
    ];

    // Jump + dash envelope (jump height ~56px => 3-4 cells, horizontal jump+dash => 5 cells)
    if (grounded) {
      for (let dy = 1; dy <= 4; dy++) {
        for (let dx = -3; dx <= 3; dx++) {
          candidates.push([cx + dx, cy - dy]);
        }
      }
      candidates.push([cx - 4, cy], [cx + 4, cy]);
    }

    for (const [nx, ny] of candidates) {
      if (nx < 0 || nx >= cols || ny < 0 || ny >= rows) continue;
      const k = key(nx, ny);
      if (visited.has(k)) continue;
      const [nwx, nwy] = cellCenter(nx, ny);
      if (!isRectBlocked(nwx, nwy, world.rects, screen.width, screen.height)) {
        visited.add(k);
        queue.push([nx, ny]);
      }
    }
  }

  return false;
}

/**
 * Validates the V2 Continuous World against TWO strict anti-softlock invariants:
 * 1. Voie Libre Invariant: every screen's edges are reachable with awakenedDomains = empty.
 * 2. Superposition Invariant: awakening a domain's SuperpositionNodes unlocks its secret belvedere cleanly
 *    (and that secret belvedere is NOT prematurely reachable while dormant!).
 */
export function validateContinuum(screens: ContinuumScreenDefinition[]): ContinuumValidationResult {
  const errors: string[] = [];
  const byId = new Map(screens.map((s) => [s.id, s]));
  const mapCoords = new Set<string>();
  const emptyDomains = new Set<string>();

  for (const screen of screens) {
    if (screen.width < 480 || screen.height < 270) {
      errors.push(`Screen "${screen.id}" too small (${screen.width}x${screen.height}).`);
    }

    const posKey = `${screen.mapPos.gx},${screen.mapPos.gy}`;
    if (mapCoords.has(posKey)) {
      errors.push(`Screen "${screen.id}" duplicates mapPos (${posKey}).`);
    }
    mapCoords.add(posKey);

    const baseWorld = continuumScreenToPhysicsWorld(screen, emptyDomains);
    if (
      isRectBlocked(
        screen.defaultSpawn.x,
        screen.defaultSpawn.y,
        baseWorld.rects,
        screen.width,
        screen.height
      )
    ) {
      errors.push(`Screen "${screen.id}" defaultSpawn is blocked or out of bounds.`);
    }

    // Check edge links & reciprocity
    for (const edge of screen.edges) {
      const target = byId.get(edge.targetScreenId);
      if (!target) {
        errors.push(`Screen "${screen.id}" edge "${edge.edge}" points to missing "${edge.targetScreenId}".`);
        continue;
      }
      const opposite =
        edge.edge === 'west'
          ? 'east'
          : edge.edge === 'east'
            ? 'west'
            : edge.edge === 'north'
              ? 'south'
              : 'north';
      if (!target.edges.some((e) => e.edge === opposite && e.targetScreenId === screen.id)) {
        errors.push(`Screen "${screen.id}" -> "${target.id}" lacks reciprocal "${opposite}" edge.`);
      }

      // Invariant 1 — Voie Libre (awakenedDomains = empty)
      const reached = runReachabilityBfs(screen, emptyDomains, edgeTargetBox(edge, screen), true);
      if (!reached) {
        errors.push(
          `Voie Libre violation in "${screen.id}": edge "${edge.edge}" to "${edge.targetScreenId}" is unreachable with awakenedDomains=empty.`
        );
      }
    }

    // Invariant 2 — Superposition Nodes
    if (screen.belvedereZone) {
      const bz = screen.belvedereZone;
      const reachedDormant = runReachabilityBfs(screen, emptyDomains, bz, true);
      if (reachedDormant) {
        errors.push(
          `Superposition violation in "${screen.id}": belvedereZone should NOT be reachable while "${bz.requiredDomain}" is dormant.`
        );
      }
      const awakened = new Set<string>([bz.requiredDomain]);
      const reachedAwakened = runReachabilityBfs(screen, awakened, bz, true);
      if (!reachedAwakened) {
        errors.push(
          `Superposition violation in "${screen.id}": belvedereZone is unreachable even after awakening "${bz.requiredDomain}".`
        );
      }
    }
  }

  return { valid: errors.length === 0, errors };
}
