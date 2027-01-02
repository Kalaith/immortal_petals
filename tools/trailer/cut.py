"""Cuts the trailer from the takes in builds/trailer/raw (see Record.ps1): picture, words, the
game's own sound and the film's music, into builds/trailer. It opens and closes on docs/verification/youtube.png.

    python tools/trailer/cut.py --film=second   the second trailer; the first without it
    python tools/trailer/cut.py --stills   and a sheet of stills to look at, one a shot
    python tools/trailer/cut.py --sound    only the sound again, over the last picture
"""
import hashlib
import importlib
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.io import wavfile

import score

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "builds" / "trailer"
RAW = OUT / "raw"
CARD = ROOT / "docs/verification/youtube.png"
PAINTING = ROOT / "assets/title/frost.png"
FPS = 60
RATE = score.RATE
BRUSH = ROOT / "assets/fonts/KaushanScript-Regular.ttf"
FINE = ROOT / "assets/fonts/Courgette-Regular.ttf"
CREAM = (255, 246, 228)

# A film is a file of its own, film_<name>.py:
# NAME   what the finished file is called
# CUT    (name of the moment or "", take, where in it as frames from a mark, beats long, {flash, in, out, ...})
#        Every length is in beats of half a second, so each cut falls on the music.
# WORDS  (moment, seconds in, seconds long, words, second line, colour, size, height, and maybe
#        {x, anchor, plain: no halo, fine: the finer face})
# music  given the moments and the length, the sound of it
FILM = importlib.import_module("film_" + next((a.split("=")[1] for a in sys.argv if a.startswith("--film=")), "first"))
CUT, WORDS = FILM.CUT, FILM.WORDS
WORK = OUT / "work" / FILM.__name__
STILL = ("black", "card", "painting")
GRADES = {"": "eq=contrast=1.06:saturation=1.08", "high": "eq=contrast=1.32:brightness=-0.09:saturation=1.5"}


def run(*args):
    subprocess.run([str(a) for a in args], check=True)


def frame(take, where):
    """`cast-10` is 10 frames before the take's mark `cast`."""
    if take in STILL:
        return 0
    mark, sign, by = re.match(r"(\w+?)([+-])(\d+)$", where).groups()
    marks = dict(re.findall(r"MARK (\w+) (\d+)", (RAW / f"{take}.txt").read_text()))
    return int(marks[mark]) + int(sign + by)


def layout():
    rows, at, moments = [], 0.0, {}
    for name, take, first, beats, how in CUT:
        first, long = frame(take, first), beats * score.BEAT
        if take not in STILL:
            last = int(re.search(r"MARK end (\d+)", (RAW / f"{take}.txt").read_text()).group(1))
            assert first + long * FPS <= last, f"{take} ends before its shot does"
        rows.append((at, take, first, long, how))
        if name:
            moments[name] = at
        at += long
    return rows, moments, at


def words_picture(path, text, under, colour, size, y, how=None):
    """Brushed words in a soft dark halo, so that they read over anything."""
    how = how or {}
    x, anchor = how.get("x", 960), how.get("anchor", "mm")
    big, small = ImageFont.truetype(str(FINE if "fine" in how else BRUSH), size), ImageFont.truetype(str(FINE), int(size * 0.5))

    def write(layer, big_fill, small_fill, edge):
        draw = ImageDraw.Draw(layer)
        draw.text((x, y), text, font=big, fill=big_fill, anchor=anchor, stroke_width=edge, stroke_fill=big_fill)
        if under:
            draw.text((x, y + size * 0.9), under, font=small, fill=small_fill, anchor=anchor, stroke_width=edge, stroke_fill=small_fill)

    if "plain" in how:
        out = Image.new("RGBA", (1920, 1080), (*colour, 0))
        write(out, (*colour, 255), (*colour, 255), 0)
        out.save(path)
        return
    ink = (22, 14, 30, 255)
    dark = Image.new("RGBA", (1920, 1080), (22, 14, 30, 0))
    write(dark, ink, ink, 5)
    out = dark.filter(ImageFilter.GaussianBlur(22))
    for blur in (22, 9, 3):
        out = Image.alpha_composite(out, dark.filter(ImageFilter.GaussianBlur(blur)))
    write(out, (*colour, 255), (*CREAM, 255), 0)
    out.save(path)


def wipe(args, chain, row):
    """The older take first, each side with its name on its own half, then the newer one drawn over it."""
    _at, _take, first, long, how = row
    wait, lasts = FILM.turn(long / score.BEAT)
    old = how["then"]
    log = (RAW / f"{old}.txt").read_text()
    # Both from the same moment after `ready`, so that the camera stands in the same place.
    began = int(re.search(r"MARK ready (\d+)", log).group(1)) + first - int(re.search(r"MARK ready (\d+)", (RAW / f"{row[1]}.txt").read_text()).group(1))
    grade = GRADES[how.get("grade", "")]
    args[1] = f"{first / FPS + wait:.5f}"
    args += ["-ss", f"{began / FPS:.5f}", "-t", f"{wait + lasts + 0.1:.4f}", "-i", RAW / f"{old}.avi", "-i", WORK / "then.png", "-i", WORK / "now.png"]
    edge = f"1920*(t-{wait})/{lasts}"
    chains = [
        f"[1:v]setpts=PTS-STARTPTS,fps={FPS},{grade},format=yuv420p[o]", "[o][2:v]overlay,settb=1/60[old]",
        f"[0:v]setpts=PTS-STARTPTS,fps={FPS},{grade},format=yuv420p[n]", "[n][3:v]overlay,settb=1/60[new]",
        f"[old][new]xfade=transition=wiperight:duration={lasts}:offset={wait}[both]", f"color=0xfff6e4:s=8x1080:r={FPS}:d={long}[line]",
        f"[both][line]overlay=x='if(between(t,{wait},{wait + lasts}),{edge}-4,-20)':y=0:eof_action=pass[seen]",
    ]
    return "[seen]" + chain.split(grade + ",", 1)[1], chains


def shot(i, row, texts):
    """One shot, with whatever words fall over it, as a file of its own."""
    at, take, first, long, how = row
    n = round(long * FPS)
    if take == "black":
        args, chain = ["-f", "lavfi", "-t", long, "-i", f"color=black:s=1920x1080:r={FPS}"], "[0:v]"
    elif take in ("card", "painting"):
        args = ["-i", CARD if take == "card" else PAINTING]
        # Drawn large first, or the slow move would go in steps.
        chain = f"[0:v]scale=3840:-1:flags=lanczos,zoompan=z='1.0+0.00014*on':x='(iw-iw/zoom)*0.35':y='(ih-ih/zoom)*0.45':d={n}:s=1920x1080:fps={FPS},"
    else:
        args = ["-ss", f"{first / FPS:.5f}", "-t", f"{long + 0.1:.4f}", "-i", RAW / f"{take}.avi"]
        chain = f"[0:v]setpts=PTS-STARTPTS,fps={FPS},{GRADES[how.get('grade', '')]},"
        if "closer" in how:
            # Into the middle, or about a place given as shares of the picture.
            x, y = how.get("about", (0.5, 0.5))
            chain += f"crop=iw/{how['closer']}:ih/{how['closer']}:(iw-ow)*{x}:(ih-oh)*{y},scale=1920:1080:flags=lanczos,"
    if "in" in how:
        chain += f"fade=t=in:d={how['in']},"
    if "flash" in how:
        chain += "fade=t=in:d=0.13:color=white,"
    if "out" in how:
        chain += f"fade=t=out:st={long - how['out']}:d={how['out']},"
    chains = []
    if "then" in how:
        chain, chains = wipe(args, chain, row)
    chains = chains + [chain + "scale=in_range=auto:out_range=tv:out_color_matrix=bt709,format=yuv420p,setsar=1[p0]"]
    k = 0
    for start, lasts, path in texts:
        skipped, wait = max(at - start, 0.0), max(start - at, 0.0)
        if start >= at + long - 0.01 or skipped >= lasts - 0.01:
            continue
        k += 1
        place = args.count("-i")
        args += ["-loop", 1, "-framerate", FPS, "-t", f"{lasts:.3f}", "-i", path]
        chains.append(f"[{place}:v]format=rgba,fade=t=in:d=0.18:alpha=1,fade=t=out:st={lasts - 0.25:.3f}:d=0.25:alpha=1,trim=start={skipped:.3f},setpts=PTS-STARTPTS+{wait:.3f}/TB[w{k}]")
        chains.append(f"[p{k - 1}][w{k}]overlay=eof_action=pass[p{k}]")
    done = WORK / f"shot{i:02d}.mp4"
    command = ["ffmpeg", "-v", "error", "-y", *args, "-filter_complex", ";".join(chains), "-map", f"[p{k}]", "-frames:v", n, "-r", FPS, "-threads", 3,
        "-c:v", "libx264", "-preset", "fast", "-crf", 18, "-pix_fmt", "yuv420p", "-color_range", "tv", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", done]
    # A shot is made again only when what it is made from has changed.
    sources = [Path(a) for a in args if isinstance(a, Path)]
    made_from = repr([str(a) for a in command] + [hashlib.md5(a.read_bytes()).hexdigest() if a.suffix == ".png" else a.stat().st_mtime_ns for a in sources])
    note = done.with_suffix(".from")
    if not (done.exists() and note.exists() and note.read_text() == made_from):
        note.unlink(missing_ok=True)
        run(*command)
        note.write_text(made_from)


def picture(rows, moments):
    """Each shot by itself, a few at a time, then joined as they are."""
    texts = [(moments[one[0]] + one[1], one[2], WORK / f"words{k}.png") for k, one in enumerate(WORDS)]
    with ThreadPoolExecutor(5) as pool:
        list(pool.map(lambda one: shot(one[0], one[1], texts), enumerate(rows)))
    (WORK / "shots.txt").write_text("".join(f"file 'shot{i:02d}.mp4'\n" for i in range(len(rows))))
    run("ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", 0, "-i", WORK / "shots.txt", "-c", "copy", WORK / "picture.mp4")


def take_sound(take, first, long):
    got = subprocess.run(["ffmpeg", "-v", "error", "-ss", f"{first / FPS:.5f}", "-t", f"{long + 0.1:.4f}", "-i", str(RAW / f"{take}.avi"),
                          "-vn", "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(got, "<f4").reshape(-1, 2).astype(float)


def sound(rows, moments, total):
    game = np.zeros((int(total * RATE) + RATE, 2))
    for at, take, first, long, _how in rows:
        if take in STILL:
            continue
        # A little over the cut, so that nothing clicks.
        x = take_sound(take, first, long + 0.12)[: int((long + 0.1) * RATE)].copy()
        ease, end = int(0.012 * RATE), int(0.1 * RATE)
        x[:ease] *= np.linspace(0, 1, ease)[:, None]
        x[-end:] *= np.linspace(1, 0, end)[:, None]
        i = int(at * RATE)
        game[i:i + len(x)] += x
    game = game[: int(total * RATE)]
    music = FILM.music(moments, total)[: len(game)]
    loud = lambda x: np.sqrt((x ** 2).mean())
    print(f"game {20 * np.log10(loud(game)):.1f} dB, music {20 * np.log10(loud(music)):.1f} dB before they are levelled")
    # The blades a little over the drums, pressed rather than cut.
    both = np.tanh(np.tanh(game / loud(game) * 0.13) + music / loud(music) * 0.12)
    # Nothing at all, just before the name.
    i, j = int((moments["black"] + 0.04) * RATE), int(moments["title"] * RATE)
    both[i:j] *= np.linspace(1, 0, j - i)[:, None] ** 6
    both[-RATE:] *= np.linspace(1, 0, RATE)[:, None]
    wavfile.write(WORK / "sound.wav", RATE, (np.clip(both, -1, 1) * 32000).astype("<i2"))


def loudness(path):
    """Of the whole of it, in LUFS. Turned up as one, so that the quiet parts stay quiet."""
    said = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-vn", "-i", str(path), "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True, check=True).stderr
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", said)[-1])


def main():
    WORK.mkdir(parents=True, exist_ok=True)
    rows, moments, total = layout()
    for k, (_moment, _in, _long, *words) in enumerate(WORDS):
        words_picture(WORK / f"words{k}.png", *words)
    for side, text, x in (("then", "First trailer", 1500), ("now", "Now", 420)):
        words_picture(WORK / f"{side}.png", text, "", CREAM, 84, 110, {"x": x})
    with ThreadPoolExecutor(2) as both:
        waits = [both.submit(sound, rows, moments, total)]
        if "--sound" not in sys.argv:
            waits.append(both.submit(picture, rows, moments))
        for one in waits:
            one.result()
    done = OUT / f"{FILM.NAME}.mp4"
    run("ffmpeg", "-v", "error", "-y", "-i", WORK / "picture.mp4", "-i", WORK / "sound.wav", "-c:v", "copy", "-af", f"volume={-14.0 - loudness(WORK / 'sound.wav'):.2f}dB,alimiter=limit=0.85:level=false",
        "-ar", RATE, "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", done)
    if "--stills" in sys.argv:
        pick = "+".join(f"eq(n,{round((at + long * 0.6) * FPS)})" for at, _take, _first, long, _how in rows)
        run("ffmpeg", "-v", "error", "-y", "-i", done, "-an", "-vf", f"select='{pick}',scale=480:-1,tile=4x10", "-frames:v", 1, "-fps_mode", "vfr", WORK / "stills.png")
    print(f"{total:.1f} s, {loudness(done):.1f} LUFS, {done}")


if __name__ == "__main__":
    main()
