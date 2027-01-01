"""A sheet of stills from takes, twelve each, labelled with frames after `ready`, and their kills.

    python tools/trailer/look.py slash second/slash     -> builds/trailer/work/look.png
"""
import re
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "builds" / "trailer"
sheets = []
for take in sys.argv[1:]:
    log = (OUT / "raw" / f"{take}.txt").read_text()
    marks = {k: int(v) for k, v in re.findall(r"MARK (\w+) (\d+)", log)}
    kills = [(int(a) - marks["ready"], int(b)) for a, b in re.findall(r"KOS (\d+) (\d+)", log)]
    print(take, {k: v - marks["ready"] for k, v in marks.items()}, "kills", kills)
    step = (marks["end"] - marks["ready"]) // 12
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", f"{marks['ready'] / 60:.4f}", "-i", str(OUT / "raw" / f"{take}.avi"), "-vf",
                          f"select='not(mod(n,{step}))',scale=480:270", "-frames:v", "12", "-fps_mode", "vfr", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True, check=True).stdout
    size = 480 * 270 * 3
    sheet = Image.new("RGB", (480 * 4, 270 * 3))
    for i in range(len(raw) // size):
        one = Image.frombytes("RGB", (480, 270), raw[i * size:(i + 1) * size])
        ImageDraw.Draw(one).text((6, 4), f"{take} +{i * step}", fill="white", stroke_width=2, stroke_fill="black")
        sheet.paste(one, (i % 4 * 480, i // 4 * 270))
    sheets.append(sheet)
whole = Image.new("RGB", (1920, 810 * len(sheets)))
for i, sheet in enumerate(sheets):
    whole.paste(sheet, (0, 810 * i))
(OUT / "work").mkdir(parents=True, exist_ok=True)
whole.save(OUT / "work" / "look.png")
