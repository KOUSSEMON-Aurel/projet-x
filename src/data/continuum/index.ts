import type { ContinuumScreenDefinition } from '../../core/world/ContinuumSchema';
import alg01 from './alg-01.json';
import alg02 from './alg-02.json';
import alg03 from './alg-03.json';
import algBoss from './alg-boss.json';
import originCore from './origin-core.json';

export const PHASE0_SCREENS: ContinuumScreenDefinition[] = [
  originCore as ContinuumScreenDefinition,
  alg01 as ContinuumScreenDefinition,
  alg02 as ContinuumScreenDefinition,
  alg03 as ContinuumScreenDefinition,
  algBoss as ContinuumScreenDefinition
];

export function getContinuumScreenById(id: string): ContinuumScreenDefinition {
  const found = PHASE0_SCREENS.find((s) => s.id === id);
  if (!found) {
    throw new Error(`Unknown continuum screen: "${id}"`);
  }
  return found;
}
