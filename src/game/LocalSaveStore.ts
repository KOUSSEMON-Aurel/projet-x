import { createDefaultSave, parseSave, serializeSave, type SaveData } from '../core/save/SaveData';

const STORAGE_KEY = 'projet-x-save-v2';

export class LocalSaveStore {
  hasSave(): boolean {
    try {
      return parseSave(window.localStorage.getItem(STORAGE_KEY)) !== null;
    } catch {
      return false;
    }
  }

  load(startRoomId = 'hub-origin'): SaveData {
    try {
      const raw = window.localStorage.getItem(STORAGE_KEY);
      return parseSave(raw) ?? createDefaultSave(startRoomId);
    } catch {
      return createDefaultSave(startRoomId);
    }
  }

  save(data: SaveData): void {
    try {
      window.localStorage.setItem(STORAGE_KEY, serializeSave(data));
    } catch {
      // Ignore quota/private-mode errors
    }
  }

  clear(): void {
    try {
      window.localStorage.removeItem(STORAGE_KEY);
    } catch {
      // Ignore storage errors
    }
  }
}
