import { describe, expect, it } from 'vitest';
import {
  continuumScreenToPhysicsWorld,
  createMechanismStates,
  interactWithMechanism,
  mechanismToRects
} from '../src/core/world/ContinuumSchema';
import { validateContinuum } from '../src/core/world/ContinuumValidator';
import { getContinuumScreenById, PHASE0_SCREENS } from '../src/data/continuum';

describe('V2 Phase 0 Continuum — Anti-Softlock (Voie Libre + Superposition)', () => {
  it('contains the 5 continuous Algebra demo screens with zero portals', () => {
    expect(PHASE0_SCREENS.map((s) => s.id)).toEqual([
      'origin-core',
      'alg-01',
      'alg-02',
      'alg-03',
      'alg-boss'
    ]);
  });

  it('validates both Voie Libre (awakenedDomains=empty) and Superposition invariants', () => {
    const res = validateContinuum(PHASE0_SCREENS);
    expect(res.errors).toEqual([]);
    expect(res.valid).toBe(true);
  });

  it('keeps SuperpositionNode rects dormant until algebra awakens', () => {
    const origin = getContinuumScreenById('origin-core');
    const dormantWorld = continuumScreenToPhysicsWorld(origin, new Set());
    const awakeWorld = continuumScreenToPhysicsWorld(origin, new Set(['algebra']));

    expect(awakeWorld.rects.length).toBeGreaterThan(dormantWorld.rects.length);
  });

  it('reacts immediately on linked equality platforms (=) and supports systemic invert', () => {
    const alg01 = getContinuumScreenById('alg-01');
    const mechs = createMechanismStates(alg01);
    const [a0, b0] = mechanismToRects(mechs[0]);
    expect(a0.y).not.toBe(b0.y);

    const inverted = interactWithMechanism(mechs[0], 'invert');
    expect(inverted.mode).toBe('equal');
    expect(inverted.targetOffset).toBe(0);
  });
});
