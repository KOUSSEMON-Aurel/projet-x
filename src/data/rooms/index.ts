import type { RoomDefinition } from '../../core/rooms/RoomSchema';
import endRevelation from './end-revelation.json';
import hubOrigin from './hub-origin.json';
import room01 from './room-01-origin.json';
import room02 from './room-02-mirror-gap.json';
import room03 from './room-03-parabola.json';
import room04 from './room-04-horizontal-flip.json';
import room05 from './room-05-rotation.json';
import room06 from './room-06-boss-mirror.json';

// Vitrine Zone 1 active (les zones 2-4 JSON restent sur disque pour le Jalon D).
export const ROOMS: RoomDefinition[] = [
  hubOrigin as RoomDefinition,
  room01 as RoomDefinition,
  room02 as RoomDefinition,
  room03 as RoomDefinition,
  room04 as RoomDefinition,
  room05 as RoomDefinition,
  room06 as RoomDefinition,
  endRevelation as RoomDefinition
];

export function getRoomById(id: string): RoomDefinition {
  const found = ROOMS.find((r) => r.id === id);
  if (!found) {
    throw new Error(`Unknown room id: ${id}`);
  }
  return found;
}
