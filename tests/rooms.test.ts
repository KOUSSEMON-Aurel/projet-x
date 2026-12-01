import { describe, expect, it } from 'vitest';
import { validateRoom } from '../src/core/rooms/RoomValidator';
import { ROOMS } from '../src/data/rooms';

describe('Room JSON validation', () => {
  const allIds = new Set(ROOMS.map((r) => r.id));

  it('has at least 4 Phase 1 rooms', () => {
    expect(ROOMS.length).toBeGreaterThanOrEqual(4);
  });

  for (const room of ROOMS) {
    it(`validates "${room.id}" without softlocks`, () => {
      const result = validateRoom(room, allIds);
      expect(result.errors).toEqual([]);
      expect(result.valid).toBe(true);
    });
  }
});
