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
  /** Boss magnetic entry assembly progress (0..1 over 1.4s) */
  assemblyProgress: number;
  /** Active countdown while detachable term-aux operates autonomously (6.5s) */
  detachedTimer: number;
  detachedShotTimer: number;
  aiState: 'assemble' | 'idle' | 'telegraph' | 'attack' | 'recover' | 'transpose' | 'staggered';
  aiTimer: number;
  flashTimer: number;
  invulnTimer: number;
  justLockedAssembly: boolean;
  justEmittedAudioPulse: boolean;
  justBrokePhase: boolean;
  justDefeated: boolean;
}

export const TELEGRAPH_DURATION = 0.45;
export const ASSEMBLY_DURATION = 1.4;
export const DETACHED_DURATION = 6.5;
export const WHITE_FLASH_DURATION = 0.04;

function makePart(
  id: string,
  glyph: string,
  shape: GlyphPart['shape'],
  relX: number,
  relY: number,
  radius: number,
  polarity: 1 | -1 | 0,
  detachable = false,
  startX = relX,
  startY = relY
): GlyphPart {
  return {
    id,
    glyph,
    shape,
    x: startX,
    y: startY,
    vx: 0,
    vy: 0,
    targetX: relX,
    targetY: relY,
    stiffness: 185,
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
        makePart('bracket-l', '[', 'bracket', -19, 0, 7, 0, true),
        makePart('bracket-r', ']', 'bracket', 19, 0, 7, 0, true)
      ],
      telegraph: null,
      phase: 1,
      balanceTilt: 0,
      transposeProgress: 0,
      transposeCount: 0,
      assemblyProgress: 1,
      detachedTimer: 0,
      detachedShotTimer: 0,
      aiState: 'idle',
      aiTimer: 0.75,
      flashTimer: 0,
      invulnTimer: 0,
      justLockedAssembly: false,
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
      assemblyProgress: 1,
      detachedTimer: 0,
      detachedShotTimer: 0,
      aiState: 'idle',
      aiTimer: 0.9,
      flashTimer: 0,
      invulnTimer: 0,
      justLockedAssembly: false,
      justEmittedAudioPulse: false,
      justBrokePhase: false,
      justDefeated: false
    };
  }

  // Boss 4C: Monumental L'Équation Souveraine (starts in 1.4s magnetic assembly!)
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
      makePart('eq-core', '=', 'bar', 0, -10, 34, 0, false, 0, -180),
      makePart('term-left', '+x', 'var-x', -126, -6, 28, 1, true, -340, -90),
      makePart('term-right', '−a', 'var-a', 126, -6, 28, -1, true, 340, -90),
      makePart('term-aux', '+2', 'crown-apex', 0, -76, 18, 1, true, 0, -210)
    ],
    telegraph: null,
    phase: 1,
    balanceTilt: 0,
    transposeProgress: 0,
    transposeCount: 0,
    assemblyProgress: 0,
    detachedTimer: 0,
    detachedShotTimer: 0,
    aiState: 'assemble',
    aiTimer: ASSEMBLY_DURATION,
    flashTimer: 0,
    invulnTimer: ASSEMBLY_DURATION,
    justLockedAssembly: false,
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
    const scaleX = p.scaleX + (1 - p.scaleX) * Math.min(1, dt * 13);
    const scaleY = p.scaleY + (1 - p.scaleY) * Math.min(1, dt * 13);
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
 * Advances a procedural GlyphRig deterministically (spring animation, 1.4s assembly,
 * 0.45s telegraphs, boss balance/transposition phases, and active detachable satellite module).
 */
export function stepGlyphRig(
  prev: GlyphRigEntity,
  player: PlayerState,
  dt: number,
  elapsedSeconds: number
): StepRigResult {
  if (!prev.alive) {
    return {
      rig: {
        ...prev,
        justLockedAssembly: false,
        justEmittedAudioPulse: false,
        justBrokePhase: false,
        justDefeated: false
      },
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
    assemblyProgress,
    detachedTimer,
    detachedShotTimer,
    aiState,
    aiTimer,
    flashTimer,
    invulnTimer
  } = prev;

  let justLockedAssembly = false;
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
      vx = dirToPlayer * 34;
      x = Math.max(prev.patrolMinX, Math.min(prev.patrolMaxX, x + vx * safeDt));
      if (aiTimer <= 0 && Math.abs(player.x - x) < 240) {
        aiState = 'telegraph';
        aiTimer = TELEGRAPH_DURATION;
        vx = 0;
        const dashEnd = Math.max(prev.patrolMinX, Math.min(prev.patrolMaxX, x + dirToPlayer * 124));
        telegraph = { kind: 'line', x0: x, y0: y, x1: dashEnd, y1: y, progress: 0 };
        // Strong P2 telegraph squash & stretch (0.65 / 1.45)!
        parts = applyPartSquash(parts, 0.65, 1.45);
      }
    } else if (aiState === 'telegraph') {
      if (telegraph) {
        telegraph = { ...telegraph, progress: 1 - aiTimer / TELEGRAPH_DURATION };
      }
      if (aiTimer <= 0) {
        aiState = 'attack';
        aiTimer = 0.28;
        const dashDir = telegraph && telegraph.x1 >= x ? 1 : -1;
        vx = dashDir * 305;
        telegraph = null;
        parts = applyPartSquash(parts, 1.45, 0.65);
        justEmittedAudioPulse = true;
      }
    } else if (aiState === 'attack') {
      x = Math.max(prev.patrolMinX, Math.min(prev.patrolMaxX, x + vx * safeDt));
      if (aiTimer <= 0) {
        aiState = 'recover';
        aiTimer = 0.72;
        vx = 0;
      }
    } else if (aiState === 'recover') {
      vx = 0;
      if (aiTimer <= 0) {
        aiState = 'idle';
        aiTimer = 0.65;
      }
    }

    parts = parts.map((p) => {
      if (p.id === 'core') {
        return {
          ...p,
          glyph: prev.polarity === 1 ? '+' : '−',
          polarity: prev.polarity,
          targetRotation: aiState === 'attack' ? (vx >= 0 ? 0.38 : -0.38) : 0
        };
      }
      const spread = aiState === 'telegraph' ? 24 : 18;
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
      if (aiTimer <= 0 && Math.abs(player.x - x) < 330) {
        aiState = 'telegraph';
        aiTimer = TELEGRAPH_DURATION;
        telegraph = {
          kind: 'line',
          x0: x,
          y0: y,
          x1: x + dirToPlayer * 190,
          y1: y,
          progress: 0
        };
        parts = applyPartSquash(parts, 1.45, 0.65);
      }
    } else if (aiState === 'telegraph') {
      if (telegraph) {
        telegraph = { ...telegraph, progress: 1 - aiTimer / TELEGRAPH_DURATION };
      }
      if (aiTimer <= 0) {
        const shotDir = telegraph && telegraph.x1 >= x ? 1 : -1;
        spawnedProjectiles.push({
          id: `proj-${prev.id}-${Math.round(elapsedSeconds * 1000)}`,
          x: x + shotDir * 16,
          y,
          vx: shotDir * 145,
          vy: 0,
          glyph: prev.polarity === -1 ? '−' : '+',
          property: 'invert',
          friendly: false,
          radius: 10,
          life: 3.2
        });
        aiState = 'recover';
        aiTimer = 1.15;
        telegraph = null;
        parts = applyPartSquash(parts, 0.65, 1.4);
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
        targetX: Math.cos(orbitAngle) * 18,
        targetY: Math.sin(orbitAngle) * 13
      };
    });
  } else {
    // =========================================================================
    // Boss 4C: Monumental L'Équation Souveraine
    // =========================================================================
    if (aiState === 'assemble') {
      assemblyProgress = Math.min(1, 1 - aiTimer / ASSEMBLY_DURATION);
      const ease = 1 - Math.pow(1 - assemblyProgress, 3);
      parts = parts.map((p) => {
        if (p.id === 'eq-core') return { ...p, targetX: 0, targetY: -180 + 170 * ease };
        if (p.id === 'term-left') return { ...p, targetX: -340 + 214 * ease, targetY: -90 + 84 * ease };
        if (p.id === 'term-right') return { ...p, targetX: 340 - 214 * ease, targetY: -90 + 84 * ease };
        return { ...p, targetX: 0, targetY: -210 + 134 * ease };
      });
      if (aiTimer <= 0) {
        assemblyProgress = 1;
        aiState = 'idle';
        aiTimer = 0.8;
        invulnTimer = 0;
        justLockedAssembly = true;
        justEmittedAudioPulse = true;
        parts = applyPartSquash(parts, 1.38, 0.72);
      }
      parts = stepPartSprings(parts, safeDt);
      return {
        rig: {
          ...prev,
          parts,
          assemblyProgress,
          aiState,
          aiTimer,
          invulnTimer,
          justLockedAssembly,
          justEmittedAudioPulse,
          justBrokePhase: false,
          justDefeated: false
        },
        spawnedProjectiles: []
      };
    }

    const nextPhase: 1 | 2 = prev.hp <= prev.maxHp / 2 ? 2 : 1;
    if (nextPhase !== phase) {
      phase = nextPhase;
      justBrokePhase = true;
      balanceTilt = 0;
      aiState = 'transpose';
      aiTimer = TELEGRAPH_DURATION + 0.55;
      transposeProgress = 0;
      // Detach satellite module on Phase 2 shift!
      detachedTimer = DETACHED_DURATION;
      detachedShotTimer = 1.6;
      parts = parts.map((p) => (p.id === 'term-aux' ? { ...p, detached: true } : p));
      parts = applyPartSquash(parts, 1.45, 0.65);
    }

    // Active detached module lifecycle (hunts player & fires a slow pulse, then re-magnets!)
    if (detachedTimer > 0) {
      detachedTimer = Math.max(0, detachedTimer - safeDt);
      detachedShotTimer -= safeDt;
      const auxPart = parts.find((p) => p.id === 'term-aux');
      if (auxPart && auxPart.detached && detachedShotTimer <= 0) {
        detachedShotTimer = 2.1;
        const ax = x + auxPart.x;
        const ay = y + auxPart.y;
        const dx = player.x - ax;
        const dy = player.y - ay;
        const d = Math.hypot(dx, dy) || 1;
        spawnedProjectiles.push({
          id: `boss-aux-${Math.round(elapsedSeconds * 1000)}`,
          x: ax,
          y: ay,
          vx: (dx / d) * 128,
          vy: (dy / d) * 105,
          glyph: '−',
          property: 'invert',
          friendly: false,
          radius: 9,
          life: 2.8
        });
      }
      if (detachedTimer <= 0) {
        parts = parts.map((p) => (p.id === 'term-aux' ? { ...p, detached: false } : p));
      }
    }

    const hoverY = Math.sin(elapsedSeconds * 2.1) * 4;
    y = prev.baseY + hoverY;
    balanceTilt *= Math.pow(0.88, safeDt);

    if (aiState === 'staggered') {
      telegraph = null;
      if (aiTimer <= 0) {
        aiState = 'idle';
        aiTimer = phase === 2 ? 0.65 : 0.9;
      }
    } else if (aiState === 'transpose') {
      const totalDuration = TELEGRAPH_DURATION + 0.55;
      const elapsed = totalDuration - aiTimer;
      if (elapsed < TELEGRAPH_DURATION) {
        telegraph = {
          kind: 'transpose-arc',
          x0: x - 126,
          y0: y - 6,
          x1: x + 126,
          y1: y - 6,
          progress: elapsed / TELEGRAPH_DURATION
        };
        transposeProgress = 0;
      } else {
        telegraph = null;
        const prevProg = transposeProgress;
        transposeProgress = Math.min(1, (elapsed - TELEGRAPH_DURATION) / 0.55);
        if (prevProg < 0.5 && transposeProgress >= 0.5) {
          transposeCount += 1;
          justEmittedAudioPulse = true;
          parts = parts.map((p) => {
            if (p.id === 'term-left') {
              const nextPol = (p.polarity === 1 ? -1 : 1) as 1 | -1;
              return { ...p, polarity: nextPol, glyph: nextPol === 1 ? '+x' : '−x', scaleX: 1.45, scaleY: 0.65 };
            }
            if (p.id === 'term-right') {
              const nextPol = (p.polarity === 1 ? -1 : 1) as 1 | -1;
              return { ...p, polarity: nextPol, glyph: nextPol === 1 ? '+a' : '−a', scaleX: 1.45, scaleY: 0.65 };
            }
            return p;
          });
        }
      }

      if (aiTimer <= 0) {
        aiState = 'telegraph';
        aiTimer = TELEGRAPH_DURATION;
        transposeProgress = 0;
        const leftPart = parts.find((p) => p.id === 'term-left');
        const rightPart = parts.find((p) => p.id === 'term-right');
        const shooter = leftPart?.polarity === -1 ? leftPart : rightPart;
        const sx = x + (shooter?.x ?? 126);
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
      if (Math.abs(balanceTilt) >= 0.45) {
        aiState = 'telegraph';
        aiTimer = TELEGRAPH_DURATION;
        const oppSide = balanceTilt > 0 ? -1 : 1;
        telegraph = {
          kind: 'column',
          x0: x + oppSide * 126,
          y0: y - 54,
          x1: x + oppSide * 126,
          y1: prev.baseY + 70,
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
            x0: x + atkSide * 126,
            y0: y,
            x1: player.x,
            y1: prev.baseY + 42,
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
          const cx = telegraph.x0;
          spawnedProjectiles.push(
            {
              id: `boss-comp-l-${Math.round(elapsedSeconds * 1000)}`,
              x: cx - 12,
              y: prev.baseY + 48,
              vx: -145,
              vy: 0,
              glyph: '−',
              property: 'invert',
              friendly: false,
              radius: 10,
              life: 2.8
            },
            {
              id: `boss-comp-r-${Math.round(elapsedSeconds * 1000)}`,
              x: cx + 12,
              y: prev.baseY + 48,
              vx: 145,
              vy: 0,
              glyph: '=',
              property: 'balance',
              friendly: false,
              radius: 10,
              life: 2.8
            }
          );
          balanceTilt = 0;
        } else {
          const sx = telegraph?.x0 ?? x;
          const sy = telegraph?.y0 ?? y;
          const dx = player.x - sx;
          const dy = player.y - sy;
          const len = Math.hypot(dx, dy) || 1;
          spawnedProjectiles.push({
            id: `boss-orb-${Math.round(elapsedSeconds * 1000)}`,
            x: sx,
            y: sy,
            vx: (dx / len) * (phase === 2 ? 160 : 134),
            vy: (dy / len) * (phase === 2 ? 112 : 88),
            glyph: '−',
            property: 'invert',
            friendly: false,
            radius: 10.5,
            life: 3.4
          });
          if (phase === 2) {
            const oppX = sx < x ? x + 126 : x - 126;
            const gDir = player.x >= oppX ? 1 : -1;
            spawnedProjectiles.push({
              id: `boss-sweep-${Math.round(elapsedSeconds * 1000)}`,
              x: oppX,
              y: prev.baseY + 48,
              vx: gDir * 170,
              vy: 0,
              glyph: '+',
              property: 'balance',
              friendly: false,
              radius: 9.5,
              life: 2.6
            });
          }
        }
        telegraph = null;
        aiState = 'recover';
        aiTimer = phase === 2 ? 0.95 : 1.15;
        parts = applyPartSquash(parts, 1.28, 0.78);
        if (phase === 2) {
          transposeCount += 1;
        }
      }
    } else if (aiState === 'recover') {
      if (aiTimer <= 0) {
        aiState = 'idle';
        aiTimer = phase === 2 ? 0.65 : 0.9;
      }
    }

    const swapParity = transposeCount % 2 === 1 ? -1 : 1;
    parts = parts.map((p) => {
      if (p.id === 'eq-core') {
        return {
          ...p,
          targetX: 0,
          targetY: -10,
          targetRotation: balanceTilt * 0.44
        };
      }
      if (p.id === 'term-left' || p.id === 'term-right') {
        const baseSide = p.id === 'term-left' ? -1 : 1;
        const side = baseSide * swapParity;
        if (aiState === 'transpose' && transposeProgress > 0) {
          const startX = -side * 126;
          const endX = side * 126;
          const curX = startX + (endX - startX) * transposeProgress;
          const arcLift = Math.sin(transposeProgress * Math.PI) * 86;
          return {
            ...p,
            targetX: curX,
            targetY: -6 - arcLift,
            targetRotation: (transposeProgress - 0.5) * 0.5
          };
        }
        const tiltY = side * balanceTilt * 32;
        return {
          ...p,
          targetX: side * 126,
          targetY: -6 + tiltY + Math.sin(elapsedSeconds * 2.8 + side) * 3.5,
          targetRotation: 0
        };
      }
      // term-aux: autonomous harassing orbit when detached!
      if (p.detached) {
        const targetRelX = Math.max(-240, Math.min(240, player.x - x + Math.sin(elapsedSeconds * 2.6) * 75));
        const targetRelY = -28 + Math.cos(elapsedSeconds * 3.4) * 34;
        return {
          ...p,
          targetX: targetRelX,
          targetY: targetRelY,
          targetRotation: Math.sin(elapsedSeconds * 5) * 0.3
        };
      }
      return {
        ...p,
        targetX: Math.sin(elapsedSeconds * 1.8) * (phase === 2 ? 36 : 12),
        targetY: phase === 2 ? -72 : -78,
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
      assemblyProgress,
      detachedTimer,
      detachedShotTimer,
      aiState,
      aiTimer,
      flashTimer,
      invulnTimer,
      justLockedAssembly,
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
  if (!player.alive || !rig.alive || rig.aiState === 'staggered' || rig.aiState === 'assemble') {
    return false;
  }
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
  /** P2 — Opposite-sign collision (+ meets −) triggered '= 0' Annihilation shockwave! */
  annihilated: boolean;
  justDefeated: boolean;
}

/**
 * Damages a GlyphRig, updating boss balanceTilt, triggering detachable satellite on Equilibrium Break,
 * and triggering '= 0' Mathematical Annihilation when opposite signs collide on mobs!
 */
export function damageGlyphRig(
  rig: GlyphRigEntity,
  damage: number,
  sourceX: number,
  staggerSeconds = 0,
  invertPolarity = false,
  equalizeBalance = false,
  sourcePolarity?: 1 | -1
): RigDamageResult {
  if (!rig.alive || rig.invulnTimer > 0 || rig.aiState === 'assemble') {
    return {
      rig,
      hit: false,
      hitPartId: null,
      equilibriumBreak: false,
      annihilated: false,
      justDefeated: false
    };
  }

  let balanceTilt = rig.balanceTilt;
  let equilibriumBreak = false;
  let annihilated = false;
  let bonusDamage = 0;
  let polarity = rig.polarity;
  let parts = rig.parts;
  let detachedTimer = rig.detachedTimer;
  let detachedShotTimer = rig.detachedShotTimer;

  if (rig.archetype === 'sovereign-equation') {
    const hitSide = sourceX < rig.x - 24 ? -1 : sourceX > rig.x + 24 ? 1 : 0;
    if (equalizeBalance) {
      balanceTilt = 0;
      equilibriumBreak = true;
      bonusDamage = 1;
    } else if (invertPolarity) {
      balanceTilt = -balanceTilt * 0.5;
      equilibriumBreak = true;
      bonusDamage = 1;
    } else if (hitSide !== 0) {
      if ((balanceTilt > 0.2 && hitSide < 0) || (balanceTilt < -0.2 && hitSide > 0)) {
        balanceTilt = 0;
        equilibriumBreak = true;
        bonusDamage = 1;
      } else {
        balanceTilt = Math.max(-1, Math.min(1, balanceTilt + hitSide * 0.34));
      }
    }

    // Activate detachable module on Equilibrium Break!
    if (equilibriumBreak && detachedTimer <= 0) {
      detachedTimer = DETACHED_DURATION;
      detachedShotTimer = 1.5;
      parts = parts.map((p) => (p.id === 'term-aux' ? { ...p, detached: true } : p));
    }
  } else {
    // P2 — Mathematical Annihilation (= 0): opposite sign (− on + or + on −) fuses into luminous 0!
    const oppositeSignHit =
      (sourcePolarity !== undefined && sourcePolarity === -rig.polarity) ||
      (invertPolarity && rig.polarity === 1 && rig.hp <= 3);
    if (oppositeSignHit) {
      annihilated = true;
      bonusDamage = 4; // Clean dramatic annihilation!
    } else if (invertPolarity) {
      polarity = (rig.polarity === 1 ? -1 : 1) as 1 | -1;
    }
  }

  const nextHp = Math.max(0, rig.hp - (damage + bonusDamage));
  const alive = nextHp > 0;
  const justDefeated = !alive;
  const knockX = isRigBoss(rig.archetype) ? 0 : (rig.x >= sourceX ? 1 : -1) * 14;
  const nextX = Math.max(rig.patrolMinX, Math.min(rig.patrolMaxX, rig.x + knockX));

  return {
    rig: {
      ...rig,
      x: nextX,
      hp: nextHp,
      alive,
      polarity,
      balanceTilt,
      detachedTimer,
      detachedShotTimer,
      parts: applyPartSquash(parts, 1.4, 0.68),
      aiState: staggerSeconds > 0 || equilibriumBreak ? 'staggered' : rig.aiState,
      aiTimer: staggerSeconds > 0 ? staggerSeconds : equilibriumBreak ? 0.9 : rig.aiTimer,
      telegraph: staggerSeconds > 0 || equilibriumBreak ? null : rig.telegraph,
      flashTimer: WHITE_FLASH_DURATION,
      invulnTimer: 0.16,
      justDefeated
    },
    hit: true,
    hitPartId: rig.parts[0]?.id ?? null,
    equilibriumBreak,
    annihilated,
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
    if (!rig.alive || rig.invulnTimer > 0 || rig.aiState === 'assemble') return rig;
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
