export interface ActionInput {
  left: boolean;
  right: boolean;
  up: boolean;
  down: boolean;
  jumpHeld: boolean;
  jumpJustPressed: boolean;
  dashJustPressed: boolean;
  powerJustPressed: boolean;
  attackJustPressed: boolean;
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
    journalJustPressed: false,
    mapJustPressed: false,
    menuJustPressed: false,
    debugJustPressed: false
  };
}
