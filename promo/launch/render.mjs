// Renders the film: several headless Chromes draw it a stretch at a time and send every frame to ffmpeg.
//   node render.mjs <Inspired.mp3> <out folder>
// Makes 9:16 and 4:5, each with "Coming soon on Google Play" and "Get it on Google Play" at the end.
import { spawn, execFileSync } from "node:child_process";
import fs from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";

const here = import.meta.dirname, repo = path.resolve(here, "../.."), [, , song, out] = process.argv, FPS = 60, W = 1080, H = 1920;
const CHROME = process.env.CHROME || "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "savvo-film-")); fs.mkdirSync(out, { recursive: true });
// Only the last stretch, from the sunrise on, differs between the two endings.
const cuts = [0, 9.5, 19, 28.5, 38, 45], parts = [...cuts.slice(0, -1).map((a, i) => ({ id: `p${i}`, a, z: cuts[i + 1] })), { id: "p4-out", a: 38, z: 45, launched: true }];

const video = (label, file) => ["-map", label, "-c:v", "libx264", "-preset", "medium", "-crf", "15", "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv", "-g", "120", file];
for (const p of parts) {
  p.ffmpeg = spawn("ffmpeg", ["-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", `${W}x${H}`, "-r", String(FPS), "-i", "-", "-filter_complex", "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p,split[a][b];[b]crop=1080:1350:0:250[c]", ...video("[a]", `${tmp}/${p.id}-tall.mp4`), ...video("[c]", `${tmp}/${p.id}-feed.mp4`)], { stdio: ["pipe", "inherit", "inherit"] });
  p.ended = new Promise((ok) => p.ffmpeg.on("close", ok));
}
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".png": "image/png", ".ttf": "font/ttf" };
const server = http.createServer((req, res) => {
  const [, kind, id] = req.url.split("/"), p = parts.find((q) => q.id === id);
  if (req.method === "POST" && p) {
    if (kind === "done") { p.ffmpeg.stdin.end(); return res.end(); }
    req.on("data", (d) => { if (!p.ffmpeg.stdin.write(d)) { req.pause(); p.ffmpeg.stdin.once("drain", () => req.resume()); } });
    return req.on("end", () => res.end());
  }
  const file = path.join(repo, decodeURIComponent(new URL(req.url, "http://x").pathname));
  if (!file.startsWith(repo + path.sep) || !fs.existsSync(file)) { res.statusCode = 404; return res.end(); }
  res.setHeader("content-type", TYPES[path.extname(file)] || "application/octet-stream"); fs.createReadStream(file).pipe(res);
});
await new Promise((ok) => server.listen(0, "127.0.0.1", ok));
const url = `http://127.0.0.1:${server.address().port}/promo/launch/src/film.html`;
for (const p of parts) p.chrome = spawn(CHROME, ["--headless=new", "--disable-gpu", `--user-data-dir=${tmp}/${p.id}`, "--no-first-run", `${url}?render=${p.id}&from=${Math.round(p.a * FPS)}&to=${Math.round(p.z * FPS)}&fps=${FPS}${p.launched ? "&launched" : ""}`], { stdio: "ignore" });
await Promise.all(parts.map(async (p) => { await p.ended; p.chrome.kill(); }));
server.close();

execFileSync("node", [path.join(here, "sound.mjs"), song, `${tmp}/sound.wav`], { stdio: "inherit" });
for (const [end, last] of [["coming-soon", "p4"], ["out-now", "p4-out"]]) for (const [shape, name] of [["tall", "9x16"], ["feed", "4x5"]]) {
  fs.writeFileSync(`${tmp}/list.txt`, ["p0", "p1", "p2", "p3", last].map((i) => `file '${tmp}/${i}-${shape}.mp4'`).join("\n"));
  execFileSync("ffmpeg", ["-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", `${tmp}/list.txt`, "-i", `${tmp}/sound.wav`, "-c:v", "copy", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", "-metadata", "title=Savvo", "-metadata", "comment=Music: Inspired by Kevin MacLeod (incompetech.com), CC BY 4.0", path.join(out, `savvo-launch-${name}-${end}.mp4`)], { stdio: "inherit" });
}
fs.rmSync(tmp, { recursive: true, force: true });
