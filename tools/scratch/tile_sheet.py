# -*- coding: utf-8 -*-
"""Belirtilen bolgedeki 16px karolari etiketli sayfaya dizer."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

ATLAS = Path(r"C:\Users\eypal\KayipPiton\assets\sunnyside\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_Assets\Tileset\spr_tileset_sunnysideworld_16px.png")
OUT = Path(r"C:\Users\eypal\AppData\Local\Temp\opencode\tiles")
img = Image.open(ATLAS).convert("RGBA")
px = img.load()

region = tuple(int(v) for v in sys.argv[1].split(","))
name = sys.argv[2]
scale = int(sys.argv[3]) if len(sys.argv) > 3 else 3
x0, y0, x1, y1 = region
cols = (x1 - x0) // 16
rows = (y1 - y0) // 16
cell = 16 * scale + 6
sheet = Image.new("RGBA", (cols * cell, rows * cell), (40, 40, 48, 255))
d = ImageDraw.Draw(sheet)
for ty in range(rows):
    for tx in range(cols):
        gx = (x0 // 16) + tx
        gy = (y0 // 16) + ty
        t = img.crop((gx * 16, gy * 16, gx * 16 + 16, gy * 16 + 16)).resize((16 * scale, 16 * scale), Image.NEAREST)
        ox = tx * cell
        oy = ty * cell
        # magenta arka plan: saydamlik gorunur olsun
        bg = Image.new("RGBA", (16 * scale, 16 * scale), (255, 0, 255, 255))
        bg.alpha_composite(t)
        sheet.alpha_composite(bg, (ox, oy))
        d.text((ox + 1, oy + 1), "%d,%d" % (gx, gy), fill=(20, 20, 20, 255))
sheet.save(OUT / (name + ".png"))
print(name, sheet.size)
