import type { Vec2 } from '../math/symmetry';

export interface RectPlatform {
  id: string;
  x: number;
  y: number;
  width: number;
  height: number;
  kind?: 'solid' | 'hazard';
}

export interface CurveSegment {
  p0: Vec2;
  p1: Vec2;
}

export interface CurveSpec {
  id: string;
  kind: 'parabola' | 'sine';
  xStart: number;
  xEnd: number;
  yBase: number;
  /** Positive = curves upward (smaller Y) at peak/crest in screen coords */
  amplitude: number;
  /** Used by 'sine' */
  period?: number;
  steps: number;
}

/**
 * Samples a parabola y(x) = yBase - amplitude * (1 - u^2), u in [-1, 1],
 * into connected linear segments for the custom character controller.
 */
export function sampleParabola(
  xStart: number,
  xEnd: number,
  yBase: number,
  amplitude: number,
  steps: number
): CurveSegment[] {
  const count = Math.max(2, steps);
  const points: Vec2[] = [];
  for (let i = 0; i <= count; i++) {
    const t = i / count;
    const x = xStart + (xEnd - xStart) * t;
    const u = t * 2 - 1;
    const y = yBase - amplitude * (1 - u * u);
    points.push({ x, y });
  }
  return pointsToSegments(points);
}

/**
 * Samples a sine wave y(x) = yBase - amplitude * sin(2 * pi * (x - xStart) / period).
 */
export function sampleSine(
  xStart: number,
  xEnd: number,
  yBase: number,
  amplitude: number,
  period: number,
  steps: number
): CurveSegment[] {
  const count = Math.max(2, steps);
  const safePeriod = period > 0 ? period : Math.max(1, xEnd - xStart);
  const points: Vec2[] = [];
  for (let i = 0; i <= count; i++) {
    const t = i / count;
    const x = xStart + (xEnd - xStart) * t;
    const y = yBase - amplitude * Math.sin((2 * Math.PI * (x - xStart)) / safePeriod);
    points.push({ x, y });
  }
  return pointsToSegments(points);
}

export function buildCurveSegments(spec: CurveSpec): CurveSegment[] {
  if (spec.kind === 'parabola') {
    return sampleParabola(spec.xStart, spec.xEnd, spec.yBase, spec.amplitude, spec.steps);
  }
  return sampleSine(spec.xStart, spec.xEnd, spec.yBase, spec.amplitude, spec.period ?? 160, spec.steps);
}

function pointsToSegments(points: Vec2[]): CurveSegment[] {
  const segments: CurveSegment[] = [];
  for (let i = 0; i < points.length - 1; i++) {
    segments.push({ p0: points[i], p1: points[i + 1] });
  }
  return segments;
}

/**
 * Returns the interpolated Y on a segment at coordinate x, or null if x is outside the segment.
 */
export function getSegmentYAtX(segment: CurveSegment, x: number): number | null {
  const minX = Math.min(segment.p0.x, segment.p1.x);
  const maxX = Math.max(segment.p0.x, segment.p1.x);
  if (x < minX || x > maxX) {
    return null;
  }
  const dx = segment.p1.x - segment.p0.x;
  if (Math.abs(dx) < 1e-6) {
    return Math.min(segment.p0.y, segment.p1.y);
  }
  const t = (x - segment.p0.x) / dx;
  return segment.p0.y + (segment.p1.y - segment.p0.y) * t;
}

export function rectsOverlap(
  ax: number,
  ay: number,
  aw: number,
  ah: number,
  bx: number,
  by: number,
  bw: number,
  bh: number
): boolean {
  return ax < bx + bw && ax + aw > bx && ay < by + bh && ay + ah > by;
}
