import { describe, expect, it } from 'vitest';
import { rotatableToRect, tryRotateNearest } from '../src/core/abilities/rotation';
import { applyPlayerSlash, createEnemyState, stepEnemy } from '../src/core/entities/Enemy';
import { createPlayerState } from '../src/core/physics/PlayerController';
import { createDefaultSave, parseSave, serializeSave } from '../src/core/save/SaveData';

describe('Phase 2 core systems', () => {
  it('rotates the nearest block by 90 degrees and swaps dimensions', () => {
    const block = { id: 'b1', cx: 100, cy: 100, width: 20, height: 80, quarterTurns: 0 as const, range: 120 };
    const res = tryRotateNearest({ x: 90, y: 100 }, [block]);
    expect(res.rotatedId).toBe('b1');
    expect(res.blocks[0].quarterTurns).toBe(1);
    const rect = rotatableToRect(res.blocks[0]);
    expect(rect.width).toBe(80);
    expect(rect.height).toBe(20);
  });

  it('moves mirror enemy symmetrically relative to player', () => {
    const player = createPlayerState(100, 200);
    let enemy = createEnemyState({
      id: 'm1',
      kind: 'mirror',
      x: 400,
      y: 200,
      mirrorAxisX: 300,
      patrolMinX: 250,
      patrolMaxX: 550
    });
    for (let i = 0; i < 30; i++) {
      enemy = stepEnemy(enemy, player, 0.016);
    }
    // 2 * 300 - 100 = 500
    expect(enemy.x).toBeGreaterThan(480);
  });

  it('damages enemies with player slash', () => {
    const player = createPlayerState(100, 200);
    const enemy = createEnemyState({ id: 's1', kind: 'sentinel', x: 118, y: 200 });
    const res = applyPlayerSlash(player, [enemy]);
    expect(res.hitCount).toBe(1);
    expect(res.enemies[0].hp).toBe(1);
  });

  it('serializes and parses SaveData safely', () => {
    const def = createDefaultSave('room-02-mirror-gap');
    const raw = serializeSave(def);
    expect(parseSave(raw)).toEqual(def);
    expect(parseSave('not-json')).toBeNull();
  });
});
