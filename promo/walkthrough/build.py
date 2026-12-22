#!/usr/bin/env python3
"""Builds the Savvo walkthrough video (1920x1080) from scenes.json, the screen recordings in clips/
and the voice lines in audio/ (made from script.tsv; see README.md).

Steps: timeline.js for the page -> phone screen track -> voice-over track -> page frames with
headless Chrome -> composite. Usage: python3 build.py [--jobs 8] [--only-frames N]
"""
import argparse, json, os, shutil, subprocess, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
CHROME = os.environ.get("CHROME", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")
# Where the phone's screen sits in the 1920x1080 frame (matches .phone .hole in walkthrough.html).
SX, SY, SW, SH, SR = 1252, 100, 396, 880, 50
VO_LEAD = 0.6  # seconds of quiet at the start of each scene before its line


def run(*cmd):
    subprocess.run(cmd, check=True)


def ff(*args):
    run("ffmpeg", "-loglevel", "error", "-y", *args)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--jobs", type=int, default=8)
    ap.add_argument("--only-frames", type=int, default=0, help="render just this many frames (preview)")
    ap.add_argument("--redo", type=float, nargs=2, metavar=("FROM", "TO"),
                    help="keep the existing frames and re-render only those between these seconds")
    a = ap.parse_args()

    cfg = json.load(open(os.path.join(HERE, "scenes.json")))
    fps, scenes = cfg["fps"], cfg["scenes"]
    t = 0.0
    for s in scenes:
        s["start"] = round(t, 3)
        t += s["dur"]
    total = t
    with open(os.path.join(HERE, "src", "timeline.js"), "w") as f:
        f.write("// Written by build.py from scenes.json. Do not edit.\nconst TIMELINE = "
                + json.dumps({"scenes": [{"id": s["id"], "start": s["start"], "dur": s["dur"]} for s in scenes]})
                + ";\n")

    work = os.path.join(HERE, "build")
    os.makedirs(work, exist_ok=True)

    # 1. Phone screen track: each chapter's segments, sped up (or held on the last frame) to fit its scene.
    pieces = []
    for s in scenes:
        if "clip" not in s:
            continue
        # Screen recordings have a variable frame rate (no frames while the screen is still): make them constant first.
        src = os.path.join(work, "cfr-" + s["clip"] + ".mp4")
        if not os.path.exists(src):
            ff("-i", os.path.join(HERE, cfg["clipsDir"], s["clip"] + ".mp4"), "-vf", f"setpts=PTS-STARTPTS,fps={fps}",
               "-c:v", "libx264", "-crf", "10", "-pix_fmt", "yuv420p", src)
        segs = s["segs"]
        length = sum(b - e for e, b in segs)
        parts = "".join(f"[0:v]trim={e}:{b},setpts=PTS-STARTPTS,fps={fps}[s{i}];" for i, (e, b) in enumerate(segs))
        joined = "".join(f"[s{i}]" for i in range(len(segs))) + f"concat=n={len(segs)}:v=1:a=0[c];"
        if length > s["dur"]:
            fit = f"[c]setpts=PTS*{s['dur'] / length:.5f},fps={fps}[f];"
        else:
            fit = "[c]null[f];"
        fit = fit.replace("[f];", "[g];") + f"[g]tpad=stop_mode=clone:stop_duration={s['dur']:.3f}[f];"
        out = os.path.join(work, f"screen-{s['id']}.mp4")
        ff("-i", src, "-filter_complex", parts + joined + fit + f"[f]scale={SW}:{SH}:flags=lanczos,setsar=1[o]",
           "-map", "[o]", "-t", f"{s['dur']}", "-r", str(fps), "-c:v", "libx264", "-crf", "12", "-pix_fmt", "yuv420p", out)
        pieces.append(out)
    lst = os.path.join(work, "screens.txt")
    open(lst, "w").write("".join(f"file '{p}'\n" for p in pieces))
    screen = os.path.join(work, "screen.mp4")
    ff("-f", "concat", "-safe", "0", "-i", lst, "-c", "copy", screen)

    # Rounded-corner mask for the screen.
    mask = os.path.join(work, "mask.png")
    ff("-f", "lavfi", "-i", f"color=black:s={SW}x{SH}", "-frames:v", "1", "-vf",
       f"format=gray,geq=lum='if(lte(pow(max(max({SR}-X,X-{SW - 1 - SR}),0),2)+pow(max(max({SR}-Y,Y-{SH - 1 - SR}),0),2),{SR * SR}),255,0)'",
       mask)

    # 2. Voice-over: each scene's line placed VO_LEAD seconds into it.
    lines = [s for s in scenes if os.path.exists(os.path.join(HERE, "audio", s["id"] + ".aiff"))]
    inputs, chains = [], []
    for i, s in enumerate(lines):
        inputs += ["-i", os.path.join(HERE, "audio", s["id"] + ".aiff")]
        ms = int((s["start"] + VO_LEAD) * 1000)
        chains.append(f"[{i}:a]aresample=48000,aformat=channel_layouts=stereo,adelay={ms}|{ms}[a{i}]")
    vo = os.path.join(work, "voice.wav")
    ff(*inputs, "-filter_complex", ";".join(chains) + ";" + "".join(f"[a{i}]" for i in range(len(lines)))
       + f"amix=inputs={len(lines)}:normalize=0,apad,atrim=0:{total},loudnorm=I=-16:TP=-1.5:LRA=11[out]",
       "-map", "[out]", "-ar", "48000", vo)

    # 3. Page frames.
    frames = os.path.join(work, "frames")
    n = a.only_frames or int(round(total * fps))
    first_frame = 0
    if a.redo:
        first_frame, last_frame = int(a.redo[0] * fps), min(int(a.redo[1] * fps), n - 1)
    else:
        shutil.rmtree(frames, ignore_errors=True)
        os.makedirs(frames)
        last_frame = n - 1
    page = "file://" + os.path.join(HERE, "src", "walkthrough.html")
    env = dict(os.environ, CHROME=CHROME, PAGE=page, FRAMES=frames, FPS=str(fps))
    frame_sh = os.path.join(HERE, "..", "video", "frame.sh")
    seq = subprocess.Popen(["seq", str(first_frame), str(last_frame)], stdout=subprocess.PIPE)
    subprocess.run(["xargs", "-P", str(a.jobs), "-n", "1", frame_sh], stdin=seq.stdout, env=env, check=True)
    got = len(os.listdir(frames))
    if got != n:
        raise SystemExit(f"error: {n - got} frames failed")
    if a.only_frames:
        print("Frames:", frames)
        return

    # 4. Composite: page frames, the screen track in the phone (fading with it), and the voice.
    chapters = [s for s in scenes if "clip" in s]
    first, last = chapters[0]["start"], chapters[-1]["start"] + chapters[-1]["dur"]
    out = os.path.join(HERE, "savvo-walkthrough-1080p.mp4")
    ff("-framerate", str(fps), "-i", os.path.join(frames, "f%05d.png"), "-i", screen, "-loop", "1", "-i", mask, "-i", vo,
       "-filter_complex",
       f"[2:v]format=gray,trim=duration={last - first}[m];"
       f"[1:v]format=yuva420p[sv];[sv][m]alphamerge,"
       f"fade=t=in:st=0:d=0.3:alpha=1,fade=t=out:st={last - first - 0.3}:d=0.3:alpha=1,"
       f"setpts=PTS+{first}/TB[scr];"
       f"[0:v][scr]overlay={SX}:{SY}:eof_action=pass,format=yuv420p[v]",
       "-map", "[v]", "-map", "3:a", "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-r", str(fps),
       "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-t", f"{total}", out)
    print("Video:", out, f"({total:.1f} s)")


if __name__ == "__main__":
    main()
