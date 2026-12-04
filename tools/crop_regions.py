# -*- coding: utf-8 -*-
"""Atlasin secili bolgelerini buyutup kaydeder."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

ATLAS = Path(r"C:\Users\eypal\KayipPiton\assets\sunnyside\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_Assets\Tileset\spr_tileset_sunnysideworld_16px.png")
OUT = Path(r"C:\Users\eypal\AppData\Local\Temp\opencode\tiles")
img = Image.open(ATLAS).convert("RGBA")

regions = {
    "r_ground": (0, 0, 272, 272, 4),
    "r_house": (288, 96, 464, 208, 4),
    "r_fence": (0, 96, 180, 200, 4),
    "r_trees": (800, 0, 1024, 160, 3),
    "r_water": (160, 272, 264, 368, 4),
    "r_elements1": (560, 352, 780, 520, 3),
}
for name, (x0, y0, x1, y1, scale) in regions.items():
    crop = img.crop((x0, y0, x1, y1))
    w, h = crop.size
    big = crop.resize((w * scale, h * scale), Image.NEAREST)
    canvas = Image.new("RGBA", big.size, (255, 0, 255, 255))
    canvas.alpha_composite(big)
    d = ImageDraw.Draw(canvas)
    for x in range(x0 - x0 % 16, x1 + 1, 16):
        if x < x0:
            continue
        d.line([((x - x0) * scale, 0), ((x - x0) * scale, big.size[1])], fill=(255, 0, 255, 120))
    for y in range(y0 - y0 % 16, y1 + 1, 16):
        if y < y0:
            continue
        d.line([(0, (y - y0) * scale), (big.size[0], (y - y0) * scale)], fill=(255, 0, 255, 120))
    canvas.save(OUT / (name + ".png"))
    print(name, img.size, "->", canvas.size)
