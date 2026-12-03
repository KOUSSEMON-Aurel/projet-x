import {
  getDomainMeta,
  getScaleFrequency,
  midiToHz,
  type CoreDomainId
} from '../../core/domains/DomainTypes';

const IMPACT_COOLDOWN_MS = 60;
const MAX_ENEMY_VOICES = 2;

/**
 * 7C + P3 — Soft, Harmonically Quantized Procedural Web Audio Engine
 * - Warm filtered timbres only (felted piano, dry wood/marimba, chalk brush, round sub-bass)
 * - Soft domain-tuned filtered harmonic ambient drone (gain ~0.036) that fades gracefully during
 *   the 450ms respiratory silence of playAxiomClimax()!
 * - Strict anti-fatigue guardrails: 60ms impact cooldown, max 2 concurrent enemy rhythmic layers.
 */
export class MathAudioEngine {
  private ctx: AudioContext | null = null;
  private activeDomain: CoreDomainId = 'origin';
  private lastImpactMs = 0;
  private activeEnemyVoices = 0;
  private stepCounter = 0;
  private mutedUntilTime = 0;

  // P3 Soft filtered harmonic ambient pad
  private droneRootOsc: OscillatorNode | null = null;
  private droneFifthOsc: OscillatorNode | null = null;
  private droneGain: GainNode | null = null;

  setDomain(domain: CoreDomainId): void {
    this.activeDomain = domain;
    if (this.ctx && this.droneRootOsc && this.droneFifthOsc) {
      const rootHz = getScaleFrequency(domain, 0, -2);
      const fifthHz = rootHz * 1.5;
      const t = this.ctx.currentTime;
      this.droneRootOsc.frequency.setTargetAtTime(rootHz, t, 0.45);
      this.droneFifthOsc.frequency.setTargetAtTime(fifthHz, t, 0.45);
    }
  }

  unlock(): void {
    if (this.ctx) {
      if (this.ctx.state === 'suspended') {
        void this.ctx.resume();
      }
      this.ensureAmbientPad();
      return;
    }
    const AudioCtx =
      window.AudioContext ||
      (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
    if (AudioCtx) {
      this.ctx = new AudioCtx();
      this.ensureAmbientPad();
    }
  }

  private ensureAmbientPad(): void {
    if (!this.ctx || this.droneRootOsc) return;
    const t0 = this.ctx.currentTime;
    const rootHz = getScaleFrequency(this.activeDomain, 0, -2);

    const filter = this.ctx.createBiquadFilter();
    filter.type = 'lowpass';
    filter.frequency.setValueAtTime(240, t0);

    const gain = this.ctx.createGain();
    gain.gain.setValueAtTime(0.0001, t0);
    gain.gain.linearRampToValueAtTime(0.036, t0 + 1.4);

    const osc1 = this.ctx.createOscillator();
    osc1.type = 'sine';
    osc1.frequency.setValueAtTime(rootHz, t0);

    const osc2 = this.ctx.createOscillator();
    osc2.type = 'sine';
    osc2.frequency.setValueAtTime(rootHz * 1.5, t0);
    const fifthGain = this.ctx.createGain();
    fifthGain.gain.setValueAtTime(0.45, t0);

    osc1.connect(filter);
    osc2.connect(fifthGain);
    fifthGain.connect(filter);
    filter.connect(gain);
    gain.connect(this.ctx.destination);

    osc1.start(t0);
    osc2.start(t0);

    this.droneRootOsc = osc1;
    this.droneFifthOsc = osc2;
    this.droneGain = gain;
  }

  stopAmbient(): void {
    if (!this.ctx || !this.droneGain) return;
    const t = this.ctx.currentTime;
    this.droneGain.gain.cancelScheduledValues(t);
    this.droneGain.gain.setTargetAtTime(0.0001, t, 0.15);
  }

  private ready(): AudioContext | null {
    if (!this.ctx || this.ctx.state !== 'running') return null;
    if (this.ctx.currentTime < this.mutedUntilTime) return null;
    return this.ctx;
  }

  private playFeltedPiano(freq: number, volume: number, duration: number, startOffset = 0): void {
    const ctx = this.ctx;
    if (!ctx || ctx.state !== 'running') return;
    const t0 = ctx.currentTime + startOffset;

    const filter = ctx.createBiquadFilter();
    filter.type = 'lowpass';
    filter.frequency.setValueAtTime(Math.min(1400, freq * 3.2), t0);
    filter.frequency.exponentialRampToValueAtTime(Math.max(260, freq * 1.4), t0 + duration);

    const gain = ctx.createGain();
    gain.gain.setValueAtTime(0.0001, t0);
    gain.gain.linearRampToValueAtTime(volume, t0 + 0.014);
    gain.gain.exponentialRampToValueAtTime(0.0001, t0 + duration);

    const osc1 = ctx.createOscillator();
    osc1.type = 'sine';
    osc1.frequency.setValueAtTime(freq, t0);

    const osc2 = ctx.createOscillator();
    osc2.type = 'triangle';
    osc2.frequency.setValueAtTime(freq * 2, t0);
    const overtoneGain = ctx.createGain();
    overtoneGain.gain.setValueAtTime(0.16, t0);

    osc1.connect(filter);
    osc2.connect(overtoneGain);
    overtoneGain.connect(filter);
    filter.connect(gain);
    gain.connect(ctx.destination);

    osc1.start(t0);
    osc2.start(t0);
    osc1.stop(t0 + duration + 0.02);
    osc2.stop(t0 + duration + 0.02);
  }

  private playDryWood(freq: number, volume: number, duration: number): void {
    const ctx = this.ready();
    if (!ctx) return;
    const t0 = ctx.currentTime;

    const osc = ctx.createOscillator();
    osc.type = 'triangle';
    osc.frequency.setValueAtTime(freq, t0);

    const filter = ctx.createBiquadFilter();
    filter.type = 'bandpass';
    filter.frequency.setValueAtTime(freq * 1.6, t0);
    filter.Q.setValueAtTime(2.2, t0);

    const gain = ctx.createGain();
    gain.gain.setValueAtTime(0.0001, t0);
    gain.gain.linearRampToValueAtTime(volume, t0 + 0.006);
    gain.gain.exponentialRampToValueAtTime(0.0001, t0 + duration);

    osc.connect(filter);
    filter.connect(gain);
    gain.connect(ctx.destination);

    osc.start(t0);
    osc.stop(t0 + duration + 0.01);
  }

  private playChalkBrush(volume: number, duration: number, centerHz = 2200): void {
    const ctx = this.ready();
    if (!ctx) return;
    const sampleCount = Math.max(1, Math.floor(ctx.sampleRate * duration));
    const buffer = ctx.createBuffer(1, sampleCount, ctx.sampleRate);
    const data = buffer.getChannelData(0);
    for (let i = 0; i < sampleCount; i++) {
      data[i] = (Math.random() * 2 - 1) * Math.sin((i / sampleCount) * Math.PI);
    }

    const src = ctx.createBufferSource();
    src.buffer = buffer;

    const filter = ctx.createBiquadFilter();
    filter.type = 'bandpass';
    filter.frequency.setValueAtTime(centerHz, ctx.currentTime);
    filter.Q.setValueAtTime(1.4, ctx.currentTime);

    const gain = ctx.createGain();
    gain.gain.setValueAtTime(volume, ctx.currentTime);
    gain.gain.exponentialRampToValueAtTime(0.0001, ctx.currentTime + duration);

    src.connect(filter);
    filter.connect(gain);
    gain.connect(ctx.destination);
    src.start();
  }

  private playRoundBass(freq: number, volume: number, duration: number, startOffset = 0): void {
    const ctx = this.ctx;
    if (!ctx || ctx.state !== 'running') return;
    const t0 = ctx.currentTime + startOffset;

    const osc = ctx.createOscillator();
    osc.type = 'sine';
    osc.frequency.setValueAtTime(freq * 1.15, t0);
    osc.frequency.exponentialRampToValueAtTime(freq, t0 + 0.07);

    const gain = ctx.createGain();
    gain.gain.setValueAtTime(0.0001, t0);
    gain.gain.linearRampToValueAtTime(volume, t0 + 0.012);
    gain.gain.exponentialRampToValueAtTime(0.0001, t0 + duration);

    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.start(t0);
    osc.stop(t0 + duration + 0.02);
  }

  private allowImpact(): boolean {
    const now = performance.now();
    if (now - this.lastImpactMs < IMPACT_COOLDOWN_MS) return false;
    this.lastImpactMs = now;
    return true;
  }

  jump(): void {
    this.playDryWood(getScaleFrequency(this.activeDomain, 2, 0), 0.055, 0.11);
  }

  land(): void {
    this.playDryWood(getScaleFrequency(this.activeDomain, 0, -1), 0.04, 0.08);
  }

  dash(): void {
    this.playChalkBrush(0.06, 0.13, 2400);
  }

  slash(comboStep: 0 | 1 | 2): void {
    this.playChalkBrush(0.055 + comboStep * 0.015, 0.09, 2000 + comboStep * 350);
  }

  impact(comboStep: 0 | 1 | 2): void {
    if (!this.allowImpact()) return;
    const ctx = this.ready();
    if (!ctx) return;
    this.playDryWood(getScaleFrequency(this.activeDomain, comboStep + 1, 0), 0.09, 0.14);
    this.playRoundBass(getScaleFrequency(this.activeDomain, 0, -2), 0.08, 0.14);
  }

  parryAbsorb(): void {
    const ctx = this.ready();
    if (!ctx) return;
    this.playFeltedPiano(getScaleFrequency(this.activeDomain, 2, 0), 0.1, 0.36);
    this.playFeltedPiano(getScaleFrequency(this.activeDomain, 4, 1), 0.085, 0.48, 0.055);
    this.playRoundBass(getScaleFrequency(this.activeDomain, 0, -2), 0.11, 0.24);
  }

  impulse(): void {
    if (!this.allowImpact()) return;
    const ctx = this.ready();
    if (!ctx) return;
    this.playFeltedPiano(getScaleFrequency(this.activeDomain, 3, 0), 0.095, 0.28);
    this.playChalkBrush(0.05, 0.1, 2600);
  }

  /** P2 — Crisp magnetic lock snap when Boss L'Équation Souveraine finishes 1.4s assembly */
  bossAssemblyLock(): void {
    const ctx = this.ready();
    if (!ctx) return;
    this.playRoundBass(getScaleFrequency(this.activeDomain, 0, -2), 0.14, 0.55);
    this.playFeltedPiano(getScaleFrequency(this.activeDomain, 0, 0), 0.095, 0.65);
    this.playFeltedPiano(getScaleFrequency(this.activeDomain, 3, 0), 0.085, 0.72, 0.04);
  }

  /** P2 — Resonant '= 0' Mathematical Annihilation chord */
  annihilationZero(): void {
    const ctx = this.ready();
    if (!ctx) return;
    this.playRoundBass(getScaleFrequency(this.activeDomain, 0, -2), 0.13, 0.38);
    this.playFeltedPiano(getScaleFrequency(this.activeDomain, 0, 1), 0.1, 0.48);
    this.playFeltedPiano(getScaleFrequency(this.activeDomain, 4, 1), 0.08, 0.56, 0.045);
  }

  construct(): void {
    const ctx = this.ready();
    if (!ctx) return;
    this.playFeltedPiano(getScaleFrequency(this.activeDomain, 0, 0), 0.09, 0.55);
    this.playFeltedPiano(getScaleFrequency(this.activeDomain, 2, 0), 0.08, 0.6, 0.06);
    this.playFeltedPiano(getScaleFrequency(this.activeDomain, 4, 0), 0.075, 0.65, 0.12);
    this.playChalkBrush(0.05, 0.18, 1900);
  }

  mechanismPulse(): void {
    if (!this.allowImpact()) return;
    const f = getScaleFrequency(this.activeDomain, this.stepCounter++ % 5, 0);
    this.playDryWood(f, 0.07, 0.16);
  }

  enemyPulse(isBoss = false): void {
    const ctx = this.ready();
    if (!ctx || this.activeEnemyVoices >= MAX_ENEMY_VOICES) return;
    this.activeEnemyVoices++;
    const degree = isBoss ? 0 : 1;
    const freq = getScaleFrequency(this.activeDomain, degree, isBoss ? -2 : -1);
    this.playRoundBass(freq, isBoss ? 0.11 : 0.065, 0.22);
    window.setTimeout(() => {
      this.activeEnemyVoices = Math.max(0, this.activeEnemyVoices - 1);
    }, 230);
  }

  hurt(): void {
    const ctx = this.ready();
    if (!ctx) return;
    this.playRoundBass(92, 0.13, 0.24);
    this.playChalkBrush(0.06, 0.12, 950);
  }

  uiTick(): void {
    this.playDryWood(getScaleFrequency(this.activeDomain, 4, 0), 0.045, 0.07);
  }

  /**
   * 7C + P3 Climax: fades ambient drone to pure silence for 450ms -> shimmering resolved chord!
   */
  playAxiomClimax(domain: CoreDomainId): void {
    if (!this.ctx || this.ctx.state !== 'running') return;
    const t = this.ctx.currentTime;
    this.mutedUntilTime = t + 0.45;

    if (this.droneGain) {
      this.droneGain.gain.cancelScheduledValues(t);
      this.droneGain.gain.linearRampToValueAtTime(0.0001, t + 0.06);
      this.droneGain.gain.setValueAtTime(0.0001, t + 0.48);
      this.droneGain.gain.linearRampToValueAtTime(0.036, t + 1.8);
    }

    const chord = getDomainMeta(domain).resolvedChordMidi;
    chord.forEach((midi, idx) => {
      const delay = 0.46 + idx * 0.065;
      if (idx === 0) {
        this.playRoundBass(midiToHz(midi), 0.13, 1.35, delay);
      } else {
        this.playFeltedPiano(midiToHz(midi), 0.085, 1.45, delay);
      }
    });
  }
}
