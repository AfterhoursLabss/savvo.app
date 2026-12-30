// Draws the film at any moment. film.html?t=12.5 shows one frame, ?s=2 draws it in 4K, ?launched changes the last line.
const Q = new URLSearchParams(location.search), SCALE = +(Q.get("s") || 1);
const canvas = document.querySelector("canvas");
canvas.width = W * SCALE; canvas.height = H * SCALE;
g = canvas.getContext("2d", { alpha: false, willReadFrequently: Q.has("render") });
g.imageSmoothingQuality = "high";
const BEAT = TIMING.beat;
LAUNCHED = Q.has("launched");

function frame(t) {
  g.setTransform(SCALE, 0, 0, SCALE, 0, 0); g.globalAlpha = 1;
  film(t);
}
const load = (src) => new Promise((ok, no) => { const i = new Image(); i.onload = () => ok(i); i.onerror = () => no(src); i.src = src; });
const SHOTS_DIR = "../../../branding/play-store/src/screens/";
window.ready = (async () => {
  const names = { home: "phone-home", noticed: "phone-noticed", train: "card-train", cinema: "card-cinema", plate: "card-plate", bill: "card-bill", november: "card-november" };
  await Promise.all([document.fonts.load("400 40px Tenor", "savvo"), document.fonts.load("500 40px Figtree", "₹"), document.fonts.load("700 40px Figtree", "₹"), document.fonts.load("600 40px Figtree", "₹"),
    ...Object.entries(names).map(async ([k, f]) => (SCREENS[k] = await load(SHOTS_DIR + f + ".png")))]);
  frame(+(Q.get("t") || 0));
  if (Q.has("render")) await render(Q.get("render"), +Q.get("from"), +Q.get("to"), +Q.get("fps"));
  if (Q.has("sheet")) sheet(Q.get("sheet").split(",").map(Number), +(Q.get("cols") || 4));
  document.title = "ready";
})();
/** Sends every frame of one stretch to render.mjs, in order. */
async function render(part, from, to, fps) {
  for (let n = from; n < to; n++) { frame(n / fps); await fetch(`/frame/${part}`, { method: "POST", body: g.getImageData(0, 0, canvas.width, canvas.height).data }); }
  await fetch(`/done/${part}`, { method: "POST" });
}
/** Many moments side by side, to look at the film as a storyboard. Times are in beats. */
function sheet(beats, cols) {
  const w = 324, h = 576, out = document.createElement("canvas"); out.width = w * cols; out.height = h * Math.ceil(beats.length / cols);
  const c = out.getContext("2d"); c.imageSmoothingQuality = "high";
  beats.forEach((b, i) => { frame(b * BEAT); c.drawImage(canvas, (i % cols) * w, Math.floor(i / cols) * h, w - 4, h - 4); });
  canvas.replaceWith(out);
}
