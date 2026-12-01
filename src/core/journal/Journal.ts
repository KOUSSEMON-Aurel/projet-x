export type JournalEntryId =
  | 'symmetry'
  | 'curves'
  | 'rotation'
  | 'translation'
  | 'probability'
  | 'scale'
  | 'mirror_enemy'
  | 'mirror_boss'
  | 'boss_sequence'
  | 'boss_croupier'
  | 'boss_graph';

export interface JournalEntry {
  id: JournalEntryId;
  title: string;
  intuitiveRule: string;
  mathNote: string;
}

export const JOURNAL_CATALOG: Record<JournalEntryId, JournalEntry> = {
  symmetry: {
    id: 'symmetry',
    title: 'Reflet d’Axe',
    intuitiveRule: 'Proche d’une ligne pointillée, X bascule exactement de l’autre côté.',
    mathNote: 'Symétrie orthogonale : x’ = 2a − x (ou y’ = 2b − y).'
  },
  curves: {
    id: 'curves',
    title: 'Sols Courbes',
    intuitiveRule: 'Les lignes vertes portent X le long de leur pente, sans glisser.',
    mathNote: 'Parabole y = a(x − h)² + k et sinusoïde y = A·sin(ωx).'
  },
  rotation: {
    id: 'rotation',
    title: 'Quart de Tour',
    intuitiveRule: 'Les blocs ambre pivotent de 90° autour de leur centre quand X les active.',
    mathNote: 'Rotation plane d’angle π/2 autour d’un point fixe.'
  },
  translation: {
    id: 'translation',
    title: 'Pas Régulier',
    intuitiveRule: 'Les blocs cyan glissent d’un pas constant pour prolonger le chemin.',
    mathNote: 'Suite arithmétique / translation : P(n+1) = P(n) + v.'
  },
  probability: {
    id: 'probability',
    title: 'Lecture des Chances',
    intuitiveRule: 'Les dalles instables affichent leur taux de sécurité et suivent un rythme lisible.',
    mathNote: 'Loi périodique de probabilité p ∈ [0, 1].'
  },
  scale: {
    id: 'scale',
    title: 'Homothétie',
    intuitiveRule: 'Les blocs émeraude doublent ou réduisent leur taille autour de leur centre.',
    mathNote: 'Homothétie de rapport k ∈ {1, 2}.'
  },
  mirror_enemy: {
    id: 'mirror_enemy',
    title: 'Créature Miroir',
    intuitiveRule: 'Elle copie chacun de tes pas à l’envers.',
    mathNote: 'Déplacement conjugué par réflexion axiale.'
  },
  mirror_boss: {
    id: 'mirror_boss',
    title: 'Le Miroir (Zone 1)',
    intuitiveRule: 'Esquive son élan symétrique, puis frappe pendant sa pause.',
    mathNote: 'Invariant de symétrie brisé en phase de vulnérabilité.'
  },
  boss_sequence: {
    id: 'boss_sequence',
    title: 'Gardien de la Suite (Zone 2)',
    intuitiveRule: 'Ses bonds suivent 1, 1, 2, 3 puis il s’arrête net.',
    mathNote: 'Progression de type Fibonacci.'
  },
  boss_croupier: {
    id: 'boss_croupier',
    title: 'Le Croupier (Zone 3)',
    intuitiveRule: 'Lis son dé : impair = charge, pair = ouverture.',
    mathNote: 'Parité sur l’ensemble {1, 2, 3, 4, 5, 6}.'
  },
  boss_graph: {
    id: 'boss_graph',
    title: 'Le Grand Graphe (Zone 4)',
    intuitiveRule: 'Il ondule et se fige aux sommets de sa courbe.',
    mathNote: 'Extremums locaux d’une fonction sinusoïdale.'
  }
};
