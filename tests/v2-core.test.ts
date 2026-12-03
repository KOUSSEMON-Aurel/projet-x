import { describe, expect, it } from 'vitest';
import {
  addResonance,
  applyImpulse,
  canConstruct,
  COMBAT_CONSTANTS,
  createCoreCombatState,
  resolveParryAbsorption,
  spawnConstruction,
  spawnImpulseWave,
  stepCombatTimers,
  stepConstructions,
  stepImpulseWaves,
  triggerComboAttack,
  triggerParry
} from '../src/core/combat/PropertySystem';
import {
  CHALK_WHITE_HEX,
  DOMAIN_REGISTRY,
  getDomainMeta,
  getScaleFrequency,
  INK_BG_HEX
} from '../src/core/domains/DomainTypes';
import { createPlayerState } from '../src/core/physics/PlayerController';
import {
  applyMartialSlashToRigs,
  createGlyphRig,
  damageGlyphRig,
  stepGlyphRig,
  stepRigProjectiles,
  TELEGRAPH_DURATION
} from '../src/core/rig/GlyphRig';
import {
  createDefaultContinuumSave,
  parseContinuumSave,
  serializeContinuumSave
} from '../src/core/save/ContinuumSaveData';

describe('V2 Core — DomainTypes & Palette 1C', () => {
  it('defines strict obsidian/chalk constants and quantized musical scales', () => {
    expect(INK_BG_HEX).toBe(0x07090f);
    expect(CHALK_WHITE_HEX).toBe(0xf2f5fa);
    expect(DOMAIN_REGISTRY.algebra.accentHex).toBe(0xe6c67a);
    expect(getDomainMeta('future-topology').id).toBe('origin');

    const f0 = getScaleFrequency('algebra', 0);
    const f5 = getScaleFrequency('algebra', 5);
    expect(f5).toBeCloseTo(f0 * 2, 1);
  });
});

describe('V2 Core — PropertySystem (3A / 3B / 3C / 5C)', () => {
  it('starts virgin (null property, null activeDomain) and runs 3-hit martial combo', () => {
    let c = createCoreCombatState();
    expect(c.absorbedProperty).toBeNull();
    expect(c.activeDomain).toBeNull();

    const h1 = triggerComboAttack(c);
    expect(h1.stepUsed).toBe(0);
    expect(h1.damage).toBe(1);
    expect(h1.hitstopMs).toBe(COMBAT_CONSTANTS.hitstopMartialMs);

    const h2 = triggerComboAttack(h1.state);
    expect(h2.stepUsed).toBe(1);

    const h3 = triggerComboAttack(h2.state);
    expect(h3.stepUsed).toBe(2);
    expect(h3.damage).toBe(2);
    expect(h3.breaksGuard).toBe(true);
  });

  it('absorbs property on parry (3A), applies Impulse coherently (3C/5C), and constructs at 0ms latency (3B)', () => {
    let c = createCoreCombatState();
    const p = triggerParry(c);
    expect(p.triggered).toBe(true);
    expect(p.state.parryActiveTimer).toBeGreaterThan(0);

    const absorbed = resolveParryAbsorption(p.state, 'invert');
    c = absorbed.state;
    expect(c.absorbedProperty).toBe('invert');
    expect(c.activeDomain).toBe('algebra');
    expect(c.resonance).toBe(35);
    expect(c.discoveredNotebook).toContain('prop_invert');

    // Impulse on enemy
    const impEnemy = applyImpulse(c, 'enemy');
    expect(impEnemy.executed).toBe(true);
    expect(impEnemy.effect).toBe('inverted-enemy');
    expect(impEnemy.hitstopMs).toBe(80);

    // 0 ms latency: Construction works immediately even while impulseCooldownTimer > 0!
    const full = addResonance(impEnemy.state, 100);
    expect(full.impulseCooldownTimer).toBeGreaterThan(0);
    expect(canConstruct(full)).toBe(true);
    const built = spawnConstruction(full, 'algebra', 200, 180, 1, ['e1', 'e2']);
    expect(built.construction).not.toBeNull();
    expect(built.construction?.kind).toBe('equality-link');
    expect(built.state.resonance).toBe(0);
    expect(built.state.discoveredNotebook).toContain('construct_equality');

    // Step timers across 6 frames (each dt clamped to 0.05s) and verify mechanism impulse
    let cooled = built.state;
    for (let i = 0; i < 6; i++) {
      cooled = stepCombatTimers(cooled, 0.05);
    }
    expect(cooled.impulseCooldownTimer).toBe(0);
    const impMech = applyImpulse(cooled, 'mechanism');
    expect(impMech.executed).toBe(true);
    expect(impMech.effect).toBe('toggled-mechanism');
    expect(impMech.notebookEntryId).toBe('systemic_invert_bridge');

    const remaining = stepConstructions([built.construction!], 0.05);
    expect(remaining.length).toBe(1);
    expect(remaining[0].timer).toBeLessThan(built.construction!.timer);

    // Physical ImpulseWave travels deterministically across arena
    const waveSpawn = spawnImpulseWave(cooled, 200, 180, 1, 0);
    expect(waveSpawn.wave).not.toBeNull();
    const steppedWaves = stepImpulseWaves([waveSpawn.wave!], 0.04, 720, 340);
    expect(steppedWaves.length).toBe(1);
    expect(steppedWaves[0].x).toBeGreaterThan(waveSpawn.wave!.x);
  });
});

describe('V2 Core — GlyphRig (Mobs + Boss L’Équation Souveraine 4C)', () => {
  it('telegraphs for 0.45s before attack and shoots parryable projectile for inverter-minus', () => {
    const player = createPlayerState(180, 200);
    let mob = createGlyphRig({ id: 'inv-1', archetype: 'inverter-minus', x: 320, y: 200 });
    mob = { ...mob, aiTimer: 0.01 };

    // Trigger telegraph
    let step = stepGlyphRig(mob, player, 0.02, 1.0);
    expect(step.rig.aiState).toBe('telegraph');
    expect(step.rig.telegraph?.kind).toBe('line');
    expect(step.rig.aiTimer).toBeCloseTo(TELEGRAPH_DURATION, 2);

    // Advance across 0.45s telegraph window -> fires projectile!
    let fired = 0;
    for (let i = 0; i < 15; i++) {
      step = stepGlyphRig(step.rig, player, 0.04, 1.0 + i * 0.04);
      fired += step.spawnedProjectiles.length;
    }
    expect(fired).toBe(1);
  });

  it('runs Boss L’Équation Souveraine assembly, detachable module, Phase 1 balance, and Phase 2 transposition', () => {
    const player = createPlayerState(160, 220);
    let boss = createGlyphRig({
      id: 'boss-alg',
      archetype: 'sovereign-equation',
      x: 400,
      y: 202,
      patrolMinX: 120,
      patrolMaxX: 680
    });
    expect(boss.parts.length).toBe(4);
    expect(boss.aiState).toBe('assemble');

    // Step across 1.4s magnetic assembly -> locks into idle
    let step = { rig: boss, spawnedProjectiles: [] as ReturnType<typeof stepGlyphRig>['spawnedProjectiles'] };
    let locked = false;
    for (let i = 0; i < 40; i++) {
      step = stepGlyphRig(step.rig, player, 0.04, i * 0.04);
      if (step.rig.justLockedAssembly) locked = true;
    }
    expect(locked).toBe(true);
    expect(step.rig.aiState).toBe('idle');
    boss = step.rig;

    // Hit only the left side twice -> tilts balance negative!
    let dmg = damageGlyphRig(boss, 2, boss.x - 120);
    boss = { ...dmg.rig, invulnTimer: 0 };
    dmg = damageGlyphRig(boss, 2, boss.x - 120);
    boss = { ...dmg.rig, invulnTimer: 0 };
    expect(boss.balanceTilt).toBeLessThan(-0.45);

    // Stepping triggers Phase 1 compensation telegraph on opposite side!
    step = stepGlyphRig(boss, player, 0.02, 2.0);
    expect(step.rig.aiState).toBe('telegraph');
    expect(step.rig.telegraph?.kind).toBe('column');

    // Drop HP to <= 12 -> transitions to Phase 2 transposition AND detaches term-aux!
    boss = { ...step.rig, hp: 12, aiState: 'idle', aiTimer: 0.5, balanceTilt: 0 };
    step = stepGlyphRig(boss, player, 0.02, 2.2);
    expect(step.rig.phase).toBe(2);
    expect(step.rig.justBrokePhase).toBe(true);
    expect(step.rig.aiState).toBe('transpose');
    expect(step.rig.parts.find((p) => p.id === 'term-aux')?.detached).toBe(true);

    // Advance through transposition -> terms flip signs (+x -> −x, −a -> +a)!
    const initialLeftGlyph = step.rig.parts.find((p) => p.id === 'term-left')?.glyph;
    for (let i = 0; i < 32; i++) {
      step = stepGlyphRig(step.rig, player, 0.035, 2.2 + i * 0.035);
    }
    const flippedLeftGlyph = step.rig.parts.find((p) => p.id === 'term-left')?.glyph;
    expect(flippedLeftGlyph).not.toBe(initialLeftGlyph);
  });

  it('triggers mathematical Annihilation (= 0) when opposite sign (−) strikes positive mob (+)', () => {
    const plusMob = createGlyphRig({ id: 'p-ann', archetype: 'term-plus', x: 300, y: 270 });
    const res = damageGlyphRig(plusMob, 2, 280, 0.8, true, false, -1);
    expect(res.annihilated).toBe(true);
    expect(res.justDefeated).toBe(true);
    expect(res.rig.alive).toBe(false);
  });

  it('supports pogo bounce and guard-break property absorption on GlyphRigs', () => {
    const airPlayer = createPlayerState(200, 160);
    const plusMob = createGlyphRig({ id: 'p1', archetype: 'term-plus', x: 200, y: 184 });
    const slash = applyMartialSlashToRigs(airPlayer, [plusMob], 'down', 2, true);
    expect(slash.hitIds).toEqual(['p1']);
    expect(slash.pogoBounce).toBe(true);
    expect(slash.absorbedFromBreak).toBe('balance');

    const moved = stepRigProjectiles(
      [
        {
          id: 'pr1',
          x: 100,
          y: 100,
          vx: 100,
          vy: 0,
          glyph: '−',
          property: 'invert',
          friendly: false,
          radius: 8,
          life: 1
        }
      ],
      0.05,
      640,
      360
    );
    expect(moved[0].x).toBe(105);
  });
});

describe('V2 Core — ContinuumSaveData', () => {
  it('creates, serializes, and restores V2 saves cleanly', () => {
    const def = createDefaultContinuumSave();
    expect(def.version).toBe(3);
    expect(def.currentScreenId).toBe('origin-core');
    expect(def.awakenedDomains).toEqual([]);
    expect(def.absorbedProperty).toBeNull();

    const restored = parseContinuumSave(serializeContinuumSave({ ...def, awakenedDomains: ['algebra'] }));
    expect(restored?.awakenedDomains).toEqual(['algebra']);
    expect(parseContinuumSave(JSON.stringify({ version: 2 }))).toBeNull();
  });
});
