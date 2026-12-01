import type { RoomDefinition } from '../../core/rooms/RoomSchema';
import endRevelation from './end-revelation.json';
import func01 from './func-01-scale.json';
import func02 from './func-02-boss-graph.json';
import hubOrigin from './hub-origin.json';
import prob01 from './prob-01-tiles.json';
import prob02 from './prob-02-boss-croupier.json';
import room01 from './room-01-origin.json';
import room02 from './room-02-mirror-gap.json';
import room03 from './room-03-parabola.json';
import room04 from './room-04-horizontal-flip.json';
import room05 from './room-05-rotation.json';
import room06 from './room-06-boss-mirror.json';
import seq01 from './seq-01-fibonacci.json';
import seq02 from './seq-02-boss-sequence.json';

export const ROOMS: RoomDefinition[] = [
  hubOrigin as RoomDefinition,
  room01 as RoomDefinition,
  room02 as RoomDefinition,
  room03 as RoomDefinition,
  room04 as RoomDefinition,
  room05 as RoomDefinition,
  room06 as RoomDefinition,
  seq01 as RoomDefinition,
  seq02 as RoomDefinition,
  prob01 as RoomDefinition,
  prob02 as RoomDefinition,
  func01 as RoomDefinition,
  func02 as RoomDefinition,
  endRevelation as RoomDefinition
];

export function getRoomById(id: string): RoomDefinition {
  const found = ROOMS.find((r) => r.id === id);
  if (!found) {
    throw new Error(`Unknown room id: ${id}`);
  }
  return found;
}
