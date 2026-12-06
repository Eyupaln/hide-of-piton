# -*- coding: utf-8 -*-
"""Atlas icinden duz (tekrarlanabilir) zemin karolari bulur ve onizleme uretir."""
from pathlib import Path
from PIL import Image, ImageDraw
import statistics

ATLAS = Path(r"C:\Users\eypal\KayipPiton\assets\sunnyside\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_Assets\Tileset\spr_tileset_sunnysideworld_16px.png")
OUT = Path(r"C:\Users\eypal\AppData\Local\Temp\opencode\tiles")

img = Image.open(ATLAS).convert("RGBA")
W, H = img.size
px = img.load()
print("atlas", W, H)


def tile_stats(x, y, s=16):
    cols = []
    for yy in range(y, y + s):
        for xx in range(x, x + s):
            r, g, b, a = px[xx, yy]
            if a < 250:
                return None
            cols.append((r, g, b))
    avg = tuple(sum(c[i] for c in cols) // len(cols) for i in range(3))
    var = sum((c[0] - avg[0]) ** 2 + (c[1] - avg[1]) ** 2 + (c[2] - avg[2]) ** 2 for c in cols) // len(cols)
    return avg, var


def best(region, pred, label):
    x0, y0, x1, y1 = region
    results = []
    for y in range(y0, y1 - 16, 16):
        for x in range(x0, x1 - 16, 16):
            st = tile_stats(x, y)
            if not st:
                continue
            avg, var = st
            if not pred(avg):
                continue
            results.append((var, x, y, avg))
    results.sort()
    print(label, results[:5])
    return results[:5]


grass = best((0, 0, 272, 272), lambda a: a[1] > a[0] + 8 and a[1] > a[2] + 20, "GRASS")
dirt = best((0, 0, 700, 700), lambda a: a[0] > 150 and a[1] > 140 and a[2] < 120 and a[0] > a[2] + 40, "DIRT")
stone = best((0, 0, 1024, 1024), lambda a: abs(a[0] - a[1]) < 12 and abs(a[1] - a[2]) < 20 and 100 < a[0] < 175, "STONE")

sheet = Image.new("RGBA", (len(grass + dirt + stone) * 136, 136), (255, 0, 255, 255))
d = ImageDraw.Draw(sheet)
i = 0
for group in (grass, dirt, stone):
    for var, x, y, avg in group:
        t = img.crop((x, y, x + 16, y + 16)).resize((128, 128), Image.NEAREST)
        sheet.alpha_composite(t, (i * 136, 0))
        d.text((i * 136 + 2, 128), "%d,%d" % (x, y), fill=(0, 0, 0, 255))
        i += 1
sheet.save(OUT / "tile_candidates.png")
print("saved")
