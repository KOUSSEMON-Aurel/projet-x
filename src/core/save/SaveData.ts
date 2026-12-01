import type { JournalEntryId } from '../journal/Journal';

export type AbilityId = 'symmetry' | 'rotation' | 'translation' | 'scale' | 'probability';

export interface SaveData {
  version: 2;
  currentRoomId: string;
  checkpointRoomId: string;
  visitedRooms: string[];
  unlockedAbilities: AbilityId[];
  discoveredJournal: JournalEntryId[];
  defeatedBosses: string[];
  deaths: number;
}

export function createDefaultSave(startRoomId = 'hub-origin'): SaveData {
  return {
    version: 2,
    currentRoomId: startRoomId,
    checkpointRoomId: startRoomId,
    visitedRooms: [startRoomId],
    unlockedAbilities: [],
    discoveredJournal: [],
    defeatedBosses: [],
    deaths: 0
  };
}

export function serializeSave(data: SaveData): string {
  return JSON.stringify(data);
}

export function parseSave(raw: string | null): SaveData | null {
  if (!raw) return null;
  try {
    const parsed = JSON.parse(raw) as Partial<SaveData>;
    if (parsed.version !== 2 || typeof parsed.currentRoomId !== 'string') {
      return null;
    }
    return {
      version: 2,
      currentRoomId: parsed.currentRoomId,
      checkpointRoomId:
        typeof parsed.checkpointRoomId === 'string'
          ? parsed.checkpointRoomId
          : parsed.currentRoomId,
      visitedRooms: Array.isArray(parsed.visitedRooms)
        ? parsed.visitedRooms
        : [parsed.currentRoomId],
      unlockedAbilities: Array.isArray(parsed.unlockedAbilities) ? parsed.unlockedAbilities : [],
      discoveredJournal: Array.isArray(parsed.discoveredJournal) ? parsed.discoveredJournal : [],
      defeatedBosses: Array.isArray(parsed.defeatedBosses) ? parsed.defeatedBosses : [],
      deaths: typeof parsed.deaths === 'number' ? parsed.deaths : 0
    };
  } catch {
    return null;
  }
}
