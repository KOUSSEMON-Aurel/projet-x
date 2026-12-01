import { describe, expect, it } from 'vitest';
import { executePowerTarget, findBestPowerTarget } from '../src/core/abilities/contextualPower';
import { applyPlayerSlash, createEnemyState } from '../src/core/entities/Enemy';
import { createEmptyInput } from '../src/core/input/InputState';
import {
  createPlayerState,
  damagePlayer,
  PLAYER_CONSTANTS,
  stepPlayer,
  type PhysicsWorld
} from '../src/core/physics/PlayerController';
import { createDefaultSave, parseSave } from '../src/core/save/SaveData';

describe('Jalon A — Gameplay, Combat, Contextual Power & Save v2', () => {
  it('performs horizontal dash with zero gravity, i-frames, and cooldown', () => {
    const world: PhysicsWorld = {
      rects: [{ id: 'floor', x: 0, y: 230, width: 480, height: 40, kind: 'solid' }],
      curveSegments: [],
      bounds: { width: 480, height: 270 }
    };
    let state = createPlayerState(100, 160);
    state = stepPlayer(state, { ...createEmptyInput(), dashJustPressed: true }, world, 0.016);

    expect(state.dashTimer).toBeGreaterThan(0);
    expect(state.dashCooldown).toBeGreaterThan(0);
    expect(state.vx).toBe(PLAYER_CONSTANTS.dashSpeed);
    expect(state.vy).toBe(0);

    // Invulnerable while dashing
    const damagedDuringDash = damagePlayer(state, 1, 120);
    expect(damagedDuringDash.hp).toBe(state.hp);
  });

  it('supports wall-slide and wall-jump off vertical walls', () => {
    const world: PhysicsWorld = {
      rects: [{ id: 'wall', x: 180, y: 40, width: 24, height: 200, kind: 'solid' }],
      curveSegments: [],
      bounds: { width: 480, height: 270 }
    };
    let state = createPlayerState(172, 120);
    state.vy = 180;

    // Push right into wall while falling
    for (let i = 0; i < 4; i++) {
      state = stepPlayer(state, { ...createEmptyInput(), right: true }, world, 0.016);
    }
    expect(state.wallDir).toBe(1);
    expect(state.wallSlide).toBe(true);
    expect(state.vy).toBeLessThanOrEqual(PLAYER_CONSTANTS.wallSlideMaxFall);

    // Wall jump left away from wall
    state = stepPlayer(
      state,
      { ...createEmptyInput(), right: true, jumpHeld: true, jumpJustPressed: true },
      world,
      0.016
    );
    expect(state.vy).toBeLessThan(0);
    expect(state.vx).toBeLessThan(0);
    expect(state.facing).toBe(-1);
  });

  it('applies HP damage, invuln frames, knockback, and death at 0 HP', () => {
    let state = createPlayerState(100, 200);
    state = damagePlayer(state, 1, 130);
    expect(state.hp).toBe(4);
    expect(state.invulnTimer).toBeGreaterThan(0);
    expect(state.vx).toBeLessThan(0);

    // Second hit during i-frames is ignored
    const ignored = damagePlayer(state, 1, 130);
    expect(ignored.hp).toBe(4);

    // Fatal damage kills at 0 HP
    state = { ...state, hp: 1, invulnTimer: 0 };
    state = damagePlayer(state, 1, 130);
    expect(state.hp).toBe(0);
    expect(state.alive).toBe(false);
  });

  it('supports 4-directional slash and downward pogo bounce', () => {
    const airPlayer = createPlayerState(100, 160);
    const enemyBelow = createEnemyState({ id: 'e-below', kind: 'sentinel', x: 100, y: 184 });
    const downRes = applyPlayerSlash(airPlayer, [enemyBelow], 'down');
    expect(downRes.hitCount).toBe(1);
    expect(downRes.pogoBounce).toBe(true);
    expect(downRes.enemies[0].hitFlashTimer).toBeGreaterThan(0);

    const enemyAbove = createEnemyState({ id: 'e-above', kind: 'sentinel', x: 100, y: 136 });
    const upRes = applyPlayerSlash(airPlayer, [enemyAbove], 'up');
    expect(upRes.hitCount).toBe(1);
    expect(upRes.pogoBounce).toBe(false);
  });

  it('resolves contextual power target: locked when missing ability, unlocked nearest otherwise', () => {
    const world: PhysicsWorld = {
      rects: [],
      curveSegments: [],
      bounds: { width: 640, height: 270 }
    };
    const player = createPlayerState(180, 200);
    const ctx = {
      fields: [{ id: 'axis-1', axis: { kind: 'vertical' as const, x: 240 }, range: 200 }],
      rotBlocks: [
        { id: 'rot-1', cx: 200, cy: 200, width: 20, height: 80, quarterTurns: 0 as const, range: 100 }
      ],
      transBlocks: [],
      scaleBlocks: []
    };

    const lockedTarget = findBestPowerTarget(player, [], ctx, world);
    expect(lockedTarget?.kind).toBe('locked');

    const rotTarget = findBestPowerTarget(player, ['symmetry', 'rotation'], ctx, world);
    expect(rotTarget?.kind).toBe('rotation');

    const executed = executePowerTarget(player, rotTarget, ctx);
    expect(executed.executedKind).toBe('rotation');
    expect(executed.ctx.rotBlocks[0].quarterTurns).toBe(1);
  });

  it('starts SaveData v2 with zero unlocked abilities and rejects v1 saves', () => {
    const fresh = createDefaultSave();
    expect(fresh.version).toBe(2);
    expect(fresh.unlockedAbilities).toEqual([]);
    expect(fresh.checkpointRoomId).toBe('hub-origin');

    const v1Save = JSON.stringify({
      version: 1,
      currentRoomId: 'hub-origin',
      unlockedAbilities: ['symmetry'],
      discoveredJournal: [],
      defeatedBosses: [],
      deaths: 0
    });
    expect(parseSave(v1Save)).toBeNull();
  });
});
