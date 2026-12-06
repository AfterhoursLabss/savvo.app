// Original hype soundtrack and SFX for the Savvo promo, synthesised from scratch
// (no samples, no stock music, nothing to license).
//
//   node promo/video/audio/soundtrack.mjs out.wav
//
// Trailer-style pop × orchestral hybrid at 125 BPM in B minor / D major:
// tension build → drop on the logo → orchestral breakdown on privacy → second
// drop on "Savvo noticed" → heartbeat teaser → final drop on the end card.
// SFX are all tonal (no noise sweeps). Times mirror src/promo.html.

import { writeFileSync } from 'node:fs';

// --sfx-only: just the UI sounds (ticks, pops, dings, chimes), to lay over a
// licensed music track (see mux.sh). Every music instrument becomes a no-op.
const SFX_ONLY = process.argv.includes('--sfx-only');
const OUT_PATH = process.argv.slice(2).find((a) => !a.startsWith('--')) || 'soundtrack.wav';

const SR = 48000;
const DUR = 40;
const N = SR * DUR;
const TAU = Math.PI * 2;
const hz = (m) => 440 * Math.pow(2, (m - 69) / 12);
let seed = 11;
const rnd = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296) * 2 - 1;

// Buses: music is ducked by the kick (sidechain pump); drums and SFX are not.
const bus = () => ({ l: new Float32Array(N), r: new Float32Array(N) });
const MUSIC = bus(), DRUMS = bus(), FX = bus(), VERB = bus();
const duck = new Float32Array(N).fill(1);

function out(b, i, v, pan = 0, send = 0) {
  if (i < 0 || i >= N) return;
  const a = (pan + 1) * Math.PI / 4;
  const l = v * Math.cos(a), r = v * Math.sin(a);
  b.l[i] += l; b.r[i] += r;
  if (send) { VERB.l[i] += l * send; VERB.r[i] += r * send; }
}

// ---- DSP helpers ---------------------------------------------------------------

/** Band-limited saw (polyBLEP). Returns a stateful oscillator. */
function saw(freq, phase = Math.random()) {
  let p = phase;
  return (f = freq) => {
    const dt = f / SR;
    p += dt; if (p >= 1) p -= 1;
    let v = 2 * p - 1;
    if (p < dt) { const x = p / dt; v -= x + x - x * x - 1; }
    else if (p > 1 - dt) { const x = (p - 1) / dt; v -= x * x + x + x + 1; }
    return v;
  };
}

/** TPT state-variable low-pass filter. */
function lowpass() {
  let s1 = 0, s2 = 0;
  return (x, fc, q = .7) => {
    const g = Math.tan(Math.PI * Math.min(fc, SR * .45) / SR), k = 1 / q;
    const a1 = 1 / (1 + g * (g + k)), a2 = g * a1, a3 = g * a2;
    const v3 = x - s2, v1 = a1 * s1 + a2 * v3, v2 = s2 + a2 * s1 + a3 * v3;
    s1 = 2 * v1 - s1; s2 = 2 * v2 - s2;
    return v2;
  };
}

const adsr = (t, dur, a, d, s, r) => {
  if (t < 0) return 0;
  if (t < a) return t / a;
  if (t < a + d) return 1 - (1 - s) * (t - a) / d;
  if (t < dur) return s;
  const k = (t - dur) / r;
  return k >= 1 ? 0 : s * (1 - k);
};

// ---- Instruments ----------------------------------------------------------------

/** Supersaw chord (7 detuned saws per note), filter opening with [open]. */
function supersaw(t0, dur, notes, amp, { cut = 3000, cutEnd = cut, q = .8, a = .01, r = .25, b = MUSIC, send = .25, spread = .18 } = {}) {
  if (SFX_ONLY) return;
  const s0 = Math.floor(t0 * SR), len = Math.floor((dur + r) * SR);
  for (const m of notes) {
    for (let v = 0; v < 7; v++) {
      const det = (v - 3) / 3 * spread;            // semitones
      const osc = saw(hz(m + det));
      const lp = lowpass();
      const pan = (v - 3) / 3 * .8;
      for (let k = 0; k < len; k++) {
        const t = k / SR, x = Math.min(1, t / dur);
        const e = adsr(t, dur, a, .05, .85, r);
        const y = lp(osc(), cut + (cutEnd - cut) * x, q);
        out(b, s0 + k, y * e * amp / (notes.length * 2.6), pan, send);
      }
    }
  }
}

/** Brass: saws through a low-pass whose envelope opens fast (stab or swell). */
function brass(t0, dur, notes, amp, { swell = false, send = .45 } = {}) {
  if (SFX_ONLY) return;
  const s0 = Math.floor(t0 * SR), len = Math.floor((dur + .5) * SR);
  for (const m of notes) for (const det of [-.06, 0, .07]) {
    const osc = saw(hz(m + det)), lp = lowpass();
    for (let k = 0; k < len; k++) {
      const t = k / SR;
      const e = swell ? adsr(t, dur, dur * .7, .1, 1, .5) : adsr(t, dur, .012, .15, .55, .35);
      const fc = swell ? 400 + 2600 * Math.min(1, t / dur) : 600 + 3400 * Math.exp(-t * 9);
      out(MUSIC, s0 + k, lp(osc(), fc, .9) * e * amp / (notes.length * 2.2), det * 6, send);
    }
  }
}

/** Staccato / sustained strings: soft saws, gentle filter. */
function strings(t0, dur, m, amp, { send = .5, pan = 0 } = {}) {
  if (SFX_ONLY) return;
  const s0 = Math.floor(t0 * SR), len = Math.floor((dur + .3) * SR);
  for (const det of [-.08, .08]) {
    const osc = saw(hz(m + det)), lp = lowpass();
    for (let k = 0; k < len; k++) {
      const t = k / SR;
      const e = adsr(t, dur, Math.min(.02, dur / 3), .05, .8, .12);
      const vib = 1 + .003 * Math.sin(TAU * 5.5 * t);
      out(MUSIC, s0 + k, lp(osc(hz(m + det) * vib), 2200, .7) * e * amp / 2, pan + det * 3, send);
    }
  }
}

/** Synth lead: saw + detuned saw, plucky filter, dotted-eighth echo. */
function lead(t0, dur, m, amp, { send = .3 } = {}) {
  if (SFX_ONLY) return;
  const s0 = Math.floor(t0 * SR), len = Math.floor((dur + .2) * SR);
  const o1 = saw(hz(m)), o2 = saw(hz(m + .1)), lp = lowpass();
  for (let k = 0; k < len; k++) {
    const t = k / SR;
    const e = adsr(t, dur, .005, .12, .55, .12);
    const y = lp(o1() + .7 * o2(), 900 + 5200 * Math.exp(-t * 14), 1.4) * e * amp;
    for (const [d, g, p] of [[0, 1, 0], [.36, .35, -.5], [.72, .18, .5]]) out(MUSIC, s0 + k + Math.floor(d * SR), y * g, p, send);
  }
}

/** Bass: saw + sub sine through a low-pass, short and punchy. */
function bass(t0, dur, m, amp) {
  if (SFX_ONLY) return;
  const s0 = Math.floor(t0 * SR), len = Math.floor((dur + .05) * SR);
  const o = saw(hz(m)), lp = lowpass();
  for (let k = 0; k < len; k++) {
    const t = k / SR;
    const e = adsr(t, dur, .004, .08, .8, .05);
    const y = .7 * lp(o(), 500 + 900 * Math.exp(-t * 18), 1.1) + .8 * Math.sin(TAU * hz(m) * t);
    out(MUSIC, s0 + k, y * e * amp, 0, 0);
  }
}

/** Kick: punchy pitch-drop sine + click; also writes the sidechain duck. */
function kick(t0, amp = 1, { pump = .65 } = {}) {
  if (SFX_ONLY) return;
  const s0 = Math.floor(t0 * SR), len = Math.floor(.5 * SR);
  let ph = 0;
  for (let k = 0; k < len; k++) {
    const t = k / SR;
    ph += TAU * (46 + 130 * Math.exp(-t * 28)) / SR;
    const click = Math.sin(TAU * 1800 * t) * Math.exp(-t * 400) * .4;
    out(DRUMS, s0 + k, Math.tanh((Math.sin(ph) * Math.exp(-t * 6) + click) * 1.6) * amp, 0, 0);
    const i = s0 + k;
    if (i < N) duck[i] = Math.min(duck[i], 1 - pump * Math.exp(-t / .11));
  }
}

/** Clap: three tight band-passed bursts and a short tail (crisp, not a sweep). */
function clap(t0, amp = .5) {
  if (SFX_ONLY) return;
  for (const [o, g, d] of [[0, .8, .012], [.011, .8, .012], [.022, 1, .12]]) {
    const s0 = Math.floor((t0 + o) * SR), len = Math.floor(d * SR * 3);
    const lp = lowpass(), hp = lowpass();
    for (let k = 0; k < len; k++) {
      const t = k / SR, n = rnd();
      const bp = lp(n, 2600, 1.2) - hp(n, 900, .7);
      out(DRUMS, s0 + k, bp * Math.exp(-t / d) * g * amp * 2.2, 0, .3);
    }
  }
}

/** Metallic hat (808-style square cluster), very short. */
function hat(t0, amp = .12, open = false) {
  if (SFX_ONLY) return;
  const s0 = Math.floor(t0 * SR), len = Math.floor((open ? .25 : .05) * SR);
  const fs = [205, 304, 369, 522, 540, 800].map((f) => f * 9.5);
  const lp = lowpass(), lp2 = lowpass();
  for (let k = 0; k < len; k++) {
    const t = k / SR;
    let v = 0;
    for (const f of fs) v += Math.sign(Math.sin(TAU * f * t));
    v -= lp2(v, 7000, .7);                                  // high-pass
    out(DRUMS, s0 + k, lp(v, 14000, .7) * Math.exp(-t * (open ? 14 : 70)) * amp / 6, .25, 0);
  }
}

/** Timpani: pitched membrane with a little pitch drop. */
function timpani(t0, m, amp = .8) {
  if (SFX_ONLY) return;
  const s0 = Math.floor(t0 * SR), len = Math.floor(1.6 * SR), f = hz(m);
  let ph = 0, ph2 = 0;
  for (let k = 0; k < len; k++) {
    const t = k / SR, drop = 1 + .15 * Math.exp(-t * 20);
    ph += TAU * f * drop / SR; ph2 += TAU * f * 1.5 * drop / SR;
    const v = Math.sin(ph) * Math.exp(-t * 2.2) + .4 * Math.sin(ph2) * Math.exp(-t * 4);
    out(DRUMS, s0 + k, v * amp * Math.min(1, t / .002), 0, .5);
  }
}

/** Big orchestral hit: brass stab + timpani + sub kick + supersaw blast. */
function hit(t0, chord, amp = 1) {
  brass(t0, .5, chord, .9 * amp);
  supersaw(t0, .35, chord.map((m) => m + 12), .7 * amp, { cut: 6000, cutEnd: 1200, r: .6, b: FX, send: .5 });
  timpani(t0, chord[0] - 24, .9 * amp);
  kick(t0, .9 * amp, { pump: .9 });
}

/** Pitched riser ending at t1: supersaw climbing an octave, filter opening, plus
 * an accelerating kick/clap roll (tonal, no noise sweep). */
function riser(t1, dur, root, amp = .6) {
  if (SFX_ONLY) return;
  const t0 = t1 - dur, s0 = Math.floor(t0 * SR), len = Math.floor(dur * SR);
  for (const det of [-.15, 0, .15]) for (const iv of [0, 7]) {
    const lp = lowpass();
    let p = Math.random();
    for (let k = 0; k < len; k++) {
      const x = k / len, f = hz(root + iv + det + 12 * x * x);
      p += f / SR; p -= Math.floor(p);
      out(FX, s0 + k, lp(2 * p - 1, 300 + 6000 * x * x, 1.5) * x * x * amp / 6, det * 4, .3);
    }
  }
  for (let t = t0, step = .24; t < t1 - .02; t += step, step = Math.max(.06, step * .82)) {
    clap(t, .18 + .3 * (t - t0) / dur);
  }
}

/** Reverse-swell chord into a transition (cinematic "suck"), ending at t1. */
function swell(t1, chord, amp = .5, dur = .8) {
  if (SFX_ONLY) return;
  const t0 = t1 - dur, s0 = Math.floor(t0 * SR), len = Math.floor(dur * SR);
  for (const m of chord) {
    const o = saw(hz(m)), lp = lowpass();
    for (let k = 0; k < len; k++) {
      const x = k / len;
      out(FX, s0 + k, lp(o(), 300 + 4000 * x * x, .9) * Math.pow(x, 2.5) * amp / chord.length, 0, .5);
    }
  }
}

// ---- UI sound effects (all tonal) ------------------------------------------------

/** Clean digital tick. */
function tick(t0, f = 2400, amp = .18, pan = 0) {
  const s0 = Math.floor(t0 * SR), len = Math.floor(.03 * SR);
  for (let k = 0; k < len; k++) { const t = k / SR; out(FX, s0 + k, Math.sin(TAU * f * t) * Math.exp(-t * 180) * amp, pan, .1); }
}

/** Bubble pop: sine with a fast upward glide. */
function pop(t0, f, amp = .3, pan = 0) {
  const s0 = Math.floor(t0 * SR), len = Math.floor(.14 * SR);
  let ph = 0;
  for (let k = 0; k < len; k++) {
    const t = k / SR;
    ph += TAU * f * (1 + .9 * Math.min(1, t / .04)) / SR;
    out(FX, s0 + k, Math.sin(ph) * Math.exp(-t * 30) * Math.min(1, t / .002) * amp, pan, .3);
  }
}

/** Bell / chime: sine with a quiet octave, ringing. */
function chime(t0, m, amp = .2, ring = .9, pan = 0) {
  const s0 = Math.floor(t0 * SR), len = Math.floor(ring * 3 * SR), f = hz(m);
  for (let k = 0; k < len; k++) {
    const t = k / SR;
    const v = Math.sin(TAU * f * t) * Math.exp(-t * 3 / ring) + .3 * Math.sin(TAU * f * 2 * t) * Math.exp(-t * 6 / ring)
      + .12 * Math.sin(TAU * f * 3.01 * t) * Math.exp(-t * 9 / ring);
    out(FX, s0 + k, v * amp * Math.min(1, t / .002), pan, .5);
  }
}

/** Glittery arpeggio of chimes. */
const sparkle = (t0, notes, amp = .09, gap = .06) => notes.forEach((m, i) => chime(t0 + i * gap, m, amp, .5, (i % 2 ? .4 : -.4)));

// ---- Arrangement ------------------------------------------------------------------

const BEAT = 60 / 125, BAR = BEAT * 4, E8 = BEAT / 2;
const PROG = [                                  // vi – IV – I – V in D major
  { ch: [59, 62, 66, 71], bass: 35, hook: [71, null, 74, null, 78, 76, null, 74] },   // Bm
  { ch: [55, 59, 62, 67], bass: 31, hook: [71, null, 74, null, 79, 78, null, 74] },   // G
  { ch: [57, 62, 66, 69], bass: 38, hook: [69, null, 74, null, 78, 76, null, 74] },   // D
  { ch: [57, 61, 64, 69], bass: 33, hook: [73, null, 76, null, 81, 79, null, 76] },   // A
];

/** Full pop/orchestral groove from t0 for n bars. */
function drop(t0, bars, { leadOn = true, leadUp = 0, strOn = true } = {}) {
  for (let b = 0; b < bars; b++) {
    const bs = t0 + b * BAR, c = PROG[b % 4];
    supersaw(bs, BAR - .02, c.ch, .55, { cut: 2600, q: .9 });
    for (let e = 0; e < 8; e++) {
      const t = bs + e * E8;
      if (e % 2 === 0) kick(t, .95);
      if (e === 2 || e === 6) clap(t, .55);
      hat(t + E8 / 2, e % 2 ? .1 : .07, e === 7);
      bass(t + E8 / 2, E8 * .8, c.bass + (e % 4 === 3 ? 12 : 0), .32);   // offbeat pump bass
      if (strOn) strings(t, E8 * .7, c.ch[e % 2 ? 1 : 3] + 12, .09, { pan: e % 2 ? .4 : -.4 });
      const n = c.hook[e];
      if (leadOn && n != null) lead(t, E8 * .9, n + leadUp, .16);
    }
  }
}

// 1 · The problem (0 – 5): ticking string ostinato builds; stabs on the strikes.
for (let t = 0.15, i = 0; t < 4.6; t += E8, i++) {
  const lift = Math.min(1, t / 4.2);
  strings(t, E8 * .6, [47, 54, 59, 54][i % 4], .07 + .08 * lift, { pan: i % 2 ? .3 : -.3 });
  if (i % 4 === 0) timpani(t, 35, .25 + .3 * lift);
}
supersaw(0.15, 4.4, [47, 54, 59], .22, { cut: 300, cutEnd: 1800, a: 1.5, r: .2 });
tick(.15, 1800, .2);
[.7, .98, 1.26].forEach((t, i) => tick(t, 2000 + i * 300, .16, -.2));
[2.35, 2.6, 2.85].forEach((t, i) => brass(t, .22, [59 + i * 2, 66 + i * 2], .55));   // strike stabs
tick(3.15, 1600, .2);
hit(3.75, [47, 54, 59, 62], 1.0);                         // "Nope."
riser(5.0, 1.0, 47, .7);

// 2 · DROP on the logo (5.0 – 16.5)
hit(5.0, [50, 57, 62, 66], 1.1);
sparkle(5.1, [86, 90, 93, 98], .1);                       // logo shimmer
tick(6.12, 3000, .1);                                     // blink
drop(5.0, 6, { leadOn: false });
for (let b = 1; b < 6; b++) {                             // hook enters on "Not another…"
  const bs = 5.0 + b * BAR, c = PROG[b % 4];
  for (let e = 0; e < 8; e++) if (c.hook[e] != null) lead(bs + e * E8, E8 * .9, c.hook[e], .17);
}
brass(7.2, .4, [62, 66, 69], .45);                        // "Not another expense tracker."
brass(7.95, .4, [64, 69, 73], .45);                       // "One that tracks itself."

// 3 · How it works (in the drop)
swell(9.45, [62, 66, 69, 74], .35, .6);
chime(10.65, 88, .2, .5, .3); chime(10.8, 93, .2, .6, .3);              // SMS ding-ding
sparkle(11.4, [90, 93, 95, 97, 100, 102], .07, .1);                     // scan
[12.15, 12.3, 12.45, 12.6].forEach((t, i) => pop(t, [587, 740, 880, 1175][i], .28, -.3 + i * .2));
chime(13.55, 86, .18, .7, .4); chime(13.7, 90, .18, .9, .4);            // logged
[13.7, 13.86, 14.02].forEach((t, i) => pop(t, 1175 + i * 220, .16, -.4));

// 4 · Privacy breakdown (16.52 – 21.6): orchestral, half-time, then a riser.
const BR = 16.52;
swell(BR, [50, 57, 62, 66], .45, .7);
[[47, 54, 59, 62], [43, 50, 55, 59], [40, 47, 52, 55], [42, 49, 54, 58]].forEach((ch, i) => {
  const t = BR + i * BAR * .66;
  ch.forEach((m, j) => strings(t, BAR * .66, m + 12, .14, { pan: -.5 + j * .33, send: .7 }));
  bass(t, BAR * .5, ch[0] - 12, .25);
  timpani(t, ch[0] - 12, .5);
});
brass(16.7, .8, [47, 54, 59], .35, { swell: true });      // shield draws
[17.3, 17.62, 17.94].forEach((t, i) => tick(t, 1500 + i * 200, .14));
[18.55, 18.75, 18.95].forEach((t, i) => { brass(t, .2, [54 + i * 2, 61 + i * 2], .55); timpani(t, 38 + i * 2, .5); });
hit(19.45, [50, 57, 62, 66, 69], .9);                     // "Your data never leaves your phone."
brass(19.5, 1.2, [62, 66, 69, 74], .35, { swell: true });
riser(21.6, 1.0, 47, .75);

// 5 · DROP 2 on "Savvo noticed" (21.6 – 30.8), hook up an octave at the end.
hit(21.6, [47, 54, 59, 62], 1.1);
drop(21.6, 4);
drop(21.6 + 4 * BAR, 1, { leadUp: 12 });
[22.55, 22.85, 23.15].forEach((t, i) => { pop(t, [523, 659, 784][i], .25, -.4 + i * .4); chime(t + .02, 81 + i * 4, .08, .4); });

// 6 · Export (inside drop 2)
swell(27.05, [55, 59, 62, 67], .3, .5);
pop(27.5, 440, .2, .2); pop(27.85, 554, .2, .45);         // cards land

// 7 · Teaser (30.8 – 34.4): cut to a heartbeat, then the last riser.
swell(30.8, [59, 62, 66], .3, .5);
hit(31.15, [35, 47, 54, 59], .9);
for (let t = 31.8; t < 33.4; t += BEAT * 1.5) { kick(t, .55, { pump: .3 }); kick(t + .2, .35, { pump: .2 }); }
for (let t = 31.3, i = 0; t < 34.3; t += BEAT / 4, i++) strings(t, BEAT / 4 * .8, [59, 62][i % 2] + Math.floor((t - 31.3) / 1.0) * 2, .05 + .05 * (t - 31.3) / 3, { pan: i % 2 ? .3 : -.3 });
sparkle(32.45, [95, 97, 100, 102, 105], .06, .12);        // shine
riser(34.4, 1.0, 50, .8);

// 8 · FINAL DROP on the end card (34.4 – 40)
hit(34.4, [38, 50, 57, 62, 66], 1.2);
sparkle(34.5, [86, 90, 93, 98, 102], .1);
drop(34.4, 2, { strOn: true });
brass(34.4 + 2 * BAR, 1.6, [50, 57, 62, 66, 69], .5, { swell: false });
supersaw(34.4 + 2 * BAR, 1.4, [62, 66, 69, 74], .5, { cut: 4000, cutEnd: 600, r: 1.2 });
timpani(34.4 + 2 * BAR, 38, .9);
pop(35.2, 784, .14); tick(36.22, 3000, .08);              // pill, blink

// ---- Reverb, sidechain, master ------------------------------------------------------

function reverb(inp) {
  const combs = [1557, 1617, 1491, 1422, 1277, 1356].map((d) => ({ d: Math.floor(d * SR / 44100), buf: new Float32Array(Math.floor(d * SR / 44100)), i: 0, lp: 0 }));
  const aps = [225, 556, 441, 341].map((d) => ({ d: Math.floor(d * SR / 44100), buf: new Float32Array(Math.floor(d * SR / 44100)), i: 0 }));
  const o = new Float32Array(N);
  for (let n = 0; n < N; n++) {
    let s = 0;
    for (const c of combs) {
      const y = c.buf[c.i];
      c.lp = y * .6 + c.lp * .4;
      c.buf[c.i] = inp[n] + c.lp * .86;
      c.i = (c.i + 1) % c.d;
      s += y;
    }
    s /= combs.length;
    for (const a of aps) {
      const b = a.buf[a.i], y = -s + b;
      a.buf[a.i] = s + b * .5;
      a.i = (a.i + 1) % a.d;
      s = y;
    }
    o[n] = s;
  }
  return o;
}
const wl = reverb(VERB.l), wr = reverb(VERB.r);

const L = new Float32Array(N), R = new Float32Array(N);
let peak = 0;
for (let n = 0; n < N; n++) {
  const t = n / SR;
  const d = duck[n];
  const fade = Math.min(1, t / .02) * Math.min(1, (DUR - t) / 1.2);
  // Glue: music pumps with the kick, drums and FX sit on top, soft clip.
  const l = MUSIC.l[n] * d + DRUMS.l[n] * .9 + FX.l[n] + wl[n] * .6 * (.5 + .5 * d);
  const r = MUSIC.r[n] * d + DRUMS.r[n] * .9 + FX.r[n] + wr[n] * .6 * (.5 + .5 * d);
  L[n] = Math.tanh(l * 1.2) * fade;
  R[n] = Math.tanh(r * 1.2) * fade;
  peak = Math.max(peak, Math.abs(L[n]), Math.abs(R[n]));
}
const gain = .89 / peak;

const buf = Buffer.alloc(44 + N * 4);
buf.write('RIFF', 0); buf.writeUInt32LE(36 + N * 4, 4); buf.write('WAVE', 8);
buf.write('fmt ', 12); buf.writeUInt32LE(16, 16); buf.writeUInt16LE(1, 20); buf.writeUInt16LE(2, 22);
buf.writeUInt32LE(SR, 24); buf.writeUInt32LE(SR * 4, 28); buf.writeUInt16LE(4, 32); buf.writeUInt16LE(16, 34);
buf.write('data', 36); buf.writeUInt32LE(N * 4, 40);
for (let n = 0; n < N; n++) {
  buf.writeInt16LE(Math.round(Math.max(-1, Math.min(1, L[n] * gain)) * 32767), 44 + n * 4);
  buf.writeInt16LE(Math.round(Math.max(-1, Math.min(1, R[n] * gain)) * 32767), 46 + n * 4);
}
writeFileSync(OUT_PATH, buf);
console.log(`wrote ${OUT_PATH} (${DUR}s, ${SR} Hz stereo${SFX_ONLY ? ', UI sounds only' : ''})`);
