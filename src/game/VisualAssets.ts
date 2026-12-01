import Phaser from 'phaser';

export function preloadBlenderSprites(scene: Phaser.Scene): void {
  if (!scene.textures.exists('hero-x')) {
    scene.load.spritesheet('hero-x', './assets/sprites/hero-x.png', {
      frameWidth: 64,
      frameHeight: 64
    });
  }
  if (!scene.textures.exists('enemy-mirror')) {
    scene.load.spritesheet('enemy-mirror', './assets/sprites/enemy-mirror.png', {
      frameWidth: 64,
      frameHeight: 64
    });
  }
  if (!scene.textures.exists('enemy-sentinel')) {
    scene.load.spritesheet('enemy-sentinel', './assets/sprites/enemy-sentinel.png', {
      frameWidth: 64,
      frameHeight: 64
    });
  }
  if (!scene.textures.exists('boss-mirror')) {
    scene.load.spritesheet('boss-mirror', './assets/sprites/boss-mirror.png', {
      frameWidth: 96,
      frameHeight: 96
    });
  }
}

export function initVisualAssets(scene: Phaser.Scene): void {
  for (const key of ['hero-x', 'enemy-mirror', 'enemy-sentinel', 'boss-mirror']) {
    if (scene.textures.exists(key)) {
      scene.textures.get(key).setFilter(Phaser.Textures.FilterMode.NEAREST);
    }
  }

  registerAnimations(scene);
  buildProceduralTextures(scene);
}

function registerAnimations(scene: Phaser.Scene): void {
  const anims = scene.anims;
  const ensure = (cfg: Phaser.Types.Animations.Animation): void => {
    if (cfg.key && !anims.exists(cfg.key)) {
      anims.create(cfg);
    }
  };

  ensure({
    key: 'x-idle',
    frames: anims.generateFrameNumbers('hero-x', { start: 0, end: 3 }),
    frameRate: 6,
    repeat: -1
  });
  ensure({
    key: 'x-run',
    frames: anims.generateFrameNumbers('hero-x', { start: 4, end: 7 }),
    frameRate: 12,
    repeat: -1
  });
  ensure({
    key: 'x-jump',
    frames: [{ key: 'hero-x', frame: 8 }],
    frameRate: 1
  });
  ensure({
    key: 'x-fall',
    frames: [{ key: 'hero-x', frame: 9 }],
    frameRate: 1
  });
  ensure({
    key: 'x-dash',
    frames: [{ key: 'hero-x', frame: 10 }],
    frameRate: 1
  });
  ensure({
    key: 'x-attack',
    frames: [{ key: 'hero-x', frame: 11 }],
    frameRate: 1
  });

  ensure({
    key: 'mirror-idle',
    frames: anims.generateFrameNumbers('enemy-mirror', { start: 0, end: 5 }),
    frameRate: 8,
    repeat: -1
  });
  ensure({
    key: 'sentinel-idle',
    frames: anims.generateFrameNumbers('enemy-sentinel', { start: 0, end: 5 }),
    frameRate: 8,
    repeat: -1
  });

  ensure({
    key: 'boss-idle',
    frames: anims.generateFrameNumbers('boss-mirror', { start: 0, end: 3 }),
    frameRate: 6,
    repeat: -1
  });
  ensure({
    key: 'boss-telegraph',
    frames: anims.generateFrameNumbers('boss-mirror', { start: 4, end: 5 }),
    frameRate: 10,
    repeat: -1
  });
  ensure({
    key: 'boss-dash',
    frames: [{ key: 'boss-mirror', frame: 6 }],
    frameRate: 1
  });
  ensure({
    key: 'boss-stun',
    frames: [{ key: 'boss-mirror', frame: 7 }],
    frameRate: 1
  });
}

function buildProceduralTextures(scene: Phaser.Scene): void {
  // 1. Chiseled stone ruins tile (32x32)
  if (!scene.textures.exists('tile-ruin')) {
    const tex = scene.textures.createCanvas('tile-ruin', 32, 32);
    if (tex) {
      const ctx = tex.getContext();
      ctx.fillStyle = '#12192b';
      ctx.fillRect(0, 0, 32, 32);

      // Subtle bevel & stone blocks
      ctx.fillStyle = '#1a243d';
      ctx.fillRect(1, 2, 14, 13);
      ctx.fillRect(17, 2, 14, 13);
      ctx.fillRect(0, 17, 7, 14);
      ctx.fillRect(9, 17, 14, 14);
      ctx.fillRect(25, 17, 7, 14);

      // Mortar seams
      ctx.fillStyle = '#090e1a';
      ctx.fillRect(0, 15, 32, 2);
      ctx.fillRect(15, 0, 2, 16);
      ctx.fillRect(7, 16, 2, 16);
      ctx.fillRect(23, 16, 2, 16);

      // Subtle golden/cyan geometric glyph inlay
      ctx.strokeStyle = 'rgba(251, 191, 36, 0.22)';
      ctx.lineWidth = 1;
      ctx.strokeRect(4.5, 5.5, 7, 6);
      ctx.strokeStyle = 'rgba(56, 189, 248, 0.18)';
      ctx.beginPath();
      ctx.moveTo(11, 20);
      ctx.lineTo(16, 28);
      ctx.lineTo(21, 20);
      ctx.stroke();

      // Crisp top highlight
      ctx.fillStyle = '#3b4d78';
      ctx.fillRect(0, 0, 32, 2);
      tex.refresh();
    }
  }

  // 2. Crystalline hazard spikes (32x16)
  if (!scene.textures.exists('tile-hazard')) {
    const tex = scene.textures.createCanvas('tile-hazard', 32, 16);
    if (tex) {
      const ctx = tex.getContext();
      ctx.fillStyle = 'rgba(244, 63, 94, 0.18)';
      ctx.fillRect(0, 10, 32, 6);
      for (let x = 0; x < 32; x += 8) {
        ctx.fillStyle = '#e11d48';
        ctx.beginPath();
        ctx.moveTo(x, 16);
        ctx.lineTo(x + 4, 2);
        ctx.lineTo(x + 8, 16);
        ctx.closePath();
        ctx.fill();

        ctx.fillStyle = '#fda4af';
        ctx.beginPath();
        ctx.moveTo(x + 2, 16);
        ctx.lineTo(x + 4, 4);
        ctx.lineTo(x + 5, 16);
        ctx.closePath();
        ctx.fill();
      }
      tex.refresh();
    }
  }

  // 3. Particle diamond spark (8x8)
  if (!scene.textures.exists('particle-spark')) {
    const tex = scene.textures.createCanvas('particle-spark', 8, 8);
    if (tex) {
      const ctx = tex.getContext();
      ctx.fillStyle = '#ffffff';
      ctx.beginPath();
      ctx.moveTo(4, 0);
      ctx.lineTo(8, 4);
      ctx.lineTo(4, 8);
      ctx.lineTo(0, 4);
      ctx.closePath();
      ctx.fill();
      tex.refresh();
    }
  }

  // 4. Far sky & mathematical constellation backdrop (960x540)
  if (!scene.textures.exists('bg-far')) {
    const tex = scene.textures.createCanvas('bg-far', 960, 540);
    if (tex) {
      const ctx = tex.getContext();
      const grad = ctx.createLinearGradient(0, 0, 0, 540);
      grad.addColorStop(0, '#040711');
      grad.addColorStop(0.55, '#0b1326');
      grad.addColorStop(1, '#151e38');
      ctx.fillStyle = grad;
      ctx.fillRect(0, 0, 960, 540);

      // Faint geometric rings & coordinate axes
      ctx.strokeStyle = 'rgba(56, 189, 248, 0.06)';
      ctx.lineWidth = 1.5;
      ctx.beginPath();
      ctx.arc(480, 260, 175, 0, Math.PI * 2);
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(480, 260, 260, 0, Math.PI * 2);
      ctx.stroke();

      ctx.strokeStyle = 'rgba(251, 191, 36, 0.05)';
      ctx.beginPath();
      ctx.moveTo(480, 0);
      ctx.lineTo(480, 540);
      ctx.moveTo(0, 260);
      ctx.lineTo(960, 260);
      ctx.stroke();

      // Distant stars
      for (let i = 0; i < 65; i++) {
        const sx = (i * 157) % 960;
        const sy = (i * 97) % 420;
        ctx.fillStyle = i % 5 === 0 ? 'rgba(253, 224, 71, 0.35)' : 'rgba(148, 163, 184, 0.25)';
        ctx.fillRect(sx, sy, i % 3 === 0 ? 2 : 1, i % 3 === 0 ? 2 : 1);
      }
      tex.refresh();
    }
  }

  // 5. Midground ruined arches & monoliths (960x540, tileable horizontally)
  if (!scene.textures.exists('bg-mid')) {
    const tex = scene.textures.createCanvas('bg-mid', 960, 540);
    if (tex) {
      const ctx = tex.getContext();
      ctx.clearRect(0, 0, 960, 540);

      const pillars = [60, 220, 410, 590, 770];
      for (let idx = 0; idx < pillars.length; idx++) {
        const px = pillars[idx];
        const w = 44 + (idx % 2) * 18;
        const top = 95 + (idx % 3) * 45;
        ctx.fillStyle = 'rgba(13, 20, 38, 0.85)';
        ctx.fillRect(px, top, w, 540 - top);
        ctx.strokeStyle = 'rgba(71, 85, 105, 0.28)';
        ctx.lineWidth = 1.5;
        ctx.strokeRect(px, top, w, 540 - top);

        // Golden geometric inlay diamond
        ctx.strokeStyle = 'rgba(251, 191, 36, 0.14)';
        ctx.beginPath();
        ctx.moveTo(px + w / 2, top + 24);
        ctx.lineTo(px + w / 2 + 12, top + 44);
        ctx.lineTo(px + w / 2, top + 64);
        ctx.lineTo(px + w / 2 - 12, top + 44);
        ctx.closePath();
        ctx.stroke();
      }
      tex.refresh();
    }
  }
}
