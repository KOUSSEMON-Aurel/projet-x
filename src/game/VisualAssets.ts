import Phaser from 'phaser';

export function preloadPaintedAssets(scene: Phaser.Scene): void {
  const loadPlain = (key: string, base: string): void => {
    if (!scene.textures.exists(key)) {
      scene.load.image(key, `./assets/game/${base}.png`);
    }
  };
  const loadLit = (key: string, base: string): void => {
    if (!scene.textures.exists(key)) {
      scene.load.image(key, [`./assets/game/${base}.png`, `./assets/game/${base}_n.png`]);
    }
  };

  // Backdrop stays unlit so its rich painted light shafts never get a point-light oval artifact
  loadPlain('bg-cathedral', 'bg-cathedral');

  // World stone, props, hero & bosses include tangent-space Sobel normal maps
  loadLit('tile-stone', 'tile-stone');
  loadLit('hero-x-art', 'hero-x');
  loadLit('portal-arch', 'portal-arch');
  loadLit('stele-obelisk', 'stele-obelisk');
  loadLit('altar-shrine', 'altar-shrine');
  loadLit('boss-mirror-art', 'boss-mirror');
  loadLit('boss-sequence-art', 'boss-sequence');
  loadLit('boss-croupier-art', 'boss-croupier');
  loadLit('boss-graph-art', 'boss-graph');
  loadLit('enemy-mirror-art', 'enemy-mirror');
  loadLit('enemy-sentinel-art', 'enemy-sentinel');
}

export function initVisualAssets(scene: Phaser.Scene): void {
  buildAtmosphericTextures(scene);
}

function buildAtmosphericTextures(scene: Phaser.Scene): void {
  // 1. Soft radial spark/ember particle (12x12)
  if (!scene.textures.exists('particle-spark')) {
    const tex = scene.textures.createCanvas('particle-spark', 12, 12);
    if (tex) {
      const ctx = tex.getContext();
      const grad = ctx.createRadialGradient(6, 6, 0.5, 6, 6, 6);
      grad.addColorStop(0, 'rgba(255, 255, 255, 1)');
      grad.addColorStop(0.45, 'rgba(255, 255, 255, 0.7)');
      grad.addColorStop(1, 'rgba(255, 255, 255, 0)');
      ctx.fillStyle = grad;
      ctx.fillRect(0, 0, 12, 12);
      tex.refresh();
    }
  }

  // 2. Crystalline crimson hazard spikes (32x16)
  if (!scene.textures.exists('tile-hazard')) {
    const tex = scene.textures.createCanvas('tile-hazard', 32, 16);
    if (tex) {
      const ctx = tex.getContext();
      ctx.fillStyle = 'rgba(225, 29, 72, 0.22)';
      ctx.fillRect(0, 11, 32, 5);
      for (let x = 0; x < 32; x += 8) {
        ctx.fillStyle = '#9f1239';
        ctx.beginPath();
        ctx.moveTo(x, 16);
        ctx.lineTo(x + 4, 1);
        ctx.lineTo(x + 8, 16);
        ctx.closePath();
        ctx.fill();

        ctx.fillStyle = '#fda4af';
        ctx.beginPath();
        ctx.moveTo(x + 2, 16);
        ctx.lineTo(x + 4, 3);
        ctx.lineTo(x + 5, 16);
        ctx.closePath();
        ctx.fill();
      }
      tex.refresh();
    }
  }

  // 3. Smooth horizontal ground mist (ZERO circular/oval blobs!)
  if (!scene.textures.exists('fog-band')) {
    const tex = scene.textures.createCanvas('fog-band', 512, 128);
    if (tex) {
      const ctx = tex.getContext();
      const grad = ctx.createLinearGradient(0, 0, 0, 128);
      grad.addColorStop(0, 'rgba(56, 189, 248, 0)');
      grad.addColorStop(0.55, 'rgba(56, 189, 248, 0.06)');
      grad.addColorStop(1, 'rgba(125, 211, 252, 0.18)');
      ctx.fillStyle = grad;
      ctx.fillRect(0, 0, 512, 128);
      tex.refresh();
    }
  }

  // 4. Diagonal volumetric light shaft (god ray, 180x540)
  if (!scene.textures.exists('god-ray')) {
    const tex = scene.textures.createCanvas('god-ray', 180, 540);
    if (tex) {
      const ctx = tex.getContext();
      const grad = ctx.createLinearGradient(0, 0, 180, 0);
      grad.addColorStop(0, 'rgba(56, 189, 248, 0)');
      grad.addColorStop(0.5, 'rgba(224, 242, 254, 0.34)');
      grad.addColorStop(1, 'rgba(56, 189, 248, 0)');
      ctx.fillStyle = grad;
      ctx.fillRect(0, 0, 180, 540);

      ctx.globalCompositeOperation = 'destination-in';
      const vgrad = ctx.createLinearGradient(0, 0, 0, 540);
      vgrad.addColorStop(0, 'rgba(255,255,255,0.95)');
      vgrad.addColorStop(0.75, 'rgba(255,255,255,0.35)');
      vgrad.addColorStop(1, 'rgba(255,255,255,0)');
      ctx.fillStyle = vgrad;
      ctx.fillRect(0, 0, 180, 540);
      tex.refresh();
    }
  }

  // 5. Dark gothic foreground pillar silhouette
  if (!scene.textures.exists('fg-pillar')) {
    const tex = scene.textures.createCanvas('fg-pillar', 96, 540);
    if (tex) {
      const ctx = tex.getContext();
      ctx.fillStyle = '#03050c';
      ctx.beginPath();
      ctx.moveTo(16, 0);
      ctx.lineTo(74, 0);
      ctx.lineTo(82, 180);
      ctx.lineTo(70, 320);
      ctx.lineTo(86, 540);
      ctx.lineTo(8, 540);
      ctx.lineTo(22, 340);
      ctx.lineTo(12, 160);
      ctx.closePath();
      ctx.fill();
      tex.refresh();
    }
  }
}
