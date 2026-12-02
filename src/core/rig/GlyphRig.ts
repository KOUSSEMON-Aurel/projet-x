import type { MathProperty } from '../combat/PropertySystem';
import type { CoreDomainId } from '../domains/DomainTypes';
import type { SlashAimDir } from '../entities/Enemy';
import { rectsOverlap } from '../physics/geometry';
import type { PlayerState } from '../physics/PlayerController';

export type RigArchetype = 'term-plus' | 'inverter-minus' | 'sovereign-equation';

export interface GlyphPart {
  id: string;
  glyph: string;
  shape:
    | 'glyph'
    | 'bar'
    | 'bracket'
    | 'diamond'
    | 'plus-blade'
    | 'minus-blade'
    | 'var-x'
    | 'var-a'
    | 'crown-apex';
  /** Current animated position relative to rig origin */
  x: number;
  y: number;
  vx: number;
  vy: number;
  /** Target rest/pose position relative to rig origin */
  targetX: number;
  targetY: number;
  stiffness: number;
  damping: number;
  scaleX: number;
  scaleY: number;
  rotation: number;
  targetRotation: number;
  radius: number;
  polarity: 1 | -1 | 0;
  detachable: boolean;
  detached: boolean;
}

export interface TelegraphShape {
  kind: 'line' | 'wave' | 'column' | 'transpose-arc';
  x0: number;
  y0: number;
  x1: number;
  y1: number;
  /** 0..1 progress across the 0.45s telegraph window */
  progress: number;
}

export interface RigProjectile {
  id: string;
  x: number;
  y: number;
  vx: number;
  vy: number;
  glyph: '+' | '−' | '=';
  property: MathProperty;
  friendly: boolean;
  radius: number;
  life: number;
}

export interface GlyphRigSpawnSpec {
  id: string;
  archetype: RigArchetype;
  x: number;
  y: number;
  patrolMinX?: number;
  patrolMaxX?: number;
}

export interface GlyphRigEntity {
  id: string;
  archetype: RigArchetype;
  domain: CoreDomainId;
  x: number;
  y: number;
  baseY: number;
  vx: number;
  vy: number;
  patrolMinX: number;
  patrolMaxX: number;
  hp: number;
  maxHp: number;
  alive: boolean;
  polarity: 1 | -1;
  absorbableProperty: MathProperty;
  parts: GlyphPart[];
  telegraph: TelegraphShape | null;
  phase: 1 | 2;
  /** Boss Equation balance tilt (-1 left heavy .. +1 right heavy) */
  balanceTilt: number;
  /** Boss Phase 2 transposition progress (0..1) */
  transposeProgress: number;
  transposeCount: number;
  aiState: 'idle' | 'telegraph' | 'attack' | 'recover' | 'transpose' | 'staggered';
  aiTimer: number;
  flashTimer: number;
  invulnTimer: number;
  justEmittedAudioPulse: boolean;
  justBrokePhase: boolean;
  justDefeated: boolean;
}

export const TELEGRAPH_DURATION = 0.45;
export const WHITE_FLASH_DURATION = 0.036; // ~2 frames at 60 FPS

function makePart(
  id: string,
  glyph: string,
  shape: GlyphPart['shape'],
  relX: number,
  relY: number,
  radius: number,
  polarity: 1 | -1 | 0,
  detachable = false
): GlyphPart {
  return {
    id,
    glyph,
    shape,
    x: relX,
    y: relY,
    vx: 0,
    vy: 0,
    targetX: relX,
    targetY: relY,
    stiffness: 180,
    damping: 16,
    scaleX: 1,
    scaleY: 1,
    rotation: 0,
    targetRotation: 0,
    radius,
    polarity,
    detachable,
    detached: false
  };
}

export function isRigBoss(archetype: RigArchetype): boolean {
  return archetype === 'sovereign-equation';
}

export function createGlyphRig(spec: GlyphRigSpawnSpec): GlyphRigEntity {
  const minX = spec.patrolMinX ?? spec.x - 90;
  const maxX = spec.patrolMaxX ?? spec.x + 90;

  if (spec.archetype === 'term-plus') {
    return {
      id: spec.id,
      archetype: 'term-plus',
      domain: 'algebra',
      x: spec.x,
      y: spec.y,
      baseY: spec.y,
      vx: 0,
      vy: 0,
      patrolMinX: minX,
      patrolMaxX: maxX,
      hp: 4,
      maxHp: 4,
      alive: true,
      polarity: 1,
      absorbableProperty: 'balance',
      parts: [
        makePart('core', '+', 'plus-blade', 0, 0, 16, 1, false),
        makePart('bracket-l', '[', 'bracket', -18, 0, 7, 0, true),
        makePart('bracket-r', ']', 'bracket', 18, 0, 7, 0, true)
      ],
      telegraph: null,
      phase: 1,
      balanceTilt: 0,
      transposeProgress: 0,
      transposeCount: 0,
      aiState: 'idle',
      aiTimer: 0.75,
      flashTimer: 0,
      invulnTimer: 0,
      justEmittedAudioPulse: false,
      justBrokePhase: false,
      justDefeated: false
    };
  }

  if (spec.archetype === 'inverter-minus') {
    return {
      id: spec.id,
      archetype: 'inverter-minus',
      domain: 'algebra',
      x: spec.x,
      y: spec.y,
      baseY: spec.y,
      vx: 0,
      vy: 0,
      patrolMinX: minX,
      patrolMaxX: maxX,
      hp: 3,
      maxHp: 3,
      alive: true,
      polarity: -1,
      absorbableProperty: 'invert',
      parts: [
        makePart('core', '−', 'minus-blade', 0, 0, 16, -1, false),
        makePart('tick-top', '·', 'diamond', 0, -16, 5, -1, true),
        makePart('tick-bot', '·', 'diamond', 0, 16, 5, -1, true)
      ],
      telegraph: null,
      phase: 1,
      balanceTilt: 0,
      transposeProgress: 0,
      transposeCount: 0,
      aiState: 'idle',
      aiTimer: 0.9,
      flashTimer: 0,
      invulnTimer: 0,
      justEmittedAudioPulse: false,
      justBrokePhase: false,
      justDefeated: false
    };
  }

  // Boss 4C: L'Équation Souveraine (3-4 clean vector modules around central =)
  return {
    id: spec.id,
    archetype: 'sovereign-equation',
    domain: 'algebra',
    x: spec.x,
    y: spec.y,
    baseY: spec.y,
    vx: 0,
    vy: 0,
    patrolMinX: minX,
    patrolMaxX: maxX,
    hp: 24,
    maxHp: 24,
    alive: true,
    polarity: 1,
    absorbableProperty: 'invert',
    parts: [
      makePart('eq-core', '=', 'bar', 0, -8, 26, 0, false),
      makePart('term-left', '+x', 'var-x', -92, -4, 22, 1, true),
      makePart('term-right', '−a', 'var-a', 92, -4, 22, -1, true),
      makePart('term-aux', '+2', 'crown-apex', 0, -64, 16, 1, true)
    ],
    telegraph: null,
    phase: 1,
    balanceTilt: 0,
    transposeProgress: 0,
    transposeCount: 0,
    aiState: 'idle',
    aiTimer: 1.1,
    flashTimer: 0,
    invulnTimer: 0,
    justEmittedAudioPulse: false,
    justBrokePhase: false,
    justDefeated: false
  };
}

function stepPartSprings(parts: GlyphPart[], dt: number): GlyphPart[] {
  return parts.map((p) => {
    const ax = (p.targetX - p.x) * p.stiffness - p.vx * p.damping;
    const ay = (p.targetY - p.y) * p.stiffness - p.vy * p.damping;
    const vx = p.vx + ax * dt;
    const vy = p.vy + ay * dt;
    const x = p.x + vx * dt;
    const y = p.y + vy * dt;
    const scaleX = p.scaleX + (1 - p.scaleX) * Math.min(1, dt * 14);
    const scaleY = p.scaleY + (1 - p.scaleY) * Math.min(1, dt * 14);
    const rotation = p.rotation + (p.targetRotation - p.rotation) * Math.min(1, dt * 10);
    return { ...p, x, y, vx, vy, scaleX, scaleY, rotation };
  });
}

function applyPartSquash(parts: GlyphPart[], sx: number, sy: number, partId?: string): GlyphPart[] {
  return parts.map((p) => {
    if (partId && p.id !== partId) return p;
    return { ...p, scaleX: sx, scaleY: sy };
  });
}

export interface StepRigResult {
  rig: GlyphRigEntity;
  spawnedProjectiles: RigProjectile[];
}

/**
 * Advances a procedural GlyphRig deterministically (spring animation, 0.45s telegraphs, boss phases).
 */
export function stepGlyphRig(
  prev: GlyphRigEntity,
  player: PlayerState,
  dt: number,
  elapsedSeconds: number
): StepRigResult {
  if (!prev.alive) {
    return {
      rig: { ...prev, justEmittedAudioPulse: false, justBrokePhase: false, justDefeated: false },
      spawnedProjectiles: []
    };
  }

  const safeDt = Math.min(Math.max(dt, 0), 0.05);
  const spawnedProjectiles: RigProjectile[] = [];

  let {
    x,
    y,
    vx,
    vy,
    parts,
    telegraph,
    phase,
    balanceTilt,
    transposeProgress,
    transposeCount,
    aiState,
    aiTimer,
    flashTimer,
    invulnTimer
  } = prev;

  let justEmittedAudioPulse = false;
  let justBrokePhase = false;

  flashTimer = Math.max(0, flashTimer - safeDt);
  invulnTimer = Math.max(0, invulnTimer - safeDt);
  aiTimer = Math.max(0, aiTimer - safeDt);

  const dirToPlayer = player.x >= x ? 1 : -1;

  if (prev.archetype === 'term-plus') {
    if (aiState === 'staggered') {
      vx *= 0.85;
      telegraph = null;
      if (aiTimer <= 0) {
        aiState = 'idle';
        aiTimer = 0.6;
      }
    } else if (aiState === 'idle') {
      telegraph = null;
      vx = dirToPlayer * 32;
      x = Math.max(prev.patrolMinX, Math.min(prev.patrolMaxX, x + vx * safeDt));
      if (aiTimer <= 0 && Math.abs(player.x - x) < 230) {
        aiState = 'telegraph';
        aiTimer = TELEGRAPH_DURATION;
        vx = 0;
        const dashEnd = Math.max(prev.patrolMinX, Math.min(prev.patrolMaxX, x + dirToPlayer * 115));
        telegraph = { kind: 'line', x0: x, y0: y, x1: dashEnd, y1: y, progress: 0 };
        parts = applyPartSquash(parts, 0.72, 1.32);
      }
    } else if (aiState === 'telegraph') {
      if (telegraph) {
        telegraph = { ...telegraph, progress: 1 - aiTimer / TELEGRAPH_DURATION };
      }
      if (aiTimer <= 0) {
        aiState = 'attack';
        aiTimer = 0.28;
        const dashDir = telegraph && telegraph.x1 >= x ? 1 : -1;
        vx = dashDir * 290;
        telegraph = null;
        parts = applyPartSquash(parts, 1.4, 0.72);
        justEmittedAudioPulse = true;
      }
    } else if (aiState === 'attack') {
      x = Math.max(prev.patrolMinX, Math.min(prev.patrolMaxX, x + vx * safeDt));
      if (aiTimer <= 0) {
        aiState = 'recover';
        aiTimer = 0.75;
        vx = 0;
      }
    } else if (aiState === 'recover') {
      vx = 0;
      if (aiTimer <= 0) {
        aiState = 'idle';
        aiTimer = 0.7;
      }
    }

    parts = parts.map((p) => {
      if (p.id === 'core') {
        return {
          ...p,
          glyph: prev.polarity === 1 ? '+' : '−',
          polarity: prev.polarity,
          targetRotation: aiState === 'attack' ? (vx >= 0 ? 0.35 : -0.35) : 0
        };
      }
      const spread = aiState === 'telegraph' ? 20 : 15;
      return {
        ...p,
        targetX: p.id === 'bracket-l' ? -spread : spread,
        targetY: Math.sin(elapsedSeconds * 5 + (p.id === 'bracket-l' ? 0 : Math.PI)) * 2.5
      };
    });
  } else if (prev.archetype === 'inverter-minus') {
    y = prev.baseY + Math.sin(elapsedSeconds * 3.4) * 5;
    if (aiState === 'staggered') {
      telegraph = null;
      if (aiTimer <= 0) {
        aiState = 'idle';
        aiTimer = 0.7;
      }
    } else if (aiState === 'idle') {
      telegraph = null;
      if (aiTimer <= 0 && Math.abs(player.x - x) < 320) {
        aiState = 'telegraph';
        aiTimer = TELEGRAPH_DURATION;
        telegraph = {
          kind: 'line',
          x0: x,
          y0: y,
          x1: x + dirToPlayer * 180,
          y1: y,
          progress: 0
        };
        parts = applyPartSquash(parts, 1.35, 0.72);
      }
    } else if (aiState === 'telegraph') {
      if (telegraph) {
        telegraph = { ...telegraph, progress: 1 - aiTimer / TELEGRAPH_DURATION };
      }
      if (aiTimer <= 0) {
        const shotDir = telegraph && telegraph.x1 >= x ? 1 : -1;
        spawnedProjectiles.push({
          id: `proj-${prev.id}-${Math.round(elapsedSeconds * 1000)}`,
          x: x + shotDir * 14,
          y,
          vx: shotDir * 142,
          vy: 0,
          glyph: prev.polarity === -1 ? '−' : '+',
          property: 'invert',
          friendly: false,
          radius: 9,
          life: 3.2
        });
        aiState = 'recover';
        aiTimer = 1.15;
        telegraph = null;
        parts = applyPartSquash(parts, 0.75, 1.28);
        justEmittedAudioPulse = true;
      }
    } else if (aiState === 'recover') {
      if (aiTimer <= 0) {
        aiState = 'idle';
        aiTimer = 0.85;
      }
    }

    parts = parts.map((p) => {
      if (p.id === 'core') {
        return { ...p, glyph: prev.polarity === -1 ? '−' : '+', polarity: prev.polarity };
      }
      const orbitAngle = elapsedSeconds * 3.8 + (p.id === 'tick-top' ? 0 : Math.PI);
      return {
        ...p,
        targetX: Math.cos(orbitAngle) * 16,
        targetY: Math.sin(orbitAngle) * 12
      };
    });
  } else {
    // Boss 4C: L'Équation Souveraine
    const nextPhase: 1 | 2 = prev.hp <= prev.maxHp / 2 ? 2 : 1;
    if (nextPhase !== phase) {
      phase = nextPhase;
      justBrokePhase = true;
      balanceTilt = 0;
      aiState = 'transpose';
      aiTimer = TELEGRAPH_DURATION + 0.55;
      transposeProgress = 0;
      parts = applyPartSquash(parts, 1.45, 0.65);
    }

    // Subtle harmonic drift of the central = monument
    const hoverY = Math.sin(elapsedSeconds * 2.2) * 4;
    y = prev.baseY + hoverY;
    balanceTilt *= Math.pow(0.88, safeDt); // gentle natural centering

    if (aiState === 'staggered') {
      telegraph = null;
      if (aiTimer <= 0) {
        aiState = 'idle';
        aiTimer = phase === 2 ? 0.65 : 0.9;
      }
    } else if (aiState === 'transpose') {
      // Phase 2 signature: terms arc physically over the central = and invert their sign!
      const totalDuration = TELEGRAPH_DURATION + 0.55;
      const elapsed = totalDuration - aiTimer;
      if (elapsed < TELEGRAPH_DURATION) {
        telegraph = {
          kind: 'transpose-arc',
          x0: x - 92,
          y0: y - 4,
          x1: x + 92,
          y1: y - 4,
          progress: elapsed / TELEGRAPH_DURATION
        };
        transposeProgress = 0;
      } else {
        telegraph = null;
        const prevProg = transposeProgress;
        transposeProgress = Math.min(1, (elapsed - TELEGRAPH_DURATION) / 0.55);
        // Flip signs cleanly at apex (midpoint)!
        if (prevProg < 0.5 && transposeProgress >= 0.5) {
          transposeCount += 1;
          justEmittedAudioPulse = true;
          parts = parts.map((p) => {
            if (p.id === 'term-left') {
              const nextPol = (p.polarity === 1 ? -1 : 1) as 1 | -1;
              return { ...p, polarity: nextPol, glyph: nextPol === 1 ? '+x' : '−x', scaleX: 1.4, scaleY: 0.7 };
            }
            if (p.id === 'term-right') {
              const nextPol = (p.polarity === 1 ? -1 : 1) as 1 | -1;
              return { ...p, polarity: nextPol, glyph: nextPol === 1 ? '+a' : '−a', scaleX: 1.4, scaleY: 0.7 };
            }
            return p;
          });
        }
      }

      if (aiTimer <= 0) {
        aiState = 'telegraph';
        aiTimer = TELEGRAPH_DURATION;
        transposeProgress = 0;
        // Fire dual attack according to newly flipped signs!
        const leftPart = parts.find((p) => p.id === 'term-left');
        const rightPart = parts.find((p) => p.id === 'term-right');
        const shooter = leftPart?.polarity === -1 ? leftPart : rightPart;
        const sx = x + (shooter?.x ?? 74);
        const sy = y + (shooter?.y ?? 0);
        telegraph = {
          kind: 'wave',
          x0: sx,
          y0: sy,
          x1: player.x,
          y1: player.y,
          progress: 0
        };
      }
    } else if (aiState === 'idle') {
      telegraph = null;
      // In Phase 1, excessive balance tilt triggers immediate compensation retaliation!
      if (Math.abs(balanceTilt) >= 0.45) {
        aiState = 'telegraph';
        aiTimer = TELEGRAPH_DURATION;
        const oppSide = balanceTilt > 0 ? -1 : 1; // If right was hit, compensate from left (or vice versa)
        telegraph = {
          kind: 'column',
          x0: x + oppSide * 86,
          y0: y - 50,
          x1: x + oppSide * 86,
          y1: prev.baseY + 55,
          progress: 0
        };
      } else if (aiTimer <= 0) {
        if (phase === 2 && transposeCount % 2 === 0) {
          aiState = 'transpose';
          aiTimer = TELEGRAPH_DURATION + 0.55;
          transposeProgress = 0;
        } else {
          aiState = 'telegraph';
          aiTimer = TELEGRAPH_DURATION;
          const atkSide = player.x < x ? -1 : 1;
          telegraph = {
            kind: 'wave',
            x0: x + atkSide * 74,
            y0: y,
            x1: player.x,
            y1: prev.baseY + 34,
            progress: 0
          };
        }
      }
    } else if (aiState === 'telegraph') {
      if (telegraph) {
        telegraph = { ...telegraph, progress: 1 - aiTimer / TELEGRAPH_DURATION };
      }
      if (aiTimer <= 0) {
        justEmittedAudioPulse = true;
        if (telegraph?.kind === 'column') {
          // Compensation shockwave: two ground pulses + 1 parryable − orb!
          const cx = telegraph.x0;
          spawnedProjectiles.push(
            {
              id: `boss-comp-l-${Math.round(elapsedSeconds * 1000)}`,
              x: cx - 10,
              y: prev.baseY + 26,
              vx: -135,
              vy: 0,
              glyph: '−',
              property: 'invert',
              friendly: false,
              radius: 9,
              life: 2.8
            },
            {
              id: `boss-comp-r-${Math.round(elapsedSeconds * 1000)}`,
              x: cx + 10,
              y: prev.baseY + 26,
              vx: 135,
              vy: 0,
              glyph: '=',
              property: 'balance',
              friendly: false,
              radius: 9,
              life: 2.8
            }
          );
          balanceTilt = 0;
        } else {
          // Targeted inversion orb + sweeping + term pulse
          const sx = telegraph?.x0 ?? x;
          const sy = telegraph?.y0 ?? y;
          const dx = player.x - sx;
          const dy = player.y - sy;
          const len = Math.hypot(dx, dy) || 1;
          spawnedProjectiles.push({
            id: `boss-orb-${Math.round(elapsedSeconds * 1000)}`,
            x: sx,
            y: sy,
            vx: (dx / len) * (phase === 2 ? 158 : 132),
            vy: (dy / len) * (phase === 2 ? 110 : 88),
            glyph: '−',
            property: 'invert',
            friendly: false,
            radius: 10,
            life: 3.4
          });
          if (phase === 2) {
            // Second parallel ground wave from opposite term
            const oppX = sx < x ? x + 74 : x - 74;
            const gDir = player.x >= oppX ? 1 : -1;
            spawnedProjectiles.push({
              id: `boss-sweep-${Math.round(elapsedSeconds * 1000)}`,
              x: oppX,
              y: prev.baseY + 26,
              vx: gDir * 165,
              vy: 0,
              glyph: '+',
              property: 'balance',
              friendly: false,
              radius: 9,
              life: 2.6
            });
          }
        }
        telegraph = null;
        aiState = 'recover';
        aiTimer = phase === 2 ? 0.95 : 1.2;
        parts = applyPartSquash(parts, 1.25, 0.82);
        if (phase === 2) {
          transposeCount += 1;
        }
      }
    } else if (aiState === 'recover') {
      if (aiTimer <= 0) {
        aiState = 'idle';
        aiTimer = phase === 2 ? 0.65 : 0.95;
      }
    }

    // Update target positions of the 4 clean boss modules
    const swapParity = transposeCount % 2 === 1 ? -1 : 1;
    parts = parts.map((p) => {
      if (p.id === 'eq-core') {
        return {
          ...p,
          targetX: 0,
          targetY: -6,
          targetRotation: balanceTilt * 0.44
        };
      }
      if (p.id === 'term-left' || p.id === 'term-right') {
        const baseSide = p.id === 'term-left' ? -1 : 1;
        const side = baseSide * swapParity;
        if (aiState === 'transpose' && transposeProgress > 0) {
          // Smooth semicircular transposition arc over the central =
          const startX = -side * 92;
          const endX = side * 92;
          const curX = startX + (endX - startX) * transposeProgress;
          const arcLift = Math.sin(transposeProgress * Math.PI) * 78;
          return {
            ...p,
            targetX: curX,
            targetY: -4 - arcLift,
            targetRotation: (transposeProgress - 0.5) * 0.55
          };
        }
        const tiltY = side * balanceTilt * 28;
        return {
          ...p,
          targetX: side * 92,
          targetY: -4 + tiltY + Math.sin(elapsedSeconds * 3 + side) * 3.5,
          targetRotation: 0
        };
      }
      // term-aux (+2 crown)
      return {
        ...p,
        targetX: Math.sin(elapsedSeconds * 1.8) * (phase === 2 ? 32 : 10),
        targetY: phase === 2 ? -56 : -62,
        targetRotation: balanceTilt * 0.25
      };
    });
  }

  parts = stepPartSprings(parts, safeDt);

  return {
    rig: {
      ...prev,
      x,
      y,
      vx,
      vy,
      parts,
      telegraph,
      phase,
      balanceTilt,
      transposeProgress,
      transposeCount,
      aiState,
      aiTimer,
      flashTimer,
      invulnTimer,
      justEmittedAudioPulse,
      justBrokePhase,
      justDefeated: false
    },
    spawnedProjectiles
  };
}

export function stepRigProjectiles(
  projectiles: RigProjectile[],
  dt: number,
  boundsWidth: number,
  boundsHeight: number
): RigProjectile[] {
  const safeDt = Math.min(Math.max(dt, 0), 0.05);
  const out: RigProjectile[] = [];
  for (const p of projectiles) {
    const x = p.x + p.vx * safeDt;
    const y = p.y + p.vy * safeDt;
    const life = p.life - safeDt;
    if (life > 0 && x >= -16 && x <= boundsWidth + 16 && y >= -16 && y <= boundsHeight + 16) {
      out.push({ ...p, x, y, life });
    }
  }
  return out;
}

export function playerTouchesRig(player: PlayerState, rig: GlyphRigEntity): boolean {
  if (!player.alive || !rig.alive || rig.aiState === 'staggered') return false;
  for (const p of rig.parts) {
    if (p.shape === 'bracket') continue;
    const px = rig.x + p.x;
    const py = rig.y + p.y;
    if (
      rectsOverlap(
        player.x - player.width / 2 + 2,
        player.y - player.height / 2 + 2,
        player.width - 4,
        player.height - 4,
        px - p.radius * 0.72,
        py - p.radius * 0.72,
        p.radius * 1.44,
        p.radius * 1.44
      )
    ) {
      return true;
    }
  }
  return false;
}

export function playerTouchesRigProjectile(player: PlayerState, proj: RigProjectile): boolean {
  if (!player.alive || proj.friendly) return false;
  return rectsOverlap(
    player.x - player.width / 2 + 2,
    player.y - player.height / 2 + 2,
    player.width - 4,
    player.height - 4,
    proj.x - proj.radius * 0.8,
    proj.y - proj.radius * 0.8,
    proj.radius * 1.6,
    proj.radius * 1.6
  );
}

export interface RigDamageResult {
  rig: GlyphRigEntity;
  hit: boolean;
  hitPartId: string | null;
  equilibriumBreak: boolean;
  justDefeated: boolean;
}

/**
 * Damages a GlyphRig on a specific world point/box, updating boss balanceTilt and squash & stretch.
 */
export function damageGlyphRig(
  rig: GlyphRigEntity,
  damage: number,
  sourceX: number,
  staggerSeconds = 0,
  invertPolarity = false,
  equalizeBalance = false
): RigDamageResult {
  if (!rig.alive || rig.invulnTimer > 0) {
    return { rig, hit: false, hitPartId: null, equilibriumBreak: false, justDefeated: false };
  }

  let balanceTilt = rig.balanceTilt;
  let equilibriumBreak = false;
  let bonusDamage = 0;
  let polarity = rig.polarity;

  if (rig.archetype === 'sovereign-equation') {
    const hitSide = sourceX < rig.x - 16 ? -1 : sourceX > rig.x + 16 ? 1 : 0;
    if (equalizeBalance) {
      balanceTilt = 0;
      equilibriumBreak = true;
      bonusDamage = 1;
    } else if (invertPolarity) {
      balanceTilt = -balanceTilt * 0.5;
      equilibriumBreak = true;
      bonusDamage = 1;
    } else if (hitSide !== 0) {
      // Hitting opposite side of current tilt restores equilibrium -> crisp bonus!
      if ((balanceTilt > 0.2 && hitSide < 0) || (balanceTilt < -0.2 && hitSide > 0)) {
        balanceTilt = 0;
        equilibriumBreak = true;
        bonusDamage = 1;
      } else {
        balanceTilt = Math.max(-1, Math.min(1, balanceTilt + hitSide * 0.34));
      }
    }
  } else if (invertPolarity) {
    polarity = (rig.polarity === 1 ? -1 : 1) as 1 | -1;
  }

  const nextHp = Math.max(0, rig.hp - (damage + bonusDamage));
  const alive = nextHp > 0;
  const justDefeated = !alive;
  const knockX = isRigBoss(rig.archetype) ? 0 : (rig.x >= sourceX ? 1 : -1) * 12;
  const nextX = Math.max(rig.patrolMinX, Math.min(rig.patrolMaxX, rig.x + knockX));

  return {
    rig: {
      ...rig,
      x: nextX,
      hp: nextHp,
      alive,
      polarity,
      balanceTilt,
      parts: applyPartSquash(rig.parts, 1.38, 0.7),
      aiState: staggerSeconds > 0 || equilibriumBreak ? 'staggered' : rig.aiState,
      aiTimer: staggerSeconds > 0 ? staggerSeconds : equilibriumBreak ? 0.85 : rig.aiTimer,
      telegraph: staggerSeconds > 0 || equilibriumBreak ? null : rig.telegraph,
      flashTimer: WHITE_FLASH_DURATION,
      invulnTimer: 0.16,
      justDefeated
    },
    hit: true,
    hitPartId: rig.parts[0]?.id ?? null,
    equilibriumBreak,
    justDefeated
  };
}

/**
 * Evaluates a 4-directional martial slash against all active GlyphRigs.
 */
export function applyMartialSlashToRigs(
  player: PlayerState,
  rigs: GlyphRigEntity[],
  aimDir: SlashAimDir,
  damage: number,
  breaksGuard: boolean
): {
  rigs: GlyphRigEntity[];
  hitIds: string[];
  pogoBounce: boolean;
  equilibriumBreak: boolean;
  absorbedFromBreak: MathProperty | null;
} {
  const slashW = 50;
  const slashH = 34;
  let slashX: number;
  let slashY: number;

  if (aimDir === 'up') {
    slashX = player.x - slashW / 2;
    slashY = player.y - player.height / 2 - slashH + 4;
  } else if (aimDir === 'down') {
    slashX = player.x - slashW / 2;
    slashY = player.y + player.height / 2 - 4;
  } else if (aimDir === 'right') {
    slashX = player.x + 2;
    slashY = player.y - slashH / 2;
  } else {
    slashX = player.x - 2 - slashW;
    slashY = player.y - slashH / 2;
  }

  const hitIds: string[] = [];
  let equilibriumBreak = false;
  let absorbedFromBreak: MathProperty | null = null;

  const nextRigs = rigs.map((rig) => {
    if (!rig.alive || rig.invulnTimer > 0) return rig;
    let touched = false;
    let hitWorldX = rig.x;
    for (const part of rig.parts) {
      const px = rig.x + part.x;
      const py = rig.y + part.y;
      if (
        rectsOverlap(
          slashX,
          slashY,
          slashW,
          slashH,
          px - part.radius,
          py - part.radius,
          part.radius * 2,
          part.radius * 2
        )
      ) {
        touched = true;
        hitWorldX = px;
        break;
      }
    }
    if (!touched) return rig;

    const res = damageGlyphRig(rig, damage, hitWorldX, breaksGuard ? 0.55 : 0);
    if (res.hit) {
      hitIds.push(rig.id);
      if (res.equilibriumBreak) equilibriumBreak = true;
      if (breaksGuard || res.justDefeated) {
        absorbedFromBreak = rig.absorbableProperty;
      }
    }
    return res.rig;
  });

  const pogoBounce = hitIds.length > 0 && aimDir === 'down' && !player.grounded;
  return { rigs: nextRigs, hitIds, pogoBounce, equilibriumBreak, absorbedFromBreak };
}
