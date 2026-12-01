import { describe, expect, it } from 'vitest';
import { isProbTileSafe, probTileToRect } from '../src/core/abilities/probability';
import { scalableToRect, tryScaleNearest } from '../src/core/abilities/scale';
import { translatableToRect, tryTranslateNearest } from '../src/core/abilities/translation';
import { applyPlayerSlash, createEnemyState, isBossKind, stepEnemy } from '../src/core/entities/Enemy';
import { createPlayerState } from '../src/core/physics/PlayerController';

describe('V1 Abilities & Bosses', () => {
  it('translates a block step by step and cycles back', () => {
    let blocks = [
      { id: 't1', x: 100, y: 200, width: 50, height: 12, stepX: 40, stepY: -10, maxSteps: 2, currentStep: 0, range: 120 }
    ];
    let res = tryTranslateNearest({ x: 110, y: 200 }, blocks);
    expect(res.translatedId).toBe('t1');
    expect(translatableToRect(res.blocks[0]).x).toBe(140);

    res = tryTranslateNearest({ x: 140, y: 190 }, res.blocks);
    expect(translatableToRect(res.blocks[0]).x).toBe(180);

    res = tryTranslateNearest({ x: 180, y: 180 }, res.blocks);
    expect(translatableToRect(res.blocks[0]).x).toBe(100);
  });

  it('scales a block between 1x and 2x around its center', () => {
    const blocks = [
      { id: 's1', cx: 200, cy: 200, baseWidth: 30, baseHeight: 20, scale: 1 as const, range: 100 }
    ];
    const res = tryScaleNearest({ x: 190, y: 200 }, blocks);
    expect(res.scaledId).toBe('s1');
    const rect = scalableToRect(res.blocks[0]);
    expect(rect.width).toBe(60);
    expect(rect.height).toBe(40);
  });

  it('evaluates probabilistic tiles deterministically', () => {
    const tile = { id: 'p1', x: 0, y: 0, width: 60, height: 12, safeChance: 0.5, phaseOffset: 0 };
    expect(isProbTileSafe(tile, 0.5)).toBe(true);
    expect(probTileToRect(tile, 0.5).kind).toBe('solid');
    expect(isProbTileSafe(tile, 2.0)).toBe(false);
    expect(probTileToRect(tile, 2.0).kind).toBe('hazard');
  });

  it('simulates all 4 V1 bosses and damage rules', () => {
    const player = createPlayerState(100, 215);
    const bossKinds = ['mirror-boss', 'boss-sequence', 'boss-croupier', 'boss-graph'] as const;

    for (const kind of bossKinds) {
      expect(isBossKind(kind)).toBe(true);
      let boss = createEnemyState({ id: kind, kind, x: 115, y: 215, mirrorAxisX: 300, patrolMinX: 40, patrolMaxX: 580 });
      for (let i = 0; i < 60; i++) {
        boss = stepEnemy(boss, player, 0.016);
      }
      expect(boss.alive).toBe(true);

      // Phase 1 is directly damageable when in slash range
      const nearBoss = { ...boss, x: 116, y: 215 };
      const slash = applyPlayerSlash(player, [nearBoss]);
      expect(slash.hitCount).toBe(1);
      expect(slash.enemies[0].hp).toBe(5);
    }
  });
});
