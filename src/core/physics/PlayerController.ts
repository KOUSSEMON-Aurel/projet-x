import type { ActionInput } from '../input/InputState';
import type { Vec2 } from '../math/symmetry';
import { getSegmentYAtX, rectsOverlap, type CurveSegment, type RectPlatform } from './geometry';

export interface PlayerState {
  /** Center X */
  x: number;
  /** Center Y */
  y: number;
  vx: number;
  vy: number;
  width: number;
  height: number;
  grounded: boolean;
  facing: 1 | -1;
  coyoteTimer: number;
  jumpBufferTimer: number;
  onCurve: boolean;
  alive: boolean;
  hp: number;
  maxHp: number;
  axiom: number;
  maxAxiom: number;
  attackCooldown: number;
  invulnTimer: number;
  knockbackTimer: number;
  dashTimer: number;
  dashCooldown: number;
  dashDir: 1 | -1;
  wallDir: -1 | 0 | 1;
  wallSlide: boolean;
  lastSafePos: Vec2;
}

export interface PhysicsWorld {
  rects: RectPlatform[];
  curveSegments: CurveSegment[];
  bounds: { width: number; height: number };
}

export const PLAYER_CONSTANTS = {
  width: 14,
  height: 22,
  moveSpeed: 162,
  groundAccel: 1550,
  airAccel: 1080,
  groundDecel: 1750,
  airDecel: 620,
  gravity: 880,
  apexGravityMult: 0.58,
  apexVyThreshold: 46,
  maxFallSpeed: 420,
  jumpVelocity: -312,
  jumpCutMultiplier: 0.5,
  coyoteTime: 0.12,
  jumpBufferTime: 0.13,
  curveSnapDistance: 8,
  maxHp: 5,
  maxAxiom: 4,
  attackCooldownTime: 0.14,
  dashSpeed: 350,
  dashDuration: 0.14,
  dashCooldown: 0.36,
  wallSlideMaxFall: 92,
  wallJumpVx: 200,
  wallJumpVy: -292,
  invulnDuration: 1.0,
  knockbackDuration: 0.16
} as const;

export function createPlayerState(x: number, y: number): PlayerState {
  return {
    x,
    y,
    vx: 0,
    vy: 0,
    width: PLAYER_CONSTANTS.width,
    height: PLAYER_CONSTANTS.height,
    grounded: false,
    facing: 1,
    coyoteTimer: 0,
    jumpBufferTimer: 0,
    onCurve: false,
    alive: true,
    hp: PLAYER_CONSTANTS.maxHp,
    maxHp: PLAYER_CONSTANTS.maxHp,
    axiom: 0,
    maxAxiom: PLAYER_CONSTANTS.maxAxiom,
    attackCooldown: 0,
    invulnTimer: 0,
    knockbackTimer: 0,
    dashTimer: 0,
    dashCooldown: 0,
    dashDir: 1,
    wallDir: 0,
    wallSlide: false,
    lastSafePos: { x, y }
  };
}

/**
 * Rewards aggressive melee hits with Axiom energy; every `maxAxiom` hits restores 1 HP if damaged.
 */
export function gainAxiomOnHit(
  state: PlayerState,
  hits: number
): { state: PlayerState; healed: boolean } {
  if (hits <= 0 || !state.alive) return { state, healed: false };
  const nextAxiom = state.axiom + hits;
  if (nextAxiom >= state.maxAxiom && state.hp < state.maxHp) {
    return {
      state: {
        ...state,
        hp: Math.min(state.maxHp, state.hp + 1),
        axiom: nextAxiom - state.maxAxiom
      },
      healed: true
    };
  }
  return {
    state: { ...state, axiom: Math.min(state.maxAxiom, nextAxiom) },
    healed: false
  };
}

/**
 * Applies damage to X, granting invulnerability frames and knockback, or marking X dead at 0 HP.
 */
export function damagePlayer(state: PlayerState, amount: number, sourceX: number): PlayerState {
  if (!state.alive || state.invulnTimer > 0 || state.dashTimer > 0) {
    return state;
  }
  const hp = Math.max(0, state.hp - amount);
  if (hp === 0) {
    return { ...state, hp: 0, alive: false };
  }
  const knockDir: 1 | -1 = state.x >= sourceX ? 1 : -1;
  return {
    ...state,
    hp,
    vx: knockDir * 160,
    vy: -170,
    grounded: false,
    onCurve: false,
    invulnTimer: PLAYER_CONSTANTS.invulnDuration,
    knockbackTimer: PLAYER_CONSTANTS.knockbackDuration
  };
}

function approach(current: number, target: number, maxDelta: number): number {
  if (current < target) {
    return Math.min(current + maxDelta, target);
  }
  if (current > target) {
    return Math.max(current - maxDelta, target);
  }
  return target;
}

/**
 * Advances the player physics deterministically by `dt` seconds.
 * Includes apex hang-time, ceiling corner correction, dash, wall-slide/wall-jump,
 * coyote time, jump buffering, variable jump height, and hazard respawn.
 */
export function stepPlayer(
  prev: PlayerState,
  input: ActionInput,
  world: PhysicsWorld,
  dt: number
): PlayerState {
  if (!prev.alive) {
    return prev;
  }

  const safeDt = Math.min(Math.max(dt, 0), 0.05);
  let {
    x,
    y,
    vx,
    vy,
    grounded,
    facing,
    coyoteTimer,
    jumpBufferTimer,
    onCurve,
    hp,
    maxHp,
    axiom,
    maxAxiom,
    attackCooldown,
    invulnTimer,
    knockbackTimer,
    dashTimer,
    dashCooldown,
    dashDir,
    wallDir,
    wallSlide,
    lastSafePos
  } = prev;
  const { width, height } = prev;
  const halfW = width / 2;
  const halfH = height / 2;

  attackCooldown = Math.max(0, attackCooldown - safeDt);
  invulnTimer = Math.max(0, invulnTimer - safeDt);
  knockbackTimer = Math.max(0, knockbackTimer - safeDt);
  dashTimer = Math.max(0, dashTimer - safeDt);
  dashCooldown = Math.max(0, dashCooldown - safeDt);

  const moveDir = (input.right ? 1 : 0) - (input.left ? 1 : 0);
  const nearApex = !grounded && Math.abs(vy) < PLAYER_CONSTANTS.apexVyThreshold;

  // 1. Start Dash
  if (input.dashJustPressed && dashCooldown <= 0 && knockbackTimer <= 0 && dashTimer <= 0) {
    dashTimer = PLAYER_CONSTANTS.dashDuration;
    dashCooldown = PLAYER_CONSTANTS.dashCooldown;
    dashDir = moveDir !== 0 ? (moveDir > 0 ? 1 : -1) : facing;
    facing = dashDir;
    vy = 0;
  }

  // 2. Horizontal velocity (with extra air control near jump apex)
  if (dashTimer > 0) {
    vx = dashDir * PLAYER_CONSTANTS.dashSpeed;
    vy = 0;
  } else if (knockbackTimer <= 0) {
    if (moveDir !== 0) {
      facing = moveDir > 0 ? 1 : -1;
      const accel = grounded
        ? PLAYER_CONSTANTS.groundAccel
        : nearApex
          ? PLAYER_CONSTANTS.airAccel * 1.2
          : PLAYER_CONSTANTS.airAccel;
      vx = approach(vx, moveDir * PLAYER_CONSTANTS.moveSpeed, accel * safeDt);
    } else {
      const decel = grounded ? PLAYER_CONSTANTS.groundDecel : PLAYER_CONSTANTS.airDecel;
      vx = approach(vx, 0, decel * safeDt);
    }
  }

  // 3. Coyote & Jump Buffer timers
  coyoteTimer = grounded ? PLAYER_CONSTANTS.coyoteTime : Math.max(0, coyoteTimer - safeDt);
  jumpBufferTimer = input.jumpJustPressed
    ? PLAYER_CONSTANTS.jumpBufferTime
    : Math.max(0, jumpBufferTimer - safeDt);

  if (jumpBufferTimer > 0 && coyoteTimer > 0) {
    vy = PLAYER_CONSTANTS.jumpVelocity;
    grounded = false;
    onCurve = false;
    coyoteTimer = 0;
    jumpBufferTimer = 0;
    dashTimer = 0;
  } else if (jumpBufferTimer > 0 && !grounded && wallDir !== 0) {
    vx = -wallDir * PLAYER_CONSTANTS.wallJumpVx;
    vy = PLAYER_CONSTANTS.wallJumpVy;
    facing = (-wallDir) as 1 | -1;
    jumpBufferTimer = 0;
    wallSlide = false;
    dashTimer = 0;
  }

  // Variable jump height when jump button is released early
  if (dashTimer <= 0 && !input.jumpHeld && vy < -40) {
    vy *= Math.pow(PLAYER_CONSTANTS.jumpCutMultiplier, safeDt * 18);
  }

  // 4. Gravity (with apex hang-time)
  if (dashTimer <= 0) {
    const grav = nearApex
      ? PLAYER_CONSTANTS.gravity * PLAYER_CONSTANTS.apexGravityMult
      : PLAYER_CONSTANTS.gravity;
    vy = Math.min(vy + grav * safeDt, PLAYER_CONSTANTS.maxFallSpeed);
  }

  const solids = world.rects.filter((r) => (r.kind ?? 'solid') === 'solid');

  // 5. Move X and resolve solid AABB collisions
  let newWallDir: -1 | 0 | 1 = 0;
  x += vx * safeDt;
  x = Math.max(halfW, Math.min(world.bounds.width - halfW, x));

  for (const r of solids) {
    if (rectsOverlap(x - halfW, y - halfH, width, height, r.x, r.y, r.width, r.height)) {
      if (vx > 0) {
        x = r.x - halfW;
        newWallDir = 1;
      } else if (vx < 0) {
        x = r.x + r.width + halfW;
        newWallDir = -1;
      }
      vx = 0;
    }
  }

  // 6. Move Y and resolve solid AABB (with 4px ceiling corner correction) + curve segments
  const prevBottom = y + halfH;
  y += vy * safeDt;
  grounded = false;
  let newOnCurve = false;

  for (const r of solids) {
    if (rectsOverlap(x - halfW, y - halfH, width, height, r.x, r.y, r.width, r.height)) {
      if (vy >= 0) {
        y = r.y - halfH;
        vy = 0;
        grounded = true;
      } else {
        // Ceiling corner correction if only grazing <= 4px of corner
        const overlapLeft = x + halfW - r.x;
        const overlapRight = r.x + r.width - (x - halfW);
        if (overlapLeft > 0 && overlapLeft <= 4) {
          x = r.x - halfW;
        } else if (overlapRight > 0 && overlapRight <= 4) {
          x = r.x + r.width + halfW;
        } else {
          y = r.y + r.height + halfH;
          vy = 0;
        }
      }
    }
  }

  // Probe wall contact in air
  if (!grounded && newWallDir === 0) {
    for (const r of solids) {
      if (rectsOverlap(x - halfW - 1, y - halfH + 2, 1, height - 4, r.x, r.y, r.width, r.height)) {
        newWallDir = -1;
        break;
      }
      if (rectsOverlap(x + halfW, y - halfH + 2, 1, height - 4, r.x, r.y, r.width, r.height)) {
        newWallDir = 1;
        break;
      }
    }
  }

  wallSlide = false;
  if (
    !grounded &&
    dashTimer <= 0 &&
    newWallDir !== 0 &&
    ((newWallDir === -1 && input.left) || (newWallDir === 1 && input.right)) &&
    vy > 0
  ) {
    wallSlide = true;
    vy = Math.min(vy, PLAYER_CONSTANTS.wallSlideMaxFall);
  }

  // Curve segment landing & slope-following
  if (vy >= 0 && dashTimer <= 0 && world.curveSegments.length > 0) {
    const newBottom = y + halfH;
    let bestSurfaceY: number | null = null;

    for (const seg of world.curveSegments) {
      const surfaceY = getSegmentYAtX(seg, x);
      if (surfaceY === null) continue;

      const crossedFromAbove = prevBottom <= surfaceY + 4 && newBottom >= surfaceY;
      const stickingOnCurve =
        onCurve && Math.abs(newBottom - surfaceY) <= PLAYER_CONSTANTS.curveSnapDistance;

      if (crossedFromAbove || stickingOnCurve) {
        if (bestSurfaceY === null || surfaceY < bestSurfaceY) {
          bestSurfaceY = surfaceY;
        }
      }
    }

    if (bestSurfaceY !== null) {
      y = bestSurfaceY - halfH;
      vy = 0;
      grounded = true;
      newOnCurve = true;
    }
  }

  if (grounded && !newOnCurve) {
    lastSafePos = { x, y };
  }

  const nextState: PlayerState = {
    x,
    y,
    vx,
    vy,
    width,
    height,
    grounded,
    facing,
    coyoteTimer,
    jumpBufferTimer,
    onCurve: newOnCurve,
    alive: true,
    hp,
    maxHp,
    axiom,
    maxAxiom,
    attackCooldown,
    invulnTimer,
    knockbackTimer,
    dashTimer,
    dashCooldown,
    dashDir,
    wallDir: grounded ? 0 : newWallDir,
    wallSlide,
    lastSafePos
  };

  // 7. Hazard & out-of-bounds check
  let hitHazardSourceX: number | null = null;
  if (y - halfH > world.bounds.height + 48) {
    hitHazardSourceX = x;
  } else {
    for (const r of world.rects) {
      if (
        r.kind === 'hazard' &&
        rectsOverlap(x - halfW + 2, y - halfH + 2, width - 4, height - 4, r.x, r.y, r.width, r.height)
      ) {
        hitHazardSourceX = r.x + r.width / 2;
        break;
      }
    }
  }

  if (hitHazardSourceX !== null) {
    const damaged = damagePlayer({ ...nextState, dashTimer: 0 }, 1, hitHazardSourceX);
    if (!damaged.alive) {
      return damaged;
    }
    return {
      ...damaged,
      x: lastSafePos.x,
      y: lastSafePos.y,
      vx: 0,
      vy: 0,
      dashTimer: 0,
      wallDir: 0,
      wallSlide: false
    };
  }

  return nextState;
}
