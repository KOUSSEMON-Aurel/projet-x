export interface Vec2 {
  x: number;
  y: number;
}

export type SymmetryAxis =
  | { kind: 'vertical'; x: number }
  | { kind: 'horizontal'; y: number };

/**
 * Reflects a 2D point across a vertical or horizontal symmetry axis.
 */
export function reflectPoint(point: Vec2, axis: SymmetryAxis): Vec2 {
  if (axis.kind === 'vertical') {
    return { x: 2 * axis.x - point.x, y: point.y };
  }
  return { x: point.x, y: 2 * axis.y - point.y };
}
