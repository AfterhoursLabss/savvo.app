// The film, scene by scene: one small payment knocks over the next, and then one reason for Savvo knocks over another.
// Each draw(t, d) gets seconds since its scene began and how long it lasts, and paints the whole frame. Words and
// pictures that matter stay between y 260 and 1590, so the film also crops to 4:5.
const G = 1500; // where the street starts
const B = TIMING.beat;
const INK = "#0b3527", NIGHT = "#07211a", GREEN = "#17785a", SNOW = "#f4fbf8";
const SCREENS = {}; // filled by film.js: the app's real screens and recap cards

const heading = (rows, t, c, { y = 420, size = 122, out } = {}) => lines(rows, 80, y, size, c, t, { leading: 1.16, stagger: 0.08, out });
const note = (rows, t, c, { y = 670, size = 46 } = {}) => lines(rows, 84, y, size, c, t, { font: TEXT, weight: 600, leading: 1.36, stagger: 0.06 });

// ---- 1. the small payments -------------------------------------------------
const PICTURES = {
  chai: (p) => { poly([[-120, -150], [120, -150], [84, 170], [-84, 170]], "#f6cdb0"); poly([[-104, -70], [104, -70], [78, 158], [-78, 158]], "#b4552a"); poly([[-104, -70], [104, -70], [101, -48], [-101, -48]], "#d98b57"); for (const x of [-34, 34]) stroke(`M${x}-176q-22-26 0-50t0-50`, p.accent, 12); },
  auto: (p) => auto(-196, 130, 2, p),
  samosa: (p) => { path("M-190 120Q-10-250 20-210 60-170 200 100 210 140 160 146L-150 160Q-206 158-190 120z", "#d98b3c"); path("M-150 160L160 146Q210 140 200 100L-20 128-190 120Q-206 158-150 160z", "#b86f28"); stroke("M20-190Q-20-20-36 118", "#b86f28", 9); },
  juice: (p) => { path("M-110-120H110L78 190H-78z", p.light); path("M-101-40H101L78 190H-78z", "#e98a2b"); stroke("M20-60L64-236H120", p.accent, 16); circ(-96, -120, 58, "#f0a13a"); circ(-96, -120, 42, "#ffd98a"); },
  medicine: (p) => { rr(-200, -130, 400, 260, 26, p.light); for (let i = 0; i < 8; i++) { const x = -140 + (i % 4) * 94, y = -56 + Math.floor(i / 4) * 112; circ(x, y, 36, p.near); if (i > 2) circ(x, y, 27, p.accent); } },
  petrol: (p) => { rr(-110, -200, 190, 390, 20, p.accent); rr(-80, -170, 130, 110, 10, p.light); stroke("M80-50h40q30 0 30 40v110q0 34 34 34t34-34v-190l-50-50", p.deep, 20); rect(-140, 180, 250, 26, p.deep); },
  groceries: (p) => shop(0, 170, 2.5, p),
  recharge: (p) => { rr(-115, -220, 230, 430, 36, p.deep); rr(-97, -200, 194, 390, 22, p.light); path("M20-130L-62 20H-6L-22 124 66-30H8z", p.accent); },
  movie: (p) => at(0, 0, 0.92, () => { path("M-230-110H230V-34a34 34 0 0 0 0 68V110H-230V34a34 34 0 0 0 0-68z", p.accent); for (let i = 0; i < 7; i++) rect(112, -96 + i * 28, 6, 14, p.bg); path("M-60-52L44 0-60 52z", p.light); }, -0.12),
  dinner: (p) => scooter(-128, 130, 3.1, p),
};
const PAID = [["chai", 20, "Chai", "peach", PAPER], ["samosa", 30, "Samosa", "mint"], ["auto", 40, "Auto", "butter"], ["juice", 60, "Juice", "lavender"], ["medicine", 145, "Medicine", "mint"], ["petrol", 200, "Petrol", "butter"],
  ["groceries", 260, "Groceries", "mint"], ["recharge", 299, "Recharge", "lavender"], ["movie", 320, "Movie", "butter"], ["dinner", 385, "Dinner", "lavender"]];
/** One payment as a domino, w wide and twice as tall, falling over its bottom right corner. */
function payment([picture, amount, what, name, bg], w) {
  const p = PAL[name];
  rr(-w, -2 * w, w, 2 * w, w * 0.12, bg || p.bg);
  at(-w / 2, -1.47 * w, w / 540, () => PICTURES[picture](p));
  rect(-w * 0.86, -w * 0.965, w * 0.72, w * 0.014, p.near);
  rupee(amount, -w / 2 - w * 0.02, -w * 0.42, w * 0.38, p.ink, "center"); text(what, -w / 2, -w * 0.2, w * 0.125, p.ink2, { align: "center", weight: 600 });
}
const GROW = 1.25, tileH = (i) => 100 * GROW ** i;
const TILES = standing([...PAID.map((_, i) => ({ h: tileH(i), w: tileH(i) / 2, gap: tileH(i) * 0.2 })), { h: 2000, w: 1000, gap: 190 }]);
const HITS = TIMING.tiles.map((b) => b * B), GIANT = TILES.at(-1), SLAM = TIMING.slam * B;

function dominoes(t) {
  // The camera walks along with the tile that's falling, stepping back as they grow.
  const reach = (s) => { let i = 0; while (i < 9 && HITS[i + 1] <= s) i++; return s < HITS[0] ? 0 : Math.min(9.4, i + (s - HITS[i]) / (HITS[i + 1] - HITS[i])); };
  let f = 0; for (let i = -4; i <= 4; i++) f += reach(t + i * 0.06) / 9;
  const lo = Math.floor(f), xAt = lerp(TILES[lo].x, TILES[Math.min(10, lo + 1)].x, f - lo), big = seg(t, 3.55, 4.7, inOut), dive = seg(t, SLAM - 0.5, SLAM, (k) => k ** 2.2);
  let z = Math.exp(lerp(Math.log(385 / (100 * GROW ** f)), Math.log(960 / GIANT.h), big)), cx = lerp(xAt, GIANT.x - 480, big), sx = lerp(lerp(575, 455, seg(t, 0.35, 1.5, inOut)), 540, big), sy = G;
  // Then the giant one comes down on top of it.
  z = Math.exp(lerp(Math.log(z), Math.log(2.15), dive)); cx = lerp(cx, GIANT.x + 1000, dive); sx = lerp(sx, 540, dive); sy = lerp(G, 960 + 500 * 2.15, dive);
  const day = seg(t, 0.4, 4.4, inOut) * 0.5, p = nightfall(day);
  rect(0, 0, W, H, p.bg);
  const far = Math.log(100 * GROW ** f) * 260 + big * 160;
  sunMoon(820, lerp(1010, 640, seg(t, 0, 2)) + 640 * seg(t, 2.6, 4.6, inOut), 105);
  at(-far * 0.35 + 350, 0, 1, () => row(-500, 2300, G, { seed: 3, s: 3.1, min: 190, max: 560, wall: p.far, win: mix(p.near, p.far, 0.35), lit: 0.22 * day * 2 }));
  at(-far * 0.7 + 700, 0, 1, () => row(-600, 3000, G, { seed: 41, s: 4.2, min: 70, max: 300, wall: mix(p.near, p.far, 0.45), win: p.far, lit: 0.3 * day * 2 }));
  rect(0, Math.min(G, sy), W, H, p.deep);
  const a = falling(TILES, HITS, t, (s) => 0.075 * Math.exp(-s * 3.4) * Math.sin(Math.min(s, 0.5) * 2 * Math.PI) + (Math.PI / 2) * seg(s, 0.55, SLAM - HITS.at(-1), (k) => k ** 3.6));
  heading(["It starts with", "a ₹20 chai."], t + 1, p.ink, { out: 1 + 3.1 });
  heading(["By month end,"], t - 3.95, p.ink, { out: 1.7 });
  at(sx, sy, z, () => {
    g.translate(-cx, 0);
    // The rupee coin that starts it all.
    const roll = t < HITS[0] ? lerp(-74, TILES[0].x - TILES[0].w - 27, t / HITS[0]) : TILES[0].x - TILES[0].w - 27 - 26 * seg(t, HITS[0], HITS[0] + 0.5);
    at(roll, -27, 1, () => { circ(0, 0, 27, "#d99a1c"); circ(0, 0, 21, SUN); text("₹", 0, 11, 31, "#7a4c08", { align: "center", weight: 700 }); }, (roll + 74) / 27);
    TILES.forEach((q, i) => at(q.x, 0, 1, () => {
      if (i < PAID.length) return payment(PAID[i], q.w);
      rr(-1000, -2000, 1000, 2000, 90, INK); rupee(28997, -500, -1080, 236, SNOW, "center"); text("December", -500, -900, 76, "#a8e6cf", { align: "center", weight: 600 });
    }, a[i]));
  });
}

/** 2. It lands. */
function question(t) {
  const shake = Math.exp(-t * 9) * 26 * Math.sin(t * 70);
  rect(0, 0, W, H, mix(INK, NIGHT, seg(t, 0, 0.7)));
  at(0, shake, 1, () => lines(["Where did", "it all go?"], W / 2, 930, 190, "#e6f8f0", t + 0.05, { align: "center", leading: 1.12, stagger: 0.1 }));
}

// ---- 3. the logo -----------------------------------------------------------
const VERTEX = [400, 1080], TICK = [[-60, 870], VERTEX, [1160, 402]]; // the tick inside the logo, as wide as the frame
function tickLine(t, d) {
  rect(0, 0, W, H, NIGHT);
  const k = seg(t, 0, d - 0.02, inOut), a = Math.hypot(460, 210), b = Math.hypot(760, 678), len = (a + b) * k, p1 = clamp(len / a), p2 = clamp((len - a) / b), to = (q, r, s) => [lerp(q[0], r[0], s), lerp(q[1], r[1], s)];
  g.strokeStyle = "#a8e6cf"; g.lineWidth = 26; g.lineCap = "butt"; g.lineJoin = "miter"; g.beginPath(); g.moveTo(...TICK[0]); g.lineTo(...to(TICK[0], VERTEX, p1)); if (p2 > 0) g.lineTo(...to(VERTEX, TICK[2], p2)); g.stroke();
}
function reveal(t) {
  const p = PAL.mint, up = (a, b) => 1 - seg(t, a, b, outQuint), name = (TIMING.name - TIMING.reveal) * B, line = (TIMING.line - TIMING.reveal) * B;
  rect(0, 0, W, H, p.bg);
  at(0, 420 * up(0.3, 1.7), 1, () => row(-160, 1300, H, { seed: 3, s: 3.1, min: 90, max: 330, wall: p.far, win: null }));
  at(0, 520 * up(0.45, 2.0), 1, () => row(-120, 1300, H, { seed: 41, s: 4.2, min: 50, max: 220, wall: p.near, win: p.far }));
  const k = seg(t, 0.1, name + 0.1, inOut), end = 420 / 54, size = Math.exp(lerp(Math.log(6200), Math.log(420), k)), u = size / 54;
  mark(lerp(VERTEX[0], W / 2 - 6 * end, k) + 6 * u, lerp(VERTEX[1], 700 + 14 * end, k) - 14 * u, size, "#ffffff", GREEN, lerp(-0.95, 0, seg(t, 0.05, name - 0.1, inOut)));
  const n = seg(t, name - 0.1, name + 0.55, outQuint);
  if (n > 0) clipRect(0, 930, W, 330, () => text("savvo", W / 2, 1150 + (1 - n) * 280, 270, p.ink, { font: DISPLAY, align: "center", spacing: -5 }));
  lines(["The expense tracker", "that fills itself in."], W / 2, 1330, 88, p.ink, t - line + 0.06, { align: "center", leading: 1.2 });
}

// ---- 4. why ----------------------------------------------------------------
/** A bank message, or a line of the app's own list, w wide. */
function message(x, y, w, who, rows, k) {
  if (k <= 0) return;
  const h = 96 + rows.length * 56;
  alpha(k * 1.6, () => at(x + w / 2, y + h / 2, 0.86 + 0.14 * k, () => { rr(-w / 2, -h / 2, w, h, 34, "#ffffff"); text(who, -w / 2 + 38, -h / 2 + 58, 30, "#5f716a", { weight: 600 }); rows.forEach((s, i) => text(s, -w / 2 + 38, -h / 2 + 116 + i * 54, 42, "#16241f", { weight: 500 })); }));
}
const YESTERDAY = [["travel", "#2d8fe6", "Auto", "Travel", 40], ["food", "#e8772e", "Juice Corner", "Food", 60], ["groceries", "#e8772e", "Fresh Mart", "Groceries", 245]];
/** One payment in the app's list, its top at y. */
const listed = ([icon, tint, name, kind, amount], y, h) => { glyph(icon, 104, y + 88, 66, tint); text(name, 176, y + 82, 50, "#161616"); text(kind, 176, y + 132, 36, "#7b8883"); text(`₹${amount}`, 1020, y + 104, 50, "#161616", { align: "right", weight: 600 }); rect(60, y + h, 960, 3, "#dfe7e3"); };
const BANK = [
  ["AX-HDFCBK", ["Rs.600.00 debited from a/c", "XX1234 to LAKSHMI STORES"], ["groceries", "#e8772e", "Lakshmi Stores", "Groceries", 600]],
  ["VM-SBIUPI", ["Rs.250.00 sent from a/c XX56", "to RAVI TIFFINS"], ["food", "#e8772e", "Ravi Tiffins", "Food", 250]],
  ["JD-ICICIT", ["Rs.200.00 spent on card XX90", "at CITY FUELS"], ["travel", "#2d8fe6", "City Fuels", "Fuel", 200]],
];
/** 4a. Bank messages turn into a list by themselves. */
function sms(t) {
  const p = PAL.mint, s = 0.9, px = 540 - 540 * s, py = 1010, rowH = 176;
  rect(0, 0, W, H, p.bg);
  const landed = TIMING.messages.map((b) => b * B), rows = BANK.map((m, i) => ({ m, k: seg(t, landed[i], landed[i] + 0.35, outBack), at: landed[i] })).filter((r) => r.k > 0);
  at(px, py, s, () => {
    rr(-34, -34, 1148, 2468, 144, "#101614");
    clipRound(0, 0, 1080, 2400, 110, () => {
      rect(0, 0, 1080, 2400, "#ffffff"); text("9:41", 64, 74, 38, "#5f716a", { weight: 500 });
      const total = rows.reduce((n, r) => n + r.m[2][4] * seg(t, r.at, r.at + 0.4), 0);
      text("Today", 60, 226, 84, "#161616", { font: DISPLAY }); rupee(total, 1020, 226, 88, "#161616", "right"); rect(60, 264, 960, 3, "#dfe7e3");
      rows.forEach((r, i) => {
        const y = 264 + rows.slice(i + 1).reduce((n, q) => n + q.k * rowH, 0);
        alpha(r.k * 1.4, () => { const flash = 1 - seg(t, r.at + 0.1, r.at + 0.8); if (flash > 0) alpha(flash * 0.6, () => rect(0, y + 2, 1080, rowH - 2, p.bg)); listed(r.m[2], y, rowH); });
      });
      const old = 264 + rows.reduce((n, q) => n + q.k * rowH, 0) + 150;
      text("Yesterday", 60, old, 72, "#161616", { font: DISPLAY }); rupee(345, 1020, old, 74, "#161616", "right"); rect(60, old + 38, 960, 3, "#dfe7e3"); YESTERDAY.forEach((q, i) => listed(q, old + 38 + i * rowH, rowH));
    });
  });
  BANK.forEach(([who, body], i) => {
    const inn = seg(t, landed[i] - 0.8, landed[i] - 0.5, outBack), go = seg(t, landed[i] - 0.18, landed[i] + 0.06, inCubic);
    if (go < 1) alpha(1 - seg(go, 0.6, 1, linear), () => at(540, 750 + go * 620, lerp(1, 0.86, go), () => message(-450, 0, 900, who, body, inn)));
  });
  heading(["Your bank texts,", "Savvo logs it."], t, p.ink);
}

/** 4b. No message? It asks. */
function asks(t) {
  const p = PAL.butter, k = seg(t, 0.15, 0.6, outBack), [tap, done] = TIMING.taps.map((b) => b * B), press = (a) => seg(t, a - 0.12, a) - seg(t, a, a + 0.16);
  rect(0, 0, W, H, p.bg); row(-100, 1300, H, { seed: 18, s: 5, min: 120, max: 420, wall: p.far, win: null });
  at(540, 1180 + (1 - k) * 160, 1, () => alpha(k, () => {
    rr(-460, -300, 920, 620, 48, PAPER);
    text("Did you pay with", -396, -186, 78, p.ink, { font: DISPLAY }); text("Google Pay?", -396, -96, 78, p.ink, { font: DISPLAY });
    const open = seg(t, tap, tap + 0.3, outCubic), typed = "40".slice(0, Math.floor(clamp((t - tap - 0.3) / 0.36) * 2 + 0.01));
    alpha(1 - open * 2, () => { at(-190, 160, 1 - press(tap) * 0.06, () => { rr(-206, -66, 412, 132, 66, GREEN); text("Yes, add it", 0, 17, 50, "#ffffff", { align: "center", weight: 600 }); }); text("No", 200, 177, 50, p.ink2, { align: "center", weight: 600 }); });
    alpha(open * 2 - 1, () => {
      rr(-396, 10, 792, 116, 28, "#f3efdf"); if (typed) rupee(typed, -360, 98, 82, p.ink); if (t < done) alpha(Math.sin(t * 14) > -0.3 ? 1 : 0, () => rect(-352 + (typed ? measure(typed, 82, DISPLAY) + 50 : 0), 30, 5, 76, GREEN));
      if (typed.length > 1) { const c = seg(t, tap + 0.75, tap + 0.95, outBack); at(250, 68, c, () => { rr(-120, -38, 240, 76, 38, p.bg); text("Auto", 0, 14, 40, p.ink, { align: "center", weight: 600 }); }); }
      at(0, 214, 1 - press(done) * 0.04, () => { rr(-396, -62, 792, 124, 62, GREEN); text(t > done ? "Saved" : "Save", 0, 17, 50, "#ffffff", { align: "center", weight: 600 }); });
    });
    for (const [x, y, a] of [[-150, 180, tap], [40, 230, done]]) if (press(a) > 0) alpha(press(a) * 0.5, () => circ(x, y, 74, "#ffffff"));
  }));
  heading(["No SMS for a", "small payment?"], t, p.ink);
  heading(["Savvo asks."], t - 0.75, p.accent, { y: 730 });
}

// ---- the city as the app draws it
/** Home's skyline in screen pixels. `grow(i)` is how far day i has risen. */
const homeCity = (grow) => CITY.forEach((b, i) => {
  const k = grow(i); if (k <= 0) return;
  const on = i === TODAY, top = HOME.ground - b.tall * k;
  alpha(i > TODAY ? 0.55 : 1, () => rect(b.x, top, b.w, HOME.ground - top + 1, on ? INK : "#7fcbae"));
  b.windows.forEach(([x, y, w, h]) => { const wy = top + y + b.tall; if (wy + h < HOME.ground - 4) rect(x, wy, w, h, on ? SUN : "#9edfc7"); });
});
/** 4c. A building a day, then the phone it lives on. */
function city(t) {
  const p = PAL.mint, k = seg(t, 1.9, 2.75, inOut), z = lerp(1, 0.72, k), ox = lerp(0, 540 - 540 * 0.72, k), oy = lerp(1560 - HOME.ground, 800, k), sun = seg(t, 0, 1.9, inOut);
  const body = seg(t, 2.45, 2.8, inOut);
  rect(0, 0, W, H, mix(p.bg, SNOW, body));
  at(ox, oy, z, () => {
    if (body < 1) alpha(1 - body, () => rect(-400, HOME.ground, 1880, 1500, "#ffffff"));
    if (body > 0) alpha(body, () => { rr(-34, -34, 1148, 2468, 144, "#101614"); rr(0, 0, 1080, 2400, 110, "#ffffff"); clipRound(0, 0, 1080, 2400, 110, () => rect(0, 0, 1080, HOME.ground, p.bg)); });
    g.save(); if (body > 0) { g.beginPath(); g.roundRect(0, 0, 1080, 2400, 110); g.clip(); }
    sunMoon(lerp(40, 967, sun), 733 + 170 * (1 - Math.sin(sun * Math.PI * 0.5)), 58, 0, "#fff1b8");
    homeCity((i) => seg(t, 0.05 + i * 0.062, 0.5 + i * 0.062, outBack));
    alpha(seg(t, 2.5, 2.95), () => g.drawImage(SCREENS.home, 0, 0, 1080, 2400)); g.restore();
  });
  heading(["Your month,", "as a city."], t, p.ink);
  note(["One building a day.", "Spend more, it gets taller."], t - 0.9, GREEN);
}

/** 4d. What it notices: four pictures of real numbers, each falling off the next. */
const NOTICED = [
  ["peach", ["Rides cost", "twice as much."], (p, t) => { shop(255, G, 2.0 * seg(t, 0, 0.35, outBack), p, 1, "travel"); shop(720, G, 4.1 * seg(t, 0.12, 0.5, outBack), p, 1, "travel"); rect(0, G, W, 500, p.deep); text("November", 255, G + 70, 42, p.near, { align: "center", weight: 600 }); text("December", 720, G + 70, 42, p.lit, { align: "center", weight: 600 }); }],
  ["mint", ["Half your budget", "is still left."], (p, t) => { rect(0, G, W, 500, p.deep); tank(270, G, 5.2, p, lerp(1, 0.52, seg(t, 0.05, 0.75, inOut)), t); }],
  ["lavender", ["Weekends cost", "you more."], (p, t) => { [150, 110, 190, 140, 240, 700, 590].forEach((h, i) => building(62 + i * 138, G, 124, h * seg(t, i * 0.05, i * 0.05 + 0.4, outBack), i > 4 ? p.accent : p.near, i > 4 ? p.lit : p.bg, 3.8)); rect(0, G, W, 500, p.deep); "MTWTFSS".split("").forEach((c, i) => text(c, 124 + i * 138, G + 74, 46, i > 4 ? p.lit : p.light, { align: "center", weight: 600 })); }],
  ["butter", ["Small ones", "add up."], (p, t) => { rect(0, G, W, 500, p.deep); const tones = [p.accent, p.light, p.near, p.deep]; let n = 0; for (let r = 0; r < 6; r++) for (let i = 0; i < 6 - r; i++, n++) { const k = seg(t, n * 0.028, n * 0.028 + 0.22, outCubic); if (k > 0) rr(540 - (6 - r) * 74 + i * 148, G - (r + 1) * 104 + 8 - (1 - k) * 320, 140, 96, 10, tones[(i + r * 3) % 4]); } }],
];
function notices(t, d) {
  const each = TIMING.notices * B, i = Math.min(3, Math.floor(t / each)), u = t - i * each;
  const one = (j, s) => { const [name, words, draw] = NOTICED[j], p = PAL[name]; rect(0, 0, W, H, p.bg); row(-100, 1300, G, { seed: 200 + j * 7, s: 3.4, min: 90, max: 420, wall: p.far, win: null }); draw(p, s); text("Savvo notices", 84, 350, 46, p.ink2, { weight: 600 }); heading(words, s + (j ? 0.3 : 0), p.ink, { y: 480, size: 112 }); };
  const drop = i < 3 ? seg(u, each - 0.26, each, (k) => k ** 2.4) : 0;
  if (drop > 0) one(i + 1, 0);
  at(W, H, 1, () => { g.translate(-W, -H); if (drop > 0) clipRound(0, 0, W, H, 60 * seg(drop, 0, 0.1), () => one(i, u)); else one(i, u); }, drop * 1.75);
}

/** 4e. The recaps, a row of them going over. */
const CARDS = ["train", "plate", "november", "cinema", "bill"];
function recaps(t, d) {
  const p = PAL.dusk, tiles = standing(CARDS.map(() => ({ h: 860, w: 484, gap: 150 })), 0), hits = TIMING.cards.map((b) => b * B), a = falling(tiles, hits, t, (s) => 1.2 * seg(s, 0, 0.8, (k) => k * k));
  rect(0, 0, W, H, p.bg); row(-100, 1300, G + 90, { seed: 15, s: 3.4, min: 230, max: 700, wall: p.far, win: mix(p.far, p.near, 0.5), lit: 0.14 }); rect(0, G + 90, W, 500, p.deep);
  at(560 - tiles[0].x - 1500 * seg(t, 0.05, d + 0.3, inOut), G + 90, 1, () => tiles.forEach((q, i) => at(q.x, 0, 1, () => clipRound(-484, -860, 484, 860, 28, () => g.drawImage(SCREENS[CARDS[i]], -484, -860, 484, 860)), a[i])));
  heading(["Recaps worth", "sharing."], t + 0.2, p.ink);
}

/** 4f. Night: the lights go out one after another, and nothing leaves. */
function privacy(t, d) {
  const p = PAL.forest;
  rect(0, 0, W, H, p.bg); sunMoon(830, 960, 110, 1);
  const wall = (seed, s, min, max, c, win, share) => { let x = -60; for (let i = 0; x < 1140; i++) { const w = lerp(26, 56, rnd(seed + i * 3.3)) * s, off = 0.7 + clamp(x / W) * 1.6; building(x, G + 60, w, lerp(min, max, rnd(seed + 9 + i * 5.7) ** 1.3), c, win, s, t > off ? 0.03 : share, SUN, seed + i); x += w * 1.06; } };
  wall(3, 3.1, 150, 520, p.far, mix(p.near, p.far, 0.4), 0.4); wall(41, 4.2, 80, 330, p.near, p.far, 0.6);
  rect(0, G + 60, W, 500, p.deep);
  heading(["Your messages", "never leave", "your phone."], t, p.ink);
}

/** 5. All of it again, as a row of dominoes that falls into a list. */
const REASONS = [["Logs payments by itself", "mint"], ["Asks when there's no SMS", "butter"], ["Shows your month as a city", "peach"], ["Tells you what changed", "lavender"], ["Stays on your phone", "forest"], ["Free. No ads. No account.", "dusk"]];
function reasons(t) {
  const len = 900, wide = 132, tiles = standing(REASONS.map(() => ({ h: len, w: wide, gap: 38 })), 32), flat = TIMING.flat * B, hits = TIMING.reasons.map((b) => b * B), a = falling(tiles, hits, t, (s) => (Math.PI / 2) * seg(s, 0, flat - hits.at(-1), (k) => k ** 2.2));
  rect(0, 0, W, H, SNOW); rect(0, 1580, W, 400, INK);
  const wideShot = seg(t, hits[3], flat - 0.1, inOut), z = lerp(1, 0.54, wideShot);
  const down = tiles.map((_, i) => i).reverse(); // the last one to fall lies at the bottom and moves first
  down.forEach((i) => {
    const q = tiles[i], [words, name] = REASONS[i], p = PAL[name], n = REASONS.length - 1 - i, k = seg(t, flat + 0.05 + n * 0.09, flat + 0.5 + n * 0.09, inOut);
    const c = [q.x + (len / 2) * Math.sin(a[i]) - (wide / 2) * Math.cos(a[i]), 1580 - (len / 2) * Math.cos(a[i]) - (wide / 2) * Math.sin(a[i])]; // its middle
    const x = lerp(c[0] * z + 14 * wideShot, 540, k), y = lerp(1580 - (1580 - c[1]) * z, 640 + i * 154 + wide / 2, k), turn = lerp(a[i], Math.PI / 2, k);
    at(x, y, lerp(z, 1, k), () => { rr(-len / 2, -wide / 2, len, wide, 30, p.bg); text(words, -len / 2 + 46, 19, 56, p.ink, { weight: 600 });
      const v = seg(t, flat + 0.5 + n * 0.09, flat + 0.8 + n * 0.09, outBack); if (v > 0) at(len / 2 - 72, 4, v, () => stroke("M-26-2L-8 16 26-20", p.ink, 11)); }, turn - Math.PI / 2);
  });
  heading(["Why Savvo?"], t, INK, { y: 470, size: 150 });
}

/** 6. Sunrise, the name, and where to get it. The first tile is still standing. */
const TAGLINE = "Get savvy with your money", CREDIT = "Music: “Inspired” by Kevin MacLeod (incompetech.com), CC BY 4.0";
let LAUNCHED = false;
function finale(t) {
  const hit = (TIMING.chord - TIMING.scenes.finale) * B, dawn = seg(t, 0.1, hit, (k) => k), p = dawn < 0.45 ? mixPal(PAL.rose, PAL.peach, dawn / 0.45) : mixPal(PAL.peach, PAL.mint, (dawn - 0.45) / 0.55), up = seg(t, 0.15, hit, outCubic);
  rect(0, 0, W, H, p.bg);
  cloud(80 + t * 12, 330, 4.4, p.far); cloud(790 + t * 8, 470, 3.6, p.far);
  mark(W / 2, lerp(1430, 560, up), 350, "#ffffff", GREEN);
  row(-160, 1300, 1450, { seed: 3, s: 3.1, min: 70, max: 215, wall: p.far, win: null }); row(-120, 1300, 1450, { seed: 41, s: 4.2, min: 50, max: 130, wall: p.near, win: p.far });
  rect(0, 1450, W, 500, p.deep); tree(130, 1450, 2.2, p);
  at(985, 1450, 1, () => payment(PAID[0], 100), 0.09 * Math.exp(-Math.max(0, t - hit) * 2.2) * Math.sin(Math.max(0, t - hit) * 11) * (t > hit ? 1 : 0));
  const n = seg(t, hit - 0.06, hit + 0.55, outQuint);
  if (n > 0) clipRect(0, 760, W, 300, () => text("savvo", W / 2, 960 + (1 - n) * 260, 245, p.ink, { font: DISPLAY, align: "center", spacing: -5 }));
  lines([TAGLINE], W / 2, 1068, 74, p.ink, t - hit - 0.3, { align: "center" });
  const c = seg(t, hit + 0.9, hit + 1.3, outBack);
  if (c > 0) at(W / 2, 1172, c, () => { rr(-330, -52, 660, 104, 52, p.deep); text(LAUNCHED ? "Get it on Google Play" : "Coming soon on Google Play", 0, 15, 43, "#f0fbf6", { align: "center", weight: 600 }); });
  alpha(seg(t, hit + 1.4, hit + 1.9), () => { text("savvo.afterhourslabs.space", W / 2, 1520, 42, "#a8e6cf", { align: "center", weight: 600 }); text(CREDIT, W / 2, 1570, 23, "#6fc3a3", { align: "center" }); });
}

// ---- the running order -----------------------------------------------------
const OPENING = [[0, TIMING.slam, dominoes], [TIMING.slam, TIMING.tick, question], [TIMING.tick, TIMING.reveal, tickLine], [TIMING.reveal, TIMING.scenes.sms, reveal]];
const S = TIMING.scenes, STANDING = [[S.sms, S.asks, sms], [S.asks, S.city, asks], [S.city, S.notices, city], [S.notices, S.recaps, notices], [S.recaps, S.privacy, recaps], [S.privacy, S.list, privacy], [S.list, S.finale, reasons], [S.finale, TIMING.end, finale]];
const paint = ([from, to, draw], t) => draw(Math.max(0, t - from * B), (to - from) * B);

/** Scene `one` tips over and knocks scene `two`; `s` is seconds since they touched. Both stand on the same floor. */
function knock(one, two, t, s) {
  const gap = 230, back = seg(s, -0.42, -0.04, inOut) - seg(s, 0.04, 0.5, inOut), z = 1 - 0.36 * back, k = seg(s, -0.16, 0.46, inOut), r = 90 * clamp(back * 4), lean = Math.asin(gap / H);
  const a = lean * clamp((s + 0.4) / 0.4) ** 2, b = s > 0 ? 0.055 * Math.exp(-s * 7) * Math.sin(s * 17) : 0;
  rect(0, 0, W, H, NIGHT);
  camera(lerp(W / 2, W * 1.5 + gap, k), H / 2 - 60 * back, z, () => {
    rect(-W * 2, H, W * 7, H, INK);
    at(W, H, 1, () => { g.translate(-W, -H); clipRound(0, 0, W, H, r, () => paint(one, t)); }, a);
    const foot = b >= 0 ? W : 0; at(W + gap + foot, H, 1, () => { g.translate(-foot, -H); clipRound(0, 0, W, H, r, () => paint(two, t)); }, b);
  });
}
function film(t) {
  const b = t / B, first = OPENING.find(([, to]) => b < to - 1e-6);
  if (first && t < S.sms * B - 0.42) return paint(first, t);
  const all = [OPENING.at(-1), ...STANDING];
  for (let i = 1; i < all.length; i++) { const s = t - all[i][0] * B; if (s >= -0.42 && s < 0.5) return knock(all[i - 1], all[i], t, s); }
  paint(STANDING.findLast(([from]) => b >= from), t);
}
