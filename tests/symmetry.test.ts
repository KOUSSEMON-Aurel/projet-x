import { describe, expect, it } from 'vitest';
import { reflectPoint } from '../src/core/math/symmetry';

describe('reflectPoint', () => {
  it('reflects a point across a vertical axis', () => {
    expect(reflectPoint({ x: 3, y: 5 }, { kind: 'vertical', x: 10 })).toEqual({ x: 17, y: 5 });
  });

  it('reflects a point across a horizontal axis', () => {
    expect(reflectPoint({ x: 4, y: 2 }, { kind: 'horizontal', y: 6 })).toEqual({ x: 4, y: 10 });
  });
});
