"""Render the Campus Shelf cover design as high-resolution local artwork."""
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parent.parent
entries = json.loads((root / "assets/starter/catalog.json").read_text())
width, height = 1100, 825
body = ImageFont.truetype(str(root / "assets/fonts/Manrope-800.ttf"), 83)
label = ImageFont.truetype(str(root / "assets/fonts/Manrope-800.ttf"), 35)

for entry in entries:
    design = Image.new("RGB", (width, height), entry["coverColor"])
    pen = ImageDraw.Draw(design)
    ink = entry["coverInk"]
    x, y = 958, 805
    for radius in [420, 488, 556]:
        pen.arc((x-radius, y-radius, x+radius, y+radius), 180, 288, ink, 7)
    pen.rounded_rectangle((53, 638, 296, 644), radius=3, fill=ink)
    pen.text((49, 61), f"THE CAMPUS SHELF / {entry['starterOrder']:02}", font=label, fill=ink)
    for row, line in enumerate(entry["coverLines"]):
        pen.text((48, 162 + 92 * row), line, font=body, fill="#FFF3DB")
    design.save(root / entry["coverAsset"], optimize=True)
