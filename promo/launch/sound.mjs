// Makes the film's sound: the music cut to the picture, and a wooden clack for every domino you see fall.
//   node sound.mjs <Inspired.mp3> <out.wav>
// The clacks, thuds and whooshes are made here from nothing, so only the music needs a credit (see README.md).
import { execFileSync } from "node:child_process";
import { createRequire } from "node:module";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const here = import.meta.dirname, dir = fs.mkdtempSync(path.join(os.tmpdir(), "savvo-"));
fs.copyFileSync(path.join(here, "src/timing.js"), path.join(dir, "timing.cjs"));
const T = createRequire(import.meta.url)(path.join(dir, "timing.cjs")), B = T.beat, SR = 48000;
const [, , song, out] = process.argv, N = Math.round(T.end * B * SR);

const raw = execFileSync("ffmpeg", ["-loglevel", "error", "-i", song, "-ac", "2", "-ar", String(SR), "-f", "f32le", "-"], { maxBuffer: 1 << 29 });
const music = new Float32Array(raw.buffer, raw.byteOffset, raw.length / 4);
const L = new Float32Array(N), R = new Float32Array(N);
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), lerp = (a, b, k) => a + (b - a) * clamp(k), db = (d) => 10 ** (d / 20);

// ---- the music -------------------------------------------------------------
// Its beats fall 26.5 ms after every half second. The drums open up at 80 s, which is where the logo appears; the last
// two bars before the final chord (270 to 272 s) follow on from 110 s, the same place in the tune.
const LATE = 0.0265, reveal = T.reveal * B, splice = (T.chord - 4) * B;
const from = (t) => (t < splice ? 80 + LATE + (t - reveal) : 270 + LATE + (t - splice));
const read = (t, c) => { const x = t * SR, i = Math.floor(x), f = x - i; return (music[i * 2 + c] || 0) * (1 - f) + (music[i * 2 + 2 + c] || 0) * f; };
const slam = T.slam * B, end = T.end * B;
/** How open the music is: it starts muffled, clears as the tiles grow, and stops dead when the giant one lands. */
const open = (t) => (t < slam ? 420 * (3200 / 420) ** (t / slam) ** 1.3 : 20000);
const level = (t) => (t < slam ? lerp(0.62, 0.9, t / slam) : t < reveal - 0.004 ? 0 : 1) * clamp(t / 0.02) * clamp((end - 0.05 - t) / 1.6) ** 1.4;
const low = [0, 0, 0, 0].map(() => 0);
for (let i = 0; i < N; i++) {
  const t = i / SR, mixIn = clamp((t - splice + 0.012) / 0.012), k = 1 - Math.exp((-2 * Math.PI * open(t)) / SR), v = level(t);
  for (const c of [0, 1]) {
    let x = read(from(Math.min(t, splice - 1e-9)) + Math.max(0, t - splice), c);
    if (mixIn > 0) x = x * (1 - mixIn) + read(270 + LATE + (t - splice), c) * mixIn;
    if (t < slam) { low[c] += k * (x - low[c]); low[c + 2] += k * (low[c] - low[c + 2]); x = low[c + 2]; }
    (c ? R : L)[i] = x * v * db(-5.5);
  }
}

// ---- the dominoes ----------------------------------------------------------
let seed = 7; const noise = () => ((seed = (seed * 16807) % 2147483647) / 1073741823.5) - 1;
const put = (at, seconds, gain, pan, fn) => { const a = Math.round(at * SR), l = gain * Math.cos(((pan + 1) * Math.PI) / 4) * 1.41, r = gain * Math.sin(((pan + 1) * Math.PI) / 4) * 1.41; for (let i = 0; i < seconds * SR; i++) { const j = a + i; if (j < 0 || j >= N) continue; const v = fn(i / SR); L[j] += v * l; R[j] += v * r; } };
/** Wood on wood. `size` 0 is a small tile, 1 a large one. */
function clack(at, size, gain = 0.3, pan = 0) {
  const f = 1750 * 0.3 ** size, tail = 0.028 + 0.05 * size; let a = 0, b = 0;
  put(at, 0.35, gain, pan, (t) => { a += 0.45 * (noise() - a); b += 0.12 * (a - b); const hit = (a - b) * Math.exp(-t / 0.006) * 1.6; return hit + (Math.sin(2 * Math.PI * f * t) * 0.6 + Math.sin(2 * Math.PI * f * 2.76 * t) * 0.28 * Math.exp(-t / 0.018) + Math.sin(2 * Math.PI * f * 0.5 * t) * 0.35 * size) * Math.exp(-t / tail) * clamp(t / 0.0006); });
}
/** Something heavy landing. */
function thud(at, gain, long = 0.5) { let a = 0; put(at, long * 3, gain, 0, (t) => { a += 0.03 * (noise() - a); return (Math.sin(2 * Math.PI * (40 * t + 5.5 * (1 - Math.exp(-t / 0.05)))) * Math.exp(-t / (long * 0.55)) + a * 2.4 * Math.exp(-t / (long * 0.3))) * clamp(t / 0.001); }); }
/** Air moving past, loudest just before it arrives at `at`. */
function whoosh(at, before, after, gain, lo = 350, hi = 2600) { let a = 0, b = 0; put(at - before, before + after, gain, 0, (t) => { const k = t < before ? (t / before) ** 2.2 : (1 - (t - before) / after) ** 1.6, w = 1 - Math.exp((-2 * Math.PI * lerp(lo, hi, k)) / SR); a += w * (noise() - a); b += w * 0.35 * (a - b); return (a - b) * k * 2; }); }
/** A soft tap or a line landing. */
const tap = (at, gain = 0.16, f = 1150) => put(at, 0.12, gain, 0, (t) => Math.sin(2 * Math.PI * (f * t + 6 * (1 - Math.exp(-t / 0.012)))) * Math.exp(-t / 0.022) * clamp(t / 0.0008));

T.tiles.forEach((b, i) => { const s = i / (T.tiles.length - 1); clack(b * B, s, 0.34 + 0.14 * s, -0.25 + 0.25 * s); });
put(T.tiles[0] * B, 0.5, 0.09, -0.3, (t) => (Math.sin(2 * Math.PI * 3150 * t) + 0.6 * Math.sin(2 * Math.PI * 5230 * t)) * Math.exp(-t / 0.09)); // the coin
thud(T.tiles.at(-1) * B, 0.3, 0.25);
whoosh(slam, 1.1, 0.12, 0.42, 120, 1500); thud(slam, 0.95, 0.75); clack(slam, 1, 0.5);
whoosh(reveal, (T.reveal - T.tick) * B, 0.35, 0.5, 300, 5200); thud(reveal, 0.5, 0.4);
const S = T.scenes;
for (const b of [S.sms, S.asks, S.city, S.notices, S.recaps, S.privacy, S.list, S.finale]) { clack(b * B, 0.85, 0.42); thud(b * B, 0.26, 0.2); whoosh(b * B + 0.12, 0.2, 0.3, 0.1); }
T.messages.forEach((m) => { tap((S.sms + m) * B - 0.62, 0.11, 1500); clack((S.sms + m) * B, 0.25, 0.24); });
T.taps.forEach((m) => tap((S.asks + m) * B, 0.2, 760));
for (let i = 1; i < 4; i++) { whoosh((S.notices + i * T.notices) * B, 0.24, 0.12, 0.16); clack((S.notices + i * T.notices) * B, 0.6, 0.3); }
T.cards.forEach((b, i) => clack((S.recaps + b) * B, 0.45, 0.26, -0.3 + i * 0.15));
T.reasons.forEach((b, i) => clack((S.list + b) * B, 0.3 + i * 0.09, 0.32, -0.3 + i * 0.12));
clack((S.list + T.flat) * B, 0.9, 0.42); thud((S.list + T.flat) * B, 0.4, 0.3);
for (let i = 0; i < 6; i++) tap((S.list + T.flat) * B + 0.55 + i * 0.09, 0.13, 900 + i * 110);
clack(T.chord * B, 0.5, 0.2);

const wav = Buffer.alloc(N * 8); for (let i = 0; i < N; i++) { wav.writeFloatLE(L[i], i * 8); wav.writeFloatLE(R[i], i * 8 + 4); }
// Brought to the loudness phones and social apps expect, with nothing clipping.
execFileSync("ffmpeg", ["-loglevel", "error", "-y", "-f", "f32le", "-ar", String(SR), "-ac", "2", "-i", "-", "-af", "volume=3.4dB,alimiter=limit=0.84:attack=4:release=80:level=false", "-c:a", "pcm_s24le", out], { input: wav, maxBuffer: 1 << 28 });
fs.rmSync(dir, { recursive: true });
