import type { CoreDomainId } from '../domains/DomainTypes';

export type MathProperty = 'invert' | 'balance' | 'mirror' | 'rotate90' | 'split' | 'tangent';

export interface PropertyMetadata {
  id: MathProperty;
  symbol: string;
  domain: CoreDomainId;
  title: string;
  intuitiveRule: string;
  mathNote: string;
}

export const PROPERTY_METADATA: Record<MathProperty, PropertyMetadata> = {
  invert: {
    id: 'invert',
    symbol: '−',
    domain: 'algebra',
    title: 'Inversion de Signe',
    intuitiveRule: 'Retourne un projectile, inverse la polarité d’un terme ou renverse une balance.',
    mathNote: 'x ↦ −x (opposé additif)'
  },
  balance: {
    id: 'balance',
    symbol: '=',
    domain: 'algebra',
    title: 'Équilibre d’Égalité',
    intuitiveRule: 'Aligne deux membres liés et propage l’impact d’un côté à l’autre.',
    mathNote: 'A = B ⇒ A + Δ = B + Δ'
  },
  mirror: {
    id: 'mirror',
    symbol: '|',
    domain: 'geometry',
    title: 'Axe-Miroir',
    intuitiveRule: 'Reflète un projectile ou franchit un axe en symétrie.',
    mathNote: 'S(x) = 2a − x'
  },
  rotate90: {
    id: 'rotate90',
    symbol: '90°',
    domain: 'geometry',
    title: 'Quart de Tour',
    intuitiveRule: 'Fait pivoter une trajectoire ou une structure d’un angle droit.',
    mathNote: 'R(π/2) : (x, y) ↦ (−y, x)'
  },
  split: {
    id: 'split',
    symbol: '÷',
    domain: 'sequences',
    title: 'Scission',
    intuitiveRule: 'Fractionne un bloc ou une garde blindée en termes plus petits.',
    mathNote: 'u_n = u_{n−1} + u_{n−2}'
  },
  tangent: {
    id: 'tangent',
    symbol: '∂',
    domain: 'analysis',
    title: 'Tangente',
    intuitiveRule: 'Prolonge une courbe en rail glissant pour prendre de la vitesse.',
    mathNote: 'y = f(a) + f′(a)(x − a)'
  }
};

export interface NotebookEntry {
  id: string;
  domain: CoreDomainId;
  symbol: string;
  title: string;
  intuitiveRule: string;
  mathNote: string;
  diagramKind: 'balance-pair' | 'invert-sign' | 'equality-link' | 'transpose-boss' | 'superposition';
}

export const NOTEBOOK_CATALOG: Record<string, NotebookEntry> = {
  alg_balance_pair: {
    id: 'alg_balance_pair',
    domain: 'algebra',
    symbol: '=',
    title: 'Plateformes Liées',
    intuitiveRule: 'Agir sur un membre du signe = déplace immédiatement son jumeau.',
    mathNote: 'Égalité conservée : ΔA = ±ΔB',
    diagramKind: 'balance-pair'
  },
  prop_invert: {
    id: 'prop_invert',
    domain: 'algebra',
    symbol: '−',
    title: 'Propriété : Inversion',
    intuitiveRule: 'Parer un tir − l’absorbe dans le noyau ; l’Impulsion renverse ennemis, tirs et ponts.',
    mathNote: 'Opposé : −(+x) = −x, −(−x) = +x',
    diagramKind: 'invert-sign'
  },
  prop_balance: {
    id: 'prop_balance',
    domain: 'algebra',
    symbol: '=',
    title: 'Propriété : Équilibre',
    intuitiveRule: 'Parer un terme + stocke = ; l’Impulsion stabilise les balances et propage les chocs.',
    mathNote: 'Symétrie de la relation d’égalité',
    diagramKind: 'balance-pair'
  },
  construct_equality: {
    id: 'construct_equality',
    domain: 'algebra',
    symbol: '[=]',
    title: 'Construction : Lien d’Égalité',
    intuitiveRule: 'À pleine Résonance, crée une barre = qui renvoie les tirs et relie deux cibles.',
    mathNote: 'Couplage linéaire en arène',
    diagramKind: 'equality-link'
  },
  systemic_invert_bridge: {
    id: 'systemic_invert_bridge',
    domain: 'algebra',
    symbol: '−=',
    title: 'Pont Inversé',
    intuitiveRule: 'Une Impulsion − sur une balance inversée retourne son sens et aligne le passage.',
    mathNote: 'Inversion du signe de contrainte',
    diagramKind: 'invert-sign'
  },
  boss_sovereign_equation: {
    id: 'boss_sovereign_equation',
    domain: 'algebra',
    symbol: '+x = −a',
    title: 'L’Équation Souveraine',
    intuitiveRule: 'Frapper un seul bord fait pencher = ; passer au-dessus de = inverse le signe des termes.',
    mathNote: 'Transposition : A + b = C ⇔ A = C − b',
    diagramKind: 'transpose-boss'
  },
  axiom_wave_algebra: {
    id: 'axiom_wave_algebra',
    domain: 'algebra',
    symbol: '◇',
    title: 'Onde d’Axiome : Algèbre',
    intuitiveRule: 'Éveiller l’Algèbre solidifie les Nœuds de Superposition dormants à L’Origine.',
    mathNote: 'Loi globale éveillée dans le Continuum',
    diagramKind: 'superposition'
  }
};

export interface ActiveConstruction {
  id: string;
  domain: CoreDomainId;
  kind: 'equality-link' | 'mirror-axis' | 'echo-step' | 'tangent-rail';
  x: number;
  y: number;
  width: number;
  height: number;
  timer: number;
  maxDuration: number;
  spawnProgress: number;
  linkedIds: string[];
}

/**
 * Physical geometric wave fired immediately when pressing Impulsion (3C).
 * Travels cleanly across space to strike projectiles, GlyphRigs, AND '=' mechanisms (5C).
 */
export interface ImpulseWave {
  id: string;
  property: MathProperty;
  domain: CoreDomainId;
  x: number;
  y: number;
  vx: number;
  vy: number;
  radius: number;
  life: number;
  maxLife: number;
  consumed: boolean;
}

export interface CoreCombatState {
  /** Single stored property visible inside X's hollow diamond core (null = virgin state 2B) */
  absorbedProperty: MathProperty | null;
  /** Active domain tint/epures (null in virgin state -> raw white ink streaks only!) */
  activeDomain: CoreDomainId | null;
  /** 0..100 — Construction (3B) unlocks at 100 with 0 ms latency */
  resonance: number;
  /** 3-hit martial combo step */
  comboStep: 0 | 1 | 2;
  comboResetTimer: number;
  /** 3A Parry / Absorption active window */
  parryActiveTimer: number;
  parryCooldownTimer: number;
  /** 3C Impulse cooldown (independent of 3B Construction -> 0 ms latency between both) */
  impulseCooldownTimer: number;
  discoveredNotebook: string[];
}

export const COMBAT_CONSTANTS = {
  maxResonance: 100,
  parryWindow: 0.26,
  parryCooldown: 0.38,
  parrySuccessCooldown: 0.06,
  impulseCooldown: 0.22,
  impulseSpeed: 540,
  impulseLife: 0.38,
  comboResetWindow: 0.72,
  hitstopMartialMs: 35,
  hitstopParryOrImpulseMs: 80,
  hitstopBreakMs: 130,
  constructionDuration: 8.0
} as const;

export function createCoreCombatState(
  initialProperty: MathProperty | null = null,
  initialNotebook: string[] = []
): CoreCombatState {
  return {
    absorbedProperty: initialProperty,
    activeDomain: initialProperty ? PROPERTY_METADATA[initialProperty].domain : null,
    resonance: 0,
    comboStep: 0,
    comboResetTimer: 0,
    parryActiveTimer: 0,
    parryCooldownTimer: 0,
    impulseCooldownTimer: 0,
    discoveredNotebook: [...initialNotebook]
  };
}

export function recordNotebookEntry(state: CoreCombatState, entryId: string): CoreCombatState {
  if (!entryId || state.discoveredNotebook.includes(entryId)) return state;
  return {
    ...state,
    discoveredNotebook: [...state.discoveredNotebook, entryId]
  };
}

export function stepCombatTimers(state: CoreCombatState, dt: number): CoreCombatState {
  const safeDt = Math.min(Math.max(dt, 0), 0.05);
  const comboResetTimer = Math.max(0, state.comboResetTimer - safeDt);
  return {
    ...state,
    comboResetTimer,
    comboStep: comboResetTimer === 0 ? 0 : state.comboStep,
    parryActiveTimer: Math.max(0, state.parryActiveTimer - safeDt),
    parryCooldownTimer: Math.max(0, state.parryCooldownTimer - safeDt),
    impulseCooldownTimer: Math.max(0, state.impulseCooldownTimer - safeDt)
  };
}

export interface ComboTriggerResult {
  state: CoreCombatState;
  stepUsed: 0 | 1 | 2;
  damage: number;
  resonanceOnHit: number;
  hitstopMs: number;
  breaksGuard: boolean;
}

/**
 * Triggers next step of the 3-hit martial combo.
 */
export function triggerComboAttack(state: CoreCombatState): ComboTriggerResult {
  const stepUsed = state.comboStep;
  const nextStep = ((stepUsed + 1) % 3) as 0 | 1 | 2;
  const breaksGuard = stepUsed === 2;
  return {
    state: {
      ...state,
      comboStep: nextStep,
      comboResetTimer: COMBAT_CONSTANTS.comboResetWindow
    },
    stepUsed,
    damage: breaksGuard ? 2 : 1,
    resonanceOnHit: breaksGuard ? 28 : 22,
    hitstopMs: breaksGuard ? 52 : COMBAT_CONSTANTS.hitstopMartialMs,
    breaksGuard
  };
}

export function addResonance(state: CoreCombatState, amount: number): CoreCombatState {
  return {
    ...state,
    resonance: Math.min(COMBAT_CONSTANTS.maxResonance, Math.max(0, state.resonance + amount))
  };
}

/**
 * 3A — Opens a short, crisp Parry / Absorption window.
 */
export function triggerParry(state: CoreCombatState): { state: CoreCombatState; triggered: boolean } {
  if (state.parryCooldownTimer > 0 || state.parryActiveTimer > 0) {
    return { state, triggered: false };
  }
  return {
    state: {
      ...state,
      parryActiveTimer: COMBAT_CONSTANTS.parryWindow,
      parryCooldownTimer: COMBAT_CONSTANTS.parryCooldown
    },
    triggered: true
  };
}

/**
 * 3A — Absorbs a mathematical property into X's hollow diamond core on successful parry or guard-break.
 */
export function resolveParryAbsorption(
  state: CoreCombatState,
  property: MathProperty,
  resetParryCooldown = true
): { state: CoreCombatState; hitstopMs: number; newlyDiscovered: boolean } {
  const meta = PROPERTY_METADATA[property];
  const notebookId = `prop_${property}`;
  const newlyDiscovered = !state.discoveredNotebook.includes(notebookId);
  const withEntry = recordNotebookEntry(state, notebookId);
  return {
    state: {
      ...withEntry,
      absorbedProperty: property,
      activeDomain: meta.domain,
      resonance: Math.min(COMBAT_CONSTANTS.maxResonance, withEntry.resonance + 35),
      parryActiveTimer: 0,
      parryCooldownTimer: resetParryCooldown
        ? COMBAT_CONSTANTS.parrySuccessCooldown
        : withEntry.parryCooldownTimer
    },
    hitstopMs: COMBAT_CONSTANTS.hitstopParryOrImpulseMs,
    newlyDiscovered
  };
}

export type ImpulseTargetKind = 'enemy' | 'projectile' | 'mechanism';

export interface ImpulseResolution {
  state: CoreCombatState;
  executed: boolean;
  effect: 'none' | 'inverted-enemy' | 'balanced-enemy' | 'reflected-projectile' | 'toggled-mechanism';
  damage: number;
  staggerSeconds: number;
  hitstopMs: number;
  notebookEntryId?: string;
}

/**
 * 3C & 5C — Applies the stored property coherently on enemies, projectiles, and mechanisms.
 */
export function applyImpulse(
  state: CoreCombatState,
  targetKind: ImpulseTargetKind
): ImpulseResolution {
  if (!state.absorbedProperty || state.impulseCooldownTimer > 0) {
    return {
      state,
      executed: false,
      effect: 'none',
      damage: 0,
      staggerSeconds: 0,
      hitstopMs: 0
    };
  }

  let next: CoreCombatState = {
    ...state,
    impulseCooldownTimer: COMBAT_CONSTANTS.impulseCooldown,
    resonance: Math.min(COMBAT_CONSTANTS.maxResonance, state.resonance + 22)
  };

  if (targetKind === 'projectile') {
    return {
      state: next,
      executed: true,
      effect: 'reflected-projectile',
      damage: 0,
      staggerSeconds: 0,
      hitstopMs: COMBAT_CONSTANTS.hitstopParryOrImpulseMs
    };
  }

  if (targetKind === 'mechanism') {
    const entryId =
      state.absorbedProperty === 'invert' ? 'systemic_invert_bridge' : 'alg_balance_pair';
    next = recordNotebookEntry(next, entryId);
    return {
      state: next,
      executed: true,
      effect: 'toggled-mechanism',
      damage: 0,
      staggerSeconds: 0,
      hitstopMs: COMBAT_CONSTANTS.hitstopParryOrImpulseMs,
      notebookEntryId: entryId
    };
  }

  // Enemy target
  if (state.absorbedProperty === 'invert') {
    return {
      state: next,
      executed: true,
      effect: 'inverted-enemy',
      damage: 2,
      staggerSeconds: 0.8,
      hitstopMs: COMBAT_CONSTANTS.hitstopParryOrImpulseMs
    };
  }

  return {
    state: next,
    executed: true,
    effect: 'balanced-enemy',
    damage: 2,
    staggerSeconds: 0.85,
    hitstopMs: COMBAT_CONSTANTS.hitstopParryOrImpulseMs
  };
}

export function canConstruct(state: CoreCombatState): boolean {
  return state.resonance >= COMBAT_CONSTANTS.maxResonance;
}

/**
 * 3B — Spawns a physical mathematical structure in the arena at 0 ms latency when Resonance is full.
 */
export function spawnConstruction(
  state: CoreCombatState,
  fallbackDomain: CoreDomainId,
  playerX: number,
  playerY: number,
  facing: 1 | -1,
  linkedIds: string[] = []
): { state: CoreCombatState; construction: ActiveConstruction | null; hitstopMs: number } {
  if (!canConstruct(state)) {
    return { state, construction: null, hitstopMs: 0 };
  }

  const domain = state.activeDomain ?? (fallbackDomain === 'origin' ? 'algebra' : fallbackDomain);
  const kind: ActiveConstruction['kind'] =
    domain === 'geometry'
      ? 'mirror-axis'
      : domain === 'sequences'
        ? 'echo-step'
        : domain === 'analysis'
          ? 'tangent-rail'
          : 'equality-link';

  const construction: ActiveConstruction = {
    id: `const-${domain}-${Math.round(playerX)}-${Math.round(playerY)}`,
    domain,
    kind,
    x: playerX + facing * 42,
    y: playerY - 2,
    width: kind === 'mirror-axis' ? 14 : 62,
    height: kind === 'mirror-axis' ? 76 : 14,
    timer: COMBAT_CONSTANTS.constructionDuration,
    maxDuration: COMBAT_CONSTANTS.constructionDuration,
    spawnProgress: 0,
    linkedIds: linkedIds.slice(0, 2)
  };

  let next: CoreCombatState = {
    ...state,
    activeDomain: domain,
    resonance: 0
  };
  if (kind === 'equality-link') {
    next = recordNotebookEntry(next, 'construct_equality');
  }

  return {
    state: next,
    construction,
    hitstopMs: COMBAT_CONSTANTS.hitstopParryOrImpulseMs
  };
}

export function stepConstructions(
  constructions: ActiveConstruction[],
  dt: number
): ActiveConstruction[] {
  const safeDt = Math.min(Math.max(dt, 0), 0.05);
  const out: ActiveConstruction[] = [];
  for (const c of constructions) {
    const timer = c.timer - safeDt;
    if (timer > 0) {
      out.push({
        ...c,
        timer,
        spawnProgress: Math.min(1, c.spawnProgress + safeDt * 7)
      });
    }
  }
  return out;
}

/**
 * 3C — Spawns a physical geometric ImpulseWave in the aimed direction when a property is stored.
 */
export function spawnImpulseWave(
  state: CoreCombatState,
  x: number,
  y: number,
  dirX: number,
  dirY: number
): { state: CoreCombatState; wave: ImpulseWave | null } {
  if (!state.absorbedProperty || state.impulseCooldownTimer > 0) {
    return { state, wave: null };
  }
  const prop = state.absorbedProperty;
  const meta = PROPERTY_METADATA[prop];
  const len = Math.hypot(dirX, dirY) || 1;
  const ux = dirX / len;
  const uy = dirY / len;

  return {
    state: {
      ...state,
      impulseCooldownTimer: COMBAT_CONSTANTS.impulseCooldown
    },
    wave: {
      id: `imp-${prop}-${Math.round(x)}-${Math.round(y)}`,
      property: prop,
      domain: meta.domain,
      x: x + ux * 16,
      y: y + uy * 16,
      vx: ux * COMBAT_CONSTANTS.impulseSpeed,
      vy: uy * COMBAT_CONSTANTS.impulseSpeed,
      radius: 16,
      life: COMBAT_CONSTANTS.impulseLife,
      maxLife: COMBAT_CONSTANTS.impulseLife,
      consumed: false
    }
  };
}

export function stepImpulseWaves(
  waves: ImpulseWave[],
  dt: number,
  boundsWidth: number,
  boundsHeight: number
): ImpulseWave[] {
  const safeDt = Math.min(Math.max(dt, 0), 0.05);
  const out: ImpulseWave[] = [];
  for (const w of waves) {
    if (w.consumed) continue;
    const x = w.x + w.vx * safeDt;
    const y = w.y + w.vy * safeDt;
    const life = w.life - safeDt;
    if (life > 0 && x >= -24 && x <= boundsWidth + 24 && y >= -24 && y <= boundsHeight + 24) {
      out.push({ ...w, x, y, life });
    }
  }
  return out;
}
