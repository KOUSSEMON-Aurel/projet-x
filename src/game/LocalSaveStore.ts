import {
  createDefaultContinuumSave,
  parseContinuumSave,
  serializeContinuumSave,
  type ContinuumSaveData
} from '../core/save/ContinuumSaveData';
import { createDefaultSave, parseSave, serializeSave, type SaveData } from '../core/save/SaveData';

const LEGACY_STORAGE_KEY = 'projet-x-save-v2';
const V2_STORAGE_KEY = 'projet-x-v2-eveil-save';

export class LocalSaveStore {
  hasSave(): boolean {
    try {
      return parseSave(window.localStorage.getItem(LEGACY_STORAGE_KEY)) !== null;
    } catch {
      return false;
    }
  }

  load(startRoomId = 'hub-origin'): SaveData {
    try {
      const raw = window.localStorage.getItem(LEGACY_STORAGE_KEY);
      return parseSave(raw) ?? createDefaultSave(startRoomId);
    } catch {
      return createDefaultSave(startRoomId);
    }
  }

  save(data: SaveData): void {
    try {
      window.localStorage.setItem(LEGACY_STORAGE_KEY, serializeSave(data));
    } catch {
      // Ignore quota/private-mode errors
    }
  }

  clear(): void {
    try {
      window.localStorage.removeItem(LEGACY_STORAGE_KEY);
    } catch {
      // Ignore storage errors
    }
  }
}

export class ContinuumSaveStore {
  hasSave(): boolean {
    try {
      return parseContinuumSave(window.localStorage.getItem(V2_STORAGE_KEY)) !== null;
    } catch {
      return false;
    }
  }

  load(startScreenId = 'origin-core'): ContinuumSaveData {
    try {
      const raw = window.localStorage.getItem(V2_STORAGE_KEY);
      return parseContinuumSave(raw) ?? createDefaultContinuumSave(startScreenId);
    } catch {
      return createDefaultContinuumSave(startScreenId);
    }
  }

  save(data: ContinuumSaveData): void {
    try {
      window.localStorage.setItem(V2_STORAGE_KEY, serializeContinuumSave(data));
    } catch {
      // Ignore storage errors
    }
  }

  clear(): void {
    try {
      window.localStorage.removeItem(V2_STORAGE_KEY);
    } catch {
      // Ignore storage errors
    }
  }
}
