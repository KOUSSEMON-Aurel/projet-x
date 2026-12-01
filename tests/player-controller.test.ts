import { describe, expect, it } from 'vitest';
import { createEmptyInput } from '../src/core/input/InputState';
import { buildCurveSegments } from '../src/core/physics/geometry';
import { createPlayerState, stepPlayer, type PhysicsWorld } from '../src/core/physics/PlayerController';

function makeFlatWorld(): PhysicsWorld {
  return {
    rects: [
      { id: 'ground', x: 0, y: 200, width: 480, height: 40, kind: 'solid' },
      { id: 'hazard', x: 360, y: 192, width: 40, height: 8, kind: 'hazard' }
    ],
    curveSegments: [],
    bounds: { width: 480, height: 270 }
  };
}

describe('PlayerController', () => {
  it('supports coyote time shortly after leaving a ledge', () => {
    const world = makeFlatWorld();
    let state = createPlayerState(100, 189);
    state.grounded = true;
    state.coyoteTimer = 0.11;

    // Step 1 frame in mid-air (grounded becomes false, coyoteTimer ticks down)
    state.grounded = false;
    state = stepPlayer(state, createEmptyInput(), world, 0.016);
    expect(state.coyoteTimer).toBeGreaterThan(0);

    // Jump while coyoteTimer > 0
    const jumpInput = { ...createEmptyInput(), jumpHeld: true, jumpJustPressed: true };
    state = stepPlayer(state, jumpInput, world, 0.016);
    expect(state.vy).toBeLessThan(0);
  });

  it('supports jump buffering before landing', () => {
    const world = makeFlatWorld();
    let state = createPlayerState(100, 182);
    state.vy = 120;

    // Press jump slightly before touching ground
    state = stepPlayer(state, { ...createEmptyInput(), jumpHeld: true, jumpJustPressed: true }, world, 0.016);
    expect(state.jumpBufferTimer).toBeGreaterThan(0);

    // Next frames land and should auto-jump
    for (let i = 0; i < 6; i++) {
      state = stepPlayer(state, { ...createEmptyInput(), jumpHeld: true }, world, 0.016);
      if (state.vy < 0) break;
    }
    expect(state.vy).toBeLessThan(0);
  });

  it('lands and walks smoothly on a parabolic curve', () => {
    const world: PhysicsWorld = {
      rects: [],
      curveSegments: buildCurveSegments({
        id: 'parabola',
        kind: 'parabola',
        xStart: 50,
        xEnd: 250,
        yBase: 200,
        amplitude: 50,
        steps: 20
      }),
      bounds: { width: 480, height: 270 }
    };

    let state = createPlayerState(150, 130);
    for (let i = 0; i < 30; i++) {
      state = stepPlayer(state, createEmptyInput(), world, 0.016);
    }
    expect(state.grounded).toBe(true);
    expect(state.onCurve).toBe(true);
    // At x=150 (peak of parabola), yBase - amplitude = 150, center = 150 - height/2 = 139
    expect(state.y).toBeCloseTo(139, 0);

    // Walk right along the curve and stay grounded
    for (let i = 0; i < 15; i++) {
      state = stepPlayer(state, { ...createEmptyInput(), right: true }, world, 0.016);
    }
    expect(state.x).toBeGreaterThan(150);
    expect(state.grounded).toBe(true);
  });

  it('damages player and respawns at lastSafePos when touching a hazard, or kills at 0 HP', () => {
    const world = makeFlatWorld();
    let state = createPlayerState(100, 189);
    state.lastSafePos = { x: 100, y: 189 };
    state = { ...state, x: 375, y: 185 };
    state = stepPlayer(state, createEmptyInput(), world, 0.016);
    expect(state.hp).toBe(4);
    expect(state.alive).toBe(true);
    expect(state.x).toBe(100);
    expect(state.y).toBe(189);

    let fatal = createPlayerState(375, 185);
    fatal.hp = 1;
    fatal = stepPlayer(fatal, createEmptyInput(), world, 0.016);
    expect(fatal.hp).toBe(0);
    expect(fatal.alive).toBe(false);
  });
});
