import Phaser from 'phaser';

export const MATH_FONT_FAMILY = '"STIX Two Text", "STIX Two Math", "Cambria Math", Georgia, serif';

/**
 * P1 — ProceduralTextureFactory
 * Generates high-resolution, anti-aliased Canvas 2D textures at boot (ZERO PNG files!):
 * - Atmospheric obsidian void gradient backdrop (#0B0F1A -> #04060B)
 * - True smooth multi-stop radial glow sprites for ADD blending (replacing chunky fake-glow lines)
 * - 3x high-DPI mathematical serif typography glyphs (x, a, +, −, =, 0, 2, Σ, ∫, ∞, ◇)
 * - Organic calligraphic teardrop ink droplets & chalk shards (zero soap bubbles!)
 */
export function ensureProceduralTextures(scene: Phaser.Scene): void {
  const tex = scene.textures;

  // 1. Subtle Atmospheric Void Gradient Backdrop (960x540)
  if (!tex.exists('bg-void-gradient')) {
    const ct = tex.createCanvas('bg-void-gradient', 960, 540);
    if (ct) {
      const ctx = ct.context;
      // Vertical atmospheric base
      const vGrad = ctx.createLinearGradient(0, 0, 0, 540);
      vGrad.addColorStop(0, '#090C16');
      vGrad.addColorStop(0.55, '#0B0F1A');
      vGrad.addColorStop(1, '#04060B');
      ctx.fillStyle = vGrad;
      ctx.fillRect(0, 0, 960, 540);

      // Subtle central luminance breathing + soft Hollow Knight vignette at outer corners
      const rGrad = ctx.createRadialGradient(480, 240, 80, 480, 270, 580);
      rGrad.addColorStop(0, 'rgba(22, 30, 52, 0.22)');
      rGrad.addColorStop(0.6, 'rgba(7, 9, 15, 0.05)');
      rGrad.addColorStop(1, 'rgba(2, 3, 7, 0.65)');
      ctx.fillStyle = rGrad;
      ctx.fillRect(0, 0, 960, 540);
      ct.refresh();
    }
  }

  // 2. Smooth Radial Glow Textures (128x128) for true soft ADD lighting
  const makeRadialGlow = (key: string, r: number, g: number, b: number): void => {
    if (tex.exists(key)) return;
    const ct = tex.createCanvas(key, 128, 128);
    if (!ct) return;
    const ctx = ct.context;
    const grad = ctx.createRadialGradient(64, 64, 0, 64, 64, 64);
    grad.addColorStop(0, `rgba(${r}, ${g}, ${b}, 0.92)`);
    grad.addColorStop(0.24, `rgba(${r}, ${g}, ${b}, 0.42)`);
    grad.addColorStop(0.55, `rgba(${r}, ${g}, ${b}, 0.12)`);
    grad.addColorStop(1, `rgba(${r}, ${g}, ${b}, 0)`);
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, 128, 128);
    ct.refresh();
  };

  makeRadialGlow('radial-glow-white', 242, 245, 250);
  makeRadialGlow('radial-glow-gold', 230, 198, 122);
  makeRadialGlow('radial-glow-cyan', 110, 198, 230);

  // 3. Stretched Chalk Ledge Glow (128x32)
  if (!tex.exists('chalk-edge-glow')) {
    const ct = tex.createCanvas('chalk-edge-glow', 128, 32);
    if (ct) {
      const ctx = ct.context;
      const grad = ctx.createLinearGradient(0, 0, 0, 32);
      grad.addColorStop(0, 'rgba(242, 245, 250, 0)');
      grad.addColorStop(0.35, 'rgba(242, 245, 250, 0.14)');
      grad.addColorStop(0.5, 'rgba(242, 245, 250, 0.42)');
      grad.addColorStop(0.65, 'rgba(242, 245, 250, 0.14)');
      grad.addColorStop(1, 'rgba(242, 245, 250, 0)');
      ctx.fillStyle = grad;
      ctx.fillRect(0, 0, 128, 32);
      ct.refresh();
    }
  }

  // 4. 3x High-Resolution Mathematical Serif Typography Glyphs (128x128)
  const makeGlyph = (
    key: string,
    char: string,
    color: string,
    glowColor: string,
    italic: boolean,
    fontSize = 86
  ): void => {
    if (tex.exists(key)) return;
    const ct = tex.createCanvas(key, 128, 128);
    if (!ct) return;
    const ctx = ct.context;
    ctx.clearRect(0, 0, 128, 128);
    ctx.font = `${italic ? 'italic ' : ''}600 ${fontSize}px ${MATH_FONT_FAMILY}`;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.shadowColor = glowColor;
    ctx.shadowBlur = 12;
    ctx.fillStyle = color;
    ctx.fillText(char, 64, 67);
    // Crisp second pass with no shadow for razor-sharp serif edges
    ctx.shadowBlur = 0;
    ctx.fillText(char, 64, 67);
    ct.refresh();
  };

  makeGlyph('glyph-x', 'x', '#F2F5FA', 'rgba(242,245,250,0.45)', true, 90);
  makeGlyph('glyph-a', 'a', '#F2F5FA', 'rgba(242,245,250,0.45)', true, 88);
  makeGlyph('glyph-plus', '+', '#F2F5FA', 'rgba(242,245,250,0.45)', false, 92);
  makeGlyph('glyph-minus', '−', '#F2F5FA', 'rgba(242,245,250,0.45)', false, 94);
  makeGlyph('glyph-minus-gold', '−', '#E6C67A', 'rgba(230,198,122,0.55)', false, 94);
  makeGlyph('glyph-plus-gold', '+', '#E6C67A', 'rgba(230,198,122,0.55)', false, 92);
  makeGlyph('glyph-eq', '=', '#F2F5FA', 'rgba(230,198,122,0.45)', false, 96);
  makeGlyph('glyph-eq-gold', '=', '#E6C67A', 'rgba(230,198,122,0.55)', false, 96);
  makeGlyph('glyph-2', '2', '#F2F5FA', 'rgba(230,198,122,0.4)', false, 82);
  makeGlyph('glyph-0', '0', '#F2F5FA', 'rgba(230,198,122,0.7)', false, 96);
  makeGlyph('glyph-sigma', 'Σ', '#F2F5FA', 'rgba(242,245,250,0.4)', false, 86);
  makeGlyph('glyph-int', '∫', '#F2F5FA', 'rgba(242,245,250,0.4)', true, 92);
  makeGlyph('glyph-inf', '∞', '#F2F5FA', 'rgba(242,245,250,0.4)', false, 84);

  // 5. Organic Calligraphic Ink Teardrop Particle (32x32 — zero soap bubbles!)
  if (!tex.exists('particle-ink-drop')) {
    const ct = tex.createCanvas('particle-ink-drop', 32, 32);
    if (ct) {
      const ctx = ct.context;
      ctx.beginPath();
      ctx.moveTo(16, 3);
      ctx.bezierCurveTo(21, 13, 24, 20, 21, 26);
      ctx.bezierCurveTo(18, 30, 14, 30, 11, 26);
      ctx.bezierCurveTo(8, 20, 11, 13, 16, 3);
      ctx.closePath();
      ctx.fillStyle = '#03050B';
      ctx.fill();
      ctx.strokeStyle = 'rgba(242, 245, 250, 0.38)';
      ctx.lineWidth = 1.4;
      ctx.stroke();
      ct.refresh();
    }
  }

  // 6. Crisp Chalk Dust Mote (16x16)
  if (!tex.exists('particle-void-mote')) {
    const ct = tex.createCanvas('particle-void-mote', 16, 16);
    if (ct) {
      const ctx = ct.context;
      const g = ctx.createRadialGradient(8, 8, 0, 8, 8, 8);
      g.addColorStop(0, 'rgba(242, 245, 250, 0.9)');
      g.addColorStop(0.5, 'rgba(242, 245, 250, 0.25)');
      g.addColorStop(1, 'rgba(242, 245, 250, 0)');
      ctx.fillStyle = g;
      ctx.fillRect(0, 0, 16, 16);
      ct.refresh();
    }
  }
}
