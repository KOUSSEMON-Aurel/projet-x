import type { MathProperty } from '../combat/PropertySystem';
import type { CoreDomainId } from '../domains/DomainTypes';

export interface ContinuumSaveData {
  version: 3;
  currentScreenId: string;
  checkpointScreenId: string;
  visitedScreens: string[];
  awakenedDomains: CoreDomainId[];
  absorbedProperty: MathProperty | null;
  discoveredNotebook: string[];
  defeatedBosses: string[];
  reachedBelvedere: boolean;
  deaths: number;
}

export function createDefaultContinuumSave(startScreenId = 'origin-core'): ContinuumSaveData {
  return {
    version: 3,
    currentScreenId: startScreenId,
    checkpointScreenId: startScreenId,
    visitedScreens: [startScreenId],
    awakenedDomains: [],
    absorbedProperty: null,
    discoveredNotebook: [],
    defeatedBosses: [],
    reachedBelvedere: false,
    deaths: 0
  };
}

export function serializeContinuumSave(data: ContinuumSaveData): string {
  return JSON.stringify(data);
}

export function parseContinuumSave(raw: string | null): ContinuumSaveData | null {
  if (!raw) return null;
  try {
    const parsed = JSON.parse(raw) as Partial<ContinuumSaveData>;
    if (parsed.version !== 3 || typeof parsed.currentScreenId !== 'string') {
      return null;
    }
    return {
      version: 3,
      currentScreenId: parsed.currentScreenId,
      checkpointScreenId:
        typeof parsed.checkpointScreenId === 'string'
          ? parsed.checkpointScreenId
          : parsed.currentScreenId,
      visitedScreens: Array.isArray(parsed.visitedScreens)
        ? parsed.visitedScreens
        : [parsed.currentScreenId],
      awakenedDomains: Array.isArray(parsed.awakenedDomains) ? parsed.awakenedDomains : [],
      absorbedProperty: parsed.absorbedProperty ?? null,
      discoveredNotebook: Array.isArray(parsed.discoveredNotebook) ? parsed.discoveredNotebook : [],
      defeatedBosses: Array.isArray(parsed.defeatedBosses) ? parsed.defeatedBosses : [],
      reachedBelvedere: Boolean(parsed.reachedBelvedere),
      deaths: typeof parsed.deaths === 'number' ? parsed.deaths : 0
    };
  } catch {
    return null;
  }
}
