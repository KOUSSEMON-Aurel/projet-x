import { describe, expect, it } from 'vitest';
import { validateRoom } from '../src/core/rooms/RoomValidator';
import { ROOMS } from '../src/data/rooms';

describe('Room JSON validation', () => {
  const allIds = new Set(ROOMS.map((r) => r.id));

  it('includes all 14 interconnected V1 rooms with unique world-map coordinates', () => {
    expect(ROOMS.length).toBe(14);
    const coords = new Set(ROOMS.map((r) => `${r.mapPos?.gx},${r.mapPos?.gy}`));
    expect(coords.size).toBe(ROOMS.length);
  });

  for (const room of ROOMS) {
    it(`validates "${room.id}" without softlocks`, () => {
      const result = validateRoom(room, allIds);
      expect(result.errors).toEqual([]);
      expect(result.valid).toBe(true);
    });
  }
});
