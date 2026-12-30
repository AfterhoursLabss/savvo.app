// The launch film's drawing kit: the app's flat city (lib/widgets/flat_pen.dart) on an upright 1080 x 1920 canvas.
// Flat colour only: no gradients, outlines or shadows. Everything is a pure function of its arguments.
const W = 1080, H = 1920;
let g; // the 2D context, set by film.js

const PAL = {
  peach: { bg: "#ffd6ba", ink: "#4a2310", ink2: "#7c4c31", far: "#f9c29c", near: "#efa675", deep: "#4a2310", light: "#fff4ea", accent: "#d9602b", lit: "#ffe9a0" },
  mint: { bg: "#a8e6cf", ink: "#0b3527", ink2: "#2b6551", far: "#93d9bf", near: "#6fc3a3", deep: "#0b3527", light: "#f0fbf6", accent: "#17785a", lit: "#ffe9a0" },
  butter: { bg: "#ffefae", ink: "#40330a", ink2: "#6b5a24", far: "#f8e08a", near: "#e6c452", deep: "#40330a", light: "#fffbea", accent: "#b07d0e", lit: "#ffffff" },
  lavender: { bg: "#dccbf8", ink: "#2c1a52", ink2: "#5a4488", far: "#cbb5f2", near: "#ae91e4", deep: "#2c1a52", light: "#f7f2ff", accent: "#6b45b8", lit: "#ffe9a0" },
  rose: { bg: "#e39a92", ink: "#3b1430", ink2: "#6d3450", far: "#d08589", near: "#b3697c", deep: "#331230", light: "#ffeae2", accent: "#8a3f63", lit: "#ffe9a0" },
  dusk: { bg: "#2a2045", ink: "#efe7ff", ink2: "#b9a8de", far: "#362a58", near: "#4d3d79", deep: "#150e26", light: "#dccbf8", accent: "#a583ea", lit: "#ffe9a0" },
  forest: { bg: "#0f3d2e", ink: "#e6f8f0", ink2: "#94cdb7", far: "#164b39", near: "#1f614a", deep: "#07211a", light: "#cff3e4", accent: "#4fb594", lit: "#ffe9a0" },
};
const SUN = "#ffe9a0", PAPER = "#fffdf6";

// ---- numbers ---------------------------------------------------------------
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const lerp = (a, b, k) => a + (b - a) * k;
/** 0 to 1 while t goes from a to b, eased. */
const seg = (t, a, b, e = outCubic) => e(clamp((t - a) / (b - a)));
const linear = (k) => k;
const outCubic = (k) => 1 - (1 - k) ** 3;
const outQuint = (k) => 1 - (1 - k) ** 5;
const inCubic = (k) => k ** 3;
const inOut = (k) => (k < 0.5 ? 4 * k ** 3 : 1 - (-2 * k + 2) ** 3 / 2);
const outBack = (k) => 1 + 2.1 * (k - 1) ** 3 + 1.1 * (k - 1) ** 2;
const rnd = (n) => { const x = Math.sin(n * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };
const hex = (c) => [1, 3, 5].map((i) => parseInt(c.slice(i, i + 2), 16));
const mix = (a, b, k) => { const p = hex(a), q = hex(b); return "#" + p.map((v, i) => Math.round(lerp(v, q[i], clamp(k))).toString(16).padStart(2, "0")).join(""); };
const mixPal = (a, b, k) => Object.fromEntries(Object.keys(a).map((n) => [n, mix(a[n], b[n], k)]));
/** Day (0) through a rose sky to night (1), so the colours never turn muddy on the way. */
const nightfall = (k) => (k < 0.5 ? mixPal(PAL.peach, PAL.rose, k * 2) : mixPal(PAL.rose, PAL.dusk, k * 2 - 1));

// ---- shapes ----------------------------------------------------------------
const rect = (x, y, w, h, c) => { g.fillStyle = c; g.fillRect(x, y, w, h); };
const rr = (x, y, w, h, r, c) => { g.fillStyle = c; g.beginPath(); g.roundRect(x, y, w, h, r); g.fill(); };
const circ = (x, y, r, c) => { if (r <= 0) return; g.fillStyle = c; g.beginPath(); g.arc(x, y, r, 0, 7); g.fill(); };
const poly = (pts, c) => { g.fillStyle = c; g.beginPath(); pts.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y))); g.closePath(); g.fill(); };
const path = (d, c) => { g.fillStyle = c; g.fill(new Path2D(d)); };
const stroke = (d, c, w, cap = "round") => { g.strokeStyle = c; g.lineWidth = w; g.lineCap = cap; g.lineJoin = "round"; g.stroke(new Path2D(d)); };
/** Draws `fn` with its own origin, scale and turn. */
const at = (x, y, s, fn, turn = 0) => { g.save(); g.translate(x, y); if (turn) g.rotate(turn); if (Array.isArray(s)) g.scale(s[0], s[1]); else g.scale(s, s); fn(); g.restore(); };
const alpha = (a, fn) => { if (a <= 0) return; g.save(); g.globalAlpha *= clamp(a); fn(); g.restore(); };
const clipRect = (x, y, w, h, fn) => { g.save(); g.beginPath(); g.rect(x, y, w, h); g.clip(); fn(); g.restore(); };
const clipRound = (x, y, w, h, r, fn) => { g.save(); g.beginPath(); g.roundRect(x, y, w, h, r); g.clip(); fn(); g.restore(); };
/** Looks at (x, y) with zoom z, in the middle of the frame. */
const camera = (x, y, z, fn) => { g.save(); g.translate(W / 2, H / 2); g.scale(z, z); g.translate(-x, -y); fn(); g.restore(); };

// ---- words -----------------------------------------------------------------
const DISPLAY = "Tenor", TEXT = "Figtree";
/** One line of text with its baseline at y. Returns its width. */
function text(s, x, y, size, c, { font = TEXT, weight = 500, align = "left", spacing = 0 } = {}) {
  g.font = `${font === DISPLAY ? 400 : weight} ${size}px ${font}`;
  g.letterSpacing = `${spacing}px`;
  g.textAlign = align; g.textBaseline = "alphabetic"; g.fillStyle = c;
  g.fillText(s, x, y);
  const w = g.measureText(s).width;
  g.letterSpacing = "0px";
  return w;
}
const measure = (s, size, font = TEXT, weight = 500, spacing = 0) => { g.font = `${font === DISPLAY ? 400 : weight} ${size}px ${font}`; g.letterSpacing = `${spacing}px`; const w = g.measureText(s).width; g.letterSpacing = "0px"; return w; };
/** An amount as the app sets it: a small raised rupee sign, then Tenor Sans. */
function rupee(amount, x, y, size, c, align = "left") {
  const s = typeof amount === "number" ? Math.round(amount).toLocaleString("en-IN") : amount;
  const sign = size * 0.5, w1 = measure("₹", sign, TEXT, 500) + size * 0.05, w = w1 + measure(s, size, DISPLAY);
  const left = align === "center" ? x - w / 2 : align === "right" ? x - w : x;
  text("₹", left, y - size * 0.34, sign, c);
  text(s, left + w1, y, size, c, { font: DISPLAY });
  return w;
}
/** Lines that rise out of their own baseline one after another, and sink away again. `t` is seconds since they start. */
function lines(rows, x, y, size, c, t, { leading = 1.18, out = 1e9, align = "left", font = DISPLAY, weight = 500, stagger = 0.12, spacing } = {}) {
  rows.forEach((row, i) => {
    const k = seg(t, i * stagger, i * stagger + 0.7, outQuint) - seg(t, out + i * 0.05, out + i * 0.05 + 0.3, inCubic);
    if (k <= 0) return;
    const base = y + i * size * leading;
    clipRect(-200, base - size * 1.02, W + 400, size * 1.32, () =>
      text(row, x, base + (1 - k) * size * 1.3, size, Array.isArray(c) ? c[i] : c, { font, weight, align, spacing: spacing ?? (font === DISPLAY ? -size * 0.012 : 0) }));
  });
}
// ---- the city --------------------------------------------------------------
function building(x, ground, w, h, wall, win, s = 1, litShare = 0, litC = SUN, seed = 0) {
  rect(x, ground - h, w, h + 1, wall);
  if (!win) return;
  const ww = 5.5 * s, wh = 8 * s, gx = 6 * s, gy = 9 * s;
  const cols = Math.max(1, Math.floor((w - gx) / (ww + gx))), pad = (w - cols * ww - (cols - 1) * gx) / 2;
  for (let y = 10 * s, r = 0; y + wh + 5 * s <= h; y += wh + gy, r++)
    for (let i = 0; i < cols; i++) rect(x + pad + i * (ww + gx), ground - h + y, ww, wh, rnd(seed * 31 + r * 7 + i * 13) < litShare ? litC : win);
}
/** A row of buildings from x0 to x1, always the same for the same seed. */
function row(x0, x1, ground, { seed = 1, s = 3, min = 120, max = 420, wall, win, lit = 0, litC = SUN, gap = 0.06, view = [-Infinity, Infinity] }) {
  let x = x0;
  for (let i = 0; x < x1; i++) {
    const w = lerp(26, 56, rnd(seed + i * 3.3)) * s, h = lerp(min, max, rnd(seed + 9 + i * 5.7) ** 1.3);
    if (x + w > view[0] && x < view[1]) building(x, ground, w, h, wall, win, s, lit, litC, seed + i);
    x += w * (1 + gap);
  }
}
const cloud = (x, y, s, c) => at(x, y, s, () => { circ(10, 10, 10, c); circ(24, 6, 14, c); circ(40, 11, 9, c); rect(10, 10, 30, 10, c); });
/** The sun (k = 0) turning into a crescent moon (k = 1). */
function sunMoon(x, y, r, k = 0, c = SUN) {
  if (r <= 0) return;
  g.save(); g.beginPath(); g.arc(x, y, r, 0, 7);
  g.clip(); g.beginPath(); g.rect(x - r * 2, y - r * 2, r * 4, r * 4);
  const d = lerp(2.4, 0.45, k);
  g.moveTo(x + r * d + r * 0.86, y - r * d * 0.49);
  g.arc(x + r * d, y - r * d * 0.49, r * 0.86, 0, 7, true);
  g.fillStyle = c; g.fill("evenodd"); g.restore();
}
const tree = (x, gr, s, p) => at(x, gr, s, () => { rect(-2.5, -34, 5, 34, p.deep); circ(-13, -42, 15, p.accent); circ(13, -44, 15, p.accent); circ(0, -58, 19, p.accent); circ(6, -62, 6, p.near); });
const wheel = (x, y, r, turn, p) => { circ(x, y, r, p.deep); circ(x, y, r * 0.42, p.light); at(x, y, 1, () => { for (let i = 0; i < 3; i++) { g.rotate(Math.PI / 3); rect(-r * 0.05, -r * 0.4, r * 0.1, r * 0.8, p.near); } }, turn); circ(x, y, r * 0.12, p.deep); };
const scallops = (x, y, n, sw, h, a, b) => { for (let i = 0; i < n; i++) path(`M${x + i * sw} ${y}h${sw + 0.6}v${h}a${sw / 2} ${sw / 2} 0 0 1${-sw - 0.6} 0z`, i % 2 ? b : a); };

/** An auto-rickshaw facing right, 196 wide. */
const auto = (x, gr, s, p, turn = 0) => at(x, gr, s, () => {
  path("M10-24V-74h132l34 26c10 7 14 16 14 24z", p.accent); path("M10-74c0-30 14-46 40-46h62c14 0 22 6 27 18l11 28z", p.deep);
  path("M118-108h-6v34h28l-8-22c-3-8-6-12-14-12z", p.light); rect(40, -104, 60, 52, p.bg); rect(40, -62, 60, 38, p.near);
  rect(66, -120, 5, 96, p.deep); rect(10, -46, 160, 6, p.light); circ(180, -40, 6, p.lit); stroke("M150-24c2-14 12-20 22-20", p.deep, 5);
  wheel(42, -17, 17, turn, p); wheel(164, -17, 17, turn, p);
});
/** A delivery scooter with a box, back wheel near x. */
const scooter = (x, gr, s, p, turn = 0) => at(x, gr, s, () => {
  stroke("M74-14L62-66M54-68L66-65", p.accent, 5);
  path("M-2-20C-2-44 14-46 34-44L38-24H50L59-54 67-52 62-14H24C20-26 4-26-2-20z", p.accent);
  path("M60-24C68-34 86-32 90-18L82-20C78-26 70-26 62-18z", p.accent); rr(8, -51, 32, 7, 3.5, p.near);
  wheel(10, -14, 14, turn, { ...p, deep: p.near, near: p.deep }); wheel(76, -14, 14, turn, { ...p, deep: p.near, near: p.deep });
  circ(66, -57, 4.5, p.lit); rr(-14, -86, 38, 35, 4, p.light); rr(-14, -86, 38, 9, 3, p.accent);
});
/** The kirana shop, 146 x 130 before scaling; `open` lifts the shutter. */
const shop = (cx, gr, s, p, open = 1, sells = "groceries", on = 1) => at(cx, gr, s, () => {
  const w = 146, h = 130, strong = p.accent;
  rect(-73, -h, w, h, p.light); rect(-73, -h, w, 26, p.deep);
  rect(-68, -84, 136, 84, on ? p.near : p.deep); rect(-58, -66, 67, 35, on ? p.light : p.deep);
  if (on) { glyph(sells, -24.5, -48.5, 27, strong); rect(-61, -31, 73, 5, p.deep); for (let i = 0; i < 5; i++) rr(-56 + i * 13, -22, 10, 22, 2, [strong, p.deep, p.light, strong, p.light][i]); }
  rect(20, -84, 37, 84, p.deep); rect(37.7, -84, 1.6, 84, p.near);
  glyph(sells, 0, -117, 21, p.lit);
  if (open < 1) clipRect(-68, -84, 136, 84, () => { const y = -84 * open; rect(-68, -84 + y, 136, 84, p.far); for (let i = 0; i < 12; i++) rect(-68, -84 + y + i * 7 + 5, 136, 1.4, p.near); rect(-68, y - 5, 136, 5, p.deep); });
  scallops(-78, -104, 9, 156 / 9, 20, strong, p.light);
});
const tank = (x, gr, s, p, share, t) => at(x, gr, s, () => {
  stroke("M12 0V-25L92 0M92 0V-25L12 0", p.deep, 3.4); rect(-5, -28, 114, 6, p.deep);
  clipRound(0, -121, 104, 96, 12, () => { rect(0, -121, 104, 96, p.light); const y = -25 - 96 * share, a = 6 * Math.sin(t * 3); path(`M0 ${y}q13 ${-a} 26 0t26 0 26 0 26 0V-25H0z`, p.accent); alpha(0.16, () => { for (const i of [1, 2, 3]) rect(0, -121 + 24 * i - 1, 104, 2, p.deep); }); });
  rr(32, -130, 40, 11, 4, p.deep);
});

const GLYPH = {
  food: "M7 4v6a2 2 0 0 0 2 2v8h2v-8a2 2 0 0 0 2-2V4h-1.5v5h-1V4h-1v5h-1V4H7zm9 0c-1.7 0-3 1.8-3 4.5V13h2v7h2V4h-1z",
  travel: "M6.5 6.5A2 2 0 0 1 8.4 5h7.2a2 2 0 0 1 1.9 1.5L19 11v7a1 1 0 0 1-1 1h-1a1 1 0 0 1-1-1v-1H8v1a1 1 0 0 1-1 1H6a1 1 0 0 1-1-1v-7l1.5-4.5zM8 9.5l-.8 2.5h9.6L16 9.5H8zM7.5 15a1 1 0 1 0 0-2 1 1 0 0 0 0 2zm9 0a1 1 0 1 0 0-2 1 1 0 0 0 0 2z",
  groceries: "M7 8V7a5 5 0 0 1 10 0v1h2.5l-1 12h-13l-1-12H7zm2 0h6V7a3 3 0 0 0-6 0v1z",
};
const glyph = (n, x, y, size, c) => at(x - size / 2, y - size / 2, size / 24, () => path(GLYPH[n], c));

// ---- dominoes --------------------------------------------------------------
/** Where the tiles of a row stand: `x` is each one's bottom right corner, the one it falls over. */
function standing(tiles, x0 = 0) {
  let x = x0;
  return tiles.map((q, i) => { x += q.w + (i ? q.gap : 0); return { ...q, x }; });
}
/** How far each tile leans (radians, to the right) at time t, when tile i is knocked at hits[i]. Each one falls until it
 * touches the next, then rests on it and follows it down; `last(t)` moves the last one. */
function falling(tiles, hits, t, last) {
  const a = tiles.map(() => 0); let f = -1;
  while (f + 1 < hits.length && hits[f + 1] <= t) f++;
  if (f < 0) return a;
  if (f === tiles.length - 1) a[f] = last(t - hits[f]);
  else { const k = clamp((t - hits[f]) / (hits[f + 1] - hits[f])), n = tiles[f + 1]; a[f] = Math.asin(clamp(n.gap / tiles[f].h)) * (0.3 * k + 0.7 * k * k); }
  for (let i = f - 1; i >= 0; i--) {
    // Either its top corner rests on the next one's side, or the next one's bottom corner holds it up.
    const n = tiles[i + 1], s = n.gap + n.w, b = a[i + 1];
    a[i] = Math.min(b + Math.asin(clamp((s * Math.cos(b) - n.w) / tiles[i].h, -1, 1)), Math.atan2(s - n.w * Math.cos(b), n.w * Math.sin(b)));
  }
  return a;
}

// ---- the logo --------------------------------------------------------------
const MARK_TOP = "M6.165 34.928L24.598 43.343 53.578 17.496A26 26 0 0 0 6.165 34.928Z";
const MARK_BOTTOM = "M7.409 40.443L25.402 48.657 55.804 21.542A26 26 0 1 1 7.409 40.443Z";
/** The logo, centred on x, y, `size` across. `open` slides the halves apart along the tick. */
const mark = (x, y, size, top, bottom, open = 0) => at(x, y, size / 54, () => { g.translate(-31, -32); at(-open * 0.4, -open * 2.65, 1, () => path(MARK_TOP, top)); at(open * 0.4, open * 2.65, 1, () => path(MARK_BOTTOM, bottom)); });

// ---- December, as the app's own Home shows it (branding/play-store/src/screens/phone-home.png) --------------
/** Each day's building: its top on the 1080 x 2400 screen, and its windows, one for each payment. */
const HOME = { ground: 1194, tops: [983, 914, 1033, 1181, 951, 839, 888, 998, 1181, 924, 967, 1015, 810, 940, 1026, 1181, 1032, 1181, 962, 807, 865, 893, 736, 711, 879, 932, 1181, 1181, 1181, 1181, 1181],
  windows: [2, 4, 1, 0, 3, 5, 4, 2, 0, 3, 2, 1, 5, 3, 1, 0, 1, 0, 2, 6, 4, 3, 4, 6, 4, 3, 0, 0, 0, 0, 0] };
const TODAY = 25;
/** Where everything in that skyline stands, with the app's own measures (lib/widgets/skyline.dart). */
const CITY = HOME.tops.map((top, i) => {
  const slot = 1080 / 31, x = i * slot, w = slot - (i > TODAY ? 0 : 3.3), ww = 7.7, wh = 13.8, gap = 3.9, left = x + (slot - 3.3 - 2 * ww - gap) / 2;
  return { x, w, tall: HOME.ground - top, windows: Array.from({ length: HOME.windows[i] }, (_, n) => [left + (n % 2) * (ww + gap), top - HOME.ground + 19.3 + Math.floor(n / 2) * 24.9, ww, wh]) };
});
