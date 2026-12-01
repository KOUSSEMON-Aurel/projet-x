import { reflectPoint } from '../math/symmetry';
import { getSegmentYAtX, rectsOverlap } from '../physics/geometry';
import { PLAYER_CONSTANTS } from '../physics/PlayerController';
import {
  roomToPhysicsWorld,
  roomToSymmetryFields,
  type RoomDefinition
} from './RoomSchema';

export interface RoomValidationResult {
  valid: boolean;
  errors: string[];
}

function isPointBlocked(x: number, y: number, room: RoomDefinition): boolean {
  const halfW = PLAYER_CONSTANTS.width / 2;
  const halfH = PLAYER_CONSTANTS.height / 2;
  if (x - halfW < 0 || x + halfW > room.width || y - halfH < 0 || y + halfH > room.height) {
    return true;
  }
  return room.platforms.some((p) =>
    rectsOverlap(x - halfW, y - halfH, PLAYER_CONSTANTS.width, PLAYER_CONSTANTS.height, p.x, p.y, p.width, p.height)
  );
}

function hasSupportBelow(x: number, y: number, room: RoomDefinition, extraRects: { x: number; y: number; width: number; height: number; kind?: string }[] = []): boolean {
  const bottom = y + PLAYER_CONSTANTS.height / 2;
  const halfW = PLAYER_CONSTANTS.width / 2;

  for (const p of [...room.platforms, ...extraRects]) {
    if ((p.kind ?? 'solid') !== 'solid') continue;
    if (x + halfW > p.x && x - halfW < p.x + p.width) {
      if (p.y >= bottom - 2 && p.y <= bottom + 18) {
        return true;
      }
    }
  }

  const world = roomToPhysicsWorld(room);
  for (const seg of world.curveSegments) {
    const sy = getSegmentYAtX(seg, x);
    if (sy !== null && sy >= bottom - 4 && sy <= bottom + 18) {
      return true;
    }
  }

  return false;
}

/**
 * Validates room geometry, exit links, required abilities, and reachability
 * from spawn to exit (anti-softlock check).
 */
export function validateRoom(room: RoomDefinition, allRoomIds: Set<string>): RoomValidationResult {
  const errors: string[] = [];

  if (room.width < 320 || room.height < 240) {
    errors.push(`Room "${room.id}" dimensions too small (${room.width}x${room.height}).`);
  }

  if (isPointBlocked(room.spawn.x, room.spawn.y, room)) {
    errors.push(`Room "${room.id}" spawn (${room.spawn.x}, ${room.spawn.y}) is blocked or out of bounds.`);
  }

  if (!allRoomIds.has(room.exit.targetRoomId)) {
    errors.push(`Room "${room.id}" exit target "${room.exit.targetRoomId}" does not exist.`);
  }
  for (const p of room.extraPortals ?? []) {
    if (!allRoomIds.has(p.targetRoomId)) {
      errors.push(`Room "${room.id}" extraPortal target "${p.targetRoomId}" does not exist.`);
    }
    if (p.x < 0 || p.y < 0 || p.x + p.width > room.width || p.y + p.height > room.height) {
      errors.push(`Room "${room.id}" extraPortal to "${p.targetRoomId}" is out of bounds.`);
    }
  }
  for (const s of room.steles ?? []) {
    if (isPointBlocked(s.x, s.y, room)) {
      errors.push(`Room "${room.id}" stele "${s.id}" at (${s.x}, ${s.y}) is blocked or out of bounds.`);
    }
  }
  for (const a of room.altars ?? []) {
    if (isPointBlocked(a.x, a.y, room)) {
      errors.push(`Room "${room.id}" altar "${a.id}" at (${a.x}, ${a.y}) is blocked or out of bounds.`);
    }
  }

  const exitCenterX = room.exit.x + room.exit.width / 2;
  const exitCenterY = room.exit.y + room.exit.height / 2;
  if (
    room.exit.x < 0 ||
    room.exit.y < 0 ||
    room.exit.x + room.exit.width > room.width ||
    room.exit.y + room.exit.height > room.height
  ) {
    errors.push(`Room "${room.id}" exit is out of bounds.`);
  }

  if (room.requiredAbility === 'symmetry' && (room.symmetryAxes?.length ?? 0) === 0) {
    errors.push(`Room "${room.id}" requires "symmetry" but defines no symmetryAxes.`);
  }
  if (room.requiredAbility === 'rotation' && (room.rotatableBlocks?.length ?? 0) === 0) {
    errors.push(`Room "${room.id}" requires "rotation" but defines no rotatableBlocks.`);
  }
  if (room.requiredAbility === 'translation' && (room.translatableBlocks?.length ?? 0) === 0) {
    errors.push(`Room "${room.id}" requires "translation" but defines no translatableBlocks.`);
  }
  if (room.requiredAbility === 'scale' && (room.scalableBlocks?.length ?? 0) === 0) {
    errors.push(`Room "${room.id}" requires "scale" but defines no scalableBlocks.`);
  }
  if (room.requiredAbility === 'probability' && (room.probabilisticTiles?.length ?? 0) === 0) {
    errors.push(`Room "${room.id}" requires "probability" but defines no probabilisticTiles.`);
  }

  if (errors.length > 0) {
    return { valid: false, errors };
  }

  // Coarse grid BFS reachability check (16px step)
  const activatedScale = (room.scalableBlocks ?? []).map((b) => ({ ...b, scale: 2 as const }));
  const activatedTrans = (room.translatableBlocks ?? []).map((b) => ({
    ...b,
    currentStep: Math.min(1, b.maxSteps)
  }));
  const activatedRot = (room.rotatableBlocks ?? []).map((b) => ({
    ...b,
    quarterTurns: 1 as const
  }));
  const world = roomToPhysicsWorld(room, {
    rotBlocks: activatedRot,
    transBlocks: activatedTrans,
    scaleBlocks: activatedScale,
    timeSeconds: 0.1
  });
  const hasDynamicBlocks =
    (room.rotatableBlocks?.length ?? 0) > 0 ||
    (room.translatableBlocks?.length ?? 0) > 0 ||
    (room.scalableBlocks?.length ?? 0) > 0 ||
    (room.probabilisticTiles?.length ?? 0) > 0;
  const step = 16;
  const cols = Math.floor(room.width / step);
  const rows = Math.floor(room.height / step);
  const toCell = (x: number, y: number): [number, number] => [
    Math.max(0, Math.min(cols - 1, Math.floor(x / step))),
    Math.max(0, Math.min(rows - 1, Math.floor(y / step)))
  ];
  const cellCenter = (cx: number, cy: number): [number, number] => [cx * step + step / 2, cy * step + step / 2];
  const key = (cx: number, cy: number): string => `${cx},${cy}`;

  const fields = roomToSymmetryFields(room);
  const startCell = toCell(room.spawn.x, room.spawn.y);
  const visited = new Set<string>([key(startCell[0], startCell[1])]);
  const queue: Array<[number, number]> = [startCell];
  let reachedExit = false;

  while (queue.length > 0) {
    const [cx, cy] = queue.shift()!;
    const [wx, wy] = cellCenter(cx, cy);

    if (
      rectsOverlap(
        wx - PLAYER_CONSTANTS.width / 2,
        wy - PLAYER_CONSTANTS.height / 2,
        PLAYER_CONSTANTS.width,
        PLAYER_CONSTANTS.height,
        room.exit.x,
        room.exit.y,
        room.exit.width,
        room.exit.height
      )
    ) {
      reachedExit = true;
      break;
    }

    const candidates: Array<[number, number]> = [];
    const grounded = hasSupportBelow(wx, wy, room, world.rects);

    // Walk / drift left & right
    candidates.push([cx - 1, cy], [cx + 1, cy]);
    // Fall down
    candidates.push([cx, cy + 1]);
    // Jump up & diagonally when grounded (max jump ~52px => 3 cells)
    if (grounded) {
      for (let dy = 1; dy <= 3; dy++) {
        candidates.push([cx, cy - dy]);
        candidates.push([cx - 1, cy - dy], [cx + 1, cy - dy]);
        candidates.push([cx - 2, cy - dy], [cx + 2, cy - dy]);
      }
    }

    // Symmetry teleports
    for (const field of fields) {
      const dist =
        field.axis.kind === 'vertical' ? Math.abs(wx - field.axis.x) : Math.abs(wy - field.axis.y);
      if (dist <= field.range) {
        const target = reflectPoint({ x: wx, y: wy }, field.axis);
        if (!isPointBlocked(target.x, target.y, room)) {
          candidates.push(toCell(target.x, target.y));
        }
      }
    }

    for (const [nx, ny] of candidates) {
      if (nx < 0 || nx >= cols || ny < 0 || ny >= rows) continue;
      const k = key(nx, ny);
      if (visited.has(k)) continue;
      const [nwx, nwy] = cellCenter(nx, ny);
      if (!isPointBlocked(nwx, nwy, room) || (hasDynamicBlocks && world.rects.every((r) => !rectsOverlap(nwx - 7, nwy - 11, 14, 22, r.x, r.y, r.width, r.height)))) {
        visited.add(k);
        queue.push([nx, ny]);
      }
    }
  }

  if (!reachedExit) {
    errors.push(
      `Room "${room.id}" exit at (${exitCenterX}, ${exitCenterY}) is not reachable from spawn (${room.spawn.x}, ${room.spawn.y}).`
    );
  }

  return { valid: errors.length === 0, errors };
}
