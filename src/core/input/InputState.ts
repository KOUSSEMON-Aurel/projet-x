export interface ActionInput {
  left: boolean;
  right: boolean;
  up: boolean;
  down: boolean;
  jumpHeld: boolean;
  jumpJustPressed: boolean;
  dashJustPressed: boolean;
  /** Legacy contextual trigger (kept for backwards compatibility with V1 tests) */
  powerJustPressed: boolean;
  attackJustPressed: boolean;
  /** V2 3A — Dedicated Parade / Absorption button */
  parryJustPressed: boolean;
  /** V2 3C — Dedicated Impulsion button (0 ms latency vs Construction) */
  impulseJustPressed: boolean;
  /** V2 3B — Dedicated Construction button (0 ms latency vs Impulsion) */
  constructJustPressed: boolean;
  journalJustPressed: boolean;
  mapJustPressed: boolean;
  menuJustPressed: boolean;
  debugJustPressed: boolean;
}

export function createEmptyInput(): ActionInput {
  return {
    left: false,
    right: false,
    up: false,
    down: false,
    jumpHeld: false,
    jumpJustPressed: false,
    dashJustPressed: false,
    powerJustPressed: false,
    attackJustPressed: false,
    parryJustPressed: false,
    impulseJustPressed: false,
    constructJustPressed: false,
    journalJustPressed: false,
    mapJustPressed: false,
    menuJustPressed: false,
    debugJustPressed: false
  };
}
