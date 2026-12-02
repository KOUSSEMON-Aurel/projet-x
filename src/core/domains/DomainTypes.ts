import type { MathProperty } from '../combat/PropertySystem';

/**
 * Core founder domains + Origin.
 * DomainId is intentionally extensible for post-V1 domains (logic, probability, complex, topology).
 */
export type CoreDomainId = 'origin' | 'algebra' | 'geometry' | 'sequences' | 'analysis';
export type DomainId = CoreDomainId | (string & {});

export const FOUNDER_DOMAINS: readonly CoreDomainId[] = [
  'algebra',
  'geometry',
  'sequences',
  'analysis'
] as const;

export type ParallaxMotif =
  | 'origin-seal'
  | 'algebra-scales'
  | 'geometry-compass'
  | 'sequences-spiral'
  | 'analysis-waves';

export type EpureStyle =
  | 'none'
  | 'algebra-brackets'
  | 'geometry-compass'
  | 'sequences-echo'
  | 'analysis-tangent';

export interface DomainMetadata {
  id: CoreDomainId;
  label: string;
  /** Strict 1C palette: single signature accent color per domain */
  accentHex: number;
  accentCss: string;
  /** Soft consonant scale in MIDI notes (quantized 7C audio) */
  scaleMidi: readonly number[];
  /** Root triad MIDI notes for Axiom Wave / boss victory resolved chord */
  resolvedChordMidi: readonly number[];
  parallaxMotif: ParallaxMotif;
  epureStyle: EpureStyle;
  properties: readonly MathProperty[];
}

export const CHALK_WHITE_HEX = 0xf2f5fa;
export const CHALK_WHITE_CSS = '#F2F5FA';
export const INK_BG_HEX = 0x07090f;
export const INK_BG_CSS = '#07090F';

export const DOMAIN_REGISTRY: Record<CoreDomainId, DomainMetadata> = {
  origin: {
    id: 'origin',
    label: 'L’Origine',
    accentHex: 0xe6ecf5,
    accentCss: '#E6ECF5',
    // D Dorian pentatonic (D4, E4, F4, A4, C5)
    scaleMidi: [62, 64, 65, 69, 72],
    resolvedChordMidi: [50, 62, 69, 74, 78],
    parallaxMotif: 'origin-seal',
    epureStyle: 'none',
    properties: []
  },
  algebra: {
    id: 'algebra',
    label: 'Algèbre',
    accentHex: 0xe6c67a,
    accentCss: '#E6C67A',
    // F Major / Lydian warm pentatonic (F4, G4, A4, C5, D5)
    scaleMidi: [65, 67, 69, 72, 74],
    resolvedChordMidi: [53, 65, 69, 72, 76],
    parallaxMotif: 'algebra-scales',
    epureStyle: 'algebra-brackets',
    properties: ['invert', 'balance']
  },
  geometry: {
    id: 'geometry',
    label: 'Géométrie',
    accentHex: 0x6ec6e6,
    accentCss: '#6EC6E6',
    // C Dorian pentatonic (C4, D4, Eb4, G4, Bb4)
    scaleMidi: [60, 62, 63, 67, 70],
    resolvedChordMidi: [48, 60, 67, 72, 74],
    parallaxMotif: 'geometry-compass',
    epureStyle: 'geometry-compass',
    properties: ['mirror', 'rotate90']
  },
  sequences: {
    id: 'sequences',
    label: 'Suites',
    accentHex: 0xe0846c,
    accentCss: '#E0846C',
    // G Pentatonic (G4, A4, B4, D5, E5)
    scaleMidi: [67, 69, 71, 74, 76],
    resolvedChordMidi: [55, 67, 71, 74, 79],
    parallaxMotif: 'sequences-spiral',
    epureStyle: 'sequences-echo',
    properties: ['split']
  },
  analysis: {
    id: 'analysis',
    label: 'Analyse & Fonctions',
    accentHex: 0x6ed6a8,
    accentCss: '#6ED6A8',
    // E Minor pentatonic (E4, G4, A4, B4, D5)
    scaleMidi: [64, 67, 69, 71, 74],
    resolvedChordMidi: [52, 64, 67, 71, 76],
    parallaxMotif: 'analysis-waves',
    epureStyle: 'analysis-tangent',
    properties: ['tangent']
  }
};

export function getDomainMeta(domain: DomainId): DomainMetadata {
  if (domain in DOMAIN_REGISTRY) {
    return DOMAIN_REGISTRY[domain as CoreDomainId];
  }
  return DOMAIN_REGISTRY.origin;
}

export function midiToHz(midi: number): number {
  return 440 * Math.pow(2, (midi - 69) / 12);
}

/**
 * Returns a soft, harmonically quantized frequency in Hz locked to the active domain's scale.
 */
export function getScaleFrequency(
  domain: DomainId,
  degree: number,
  octaveOffset = 0
): number {
  const scale = getDomainMeta(domain).scaleMidi;
  const len = scale.length;
  const wrapped = ((Math.floor(degree) % len) + len) % len;
  const extraOctave = Math.floor(Math.floor(degree) / len);
  const midi = scale[wrapped] + (octaveOffset + extraOctave) * 12;
  return midiToHz(midi);
}
