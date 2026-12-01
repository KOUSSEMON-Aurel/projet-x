/**
 * Minimal procedural Web Audio synthesizer for crisp rule-based sound signatures.
 */
export class SoundFX {
  private ctx: AudioContext | null = null;

  unlock(): void {
    if (!this.ctx && typeof window !== 'undefined') {
      const AudioCtx = window.AudioContext || (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
      if (AudioCtx) {
        this.ctx = new AudioCtx();
      }
    }
    if (this.ctx && this.ctx.state === 'suspended') {
      void this.ctx.resume();
    }
  }

  private tone(freq: number, endFreq: number, duration: number, type: OscillatorType, gainVal = 0.08): void {
    if (!this.ctx || this.ctx.state !== 'running') return;
    const now = this.ctx.currentTime;
    const osc = this.ctx.createOscillator();
    const gain = this.ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(freq, now);
    osc.frequency.exponentialRampToValueAtTime(Math.max(20, endFreq), now + duration);
    gain.gain.setValueAtTime(gainVal, now);
    gain.gain.exponentialRampToValueAtTime(0.001, now + duration);
    osc.connect(gain);
    gain.connect(this.ctx.destination);
    osc.start(now);
    osc.stop(now + duration);
  }

  jump(): void {
    this.tone(240, 520, 0.11, 'triangle', 0.07);
  }

  symmetry(): void {
    this.tone(540, 880, 0.14, 'sine', 0.08);
  }

  rotate(): void {
    this.tone(330, 440, 0.09, 'square', 0.05);
  }

  slash(): void {
    this.tone(420, 140, 0.07, 'sawtooth', 0.05);
  }

  hit(): void {
    this.tone(180, 70, 0.12, 'square', 0.09);
  }

  death(): void {
    this.tone(220, 55, 0.24, 'sawtooth', 0.09);
  }

  portal(): void {
    this.tone(440, 880, 0.22, 'sine', 0.08);
  }

  dash(): void {
    this.tone(320, 620, 0.08, 'triangle', 0.06);
  }

  stele(): void {
    this.tone(440, 660, 0.16, 'sine', 0.08);
  }
}
