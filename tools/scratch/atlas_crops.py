from PIL import Image, ImageDraw
import os, sys

SRC = r"C:\Users\eypal\KayipPiton\assets\sunnyside\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_Assets\Tileset\spr_tileset_sunnysideworld_16px.png"
OUT = r"C:\Users\eypal\AppData\Local\Temp\opencode\tiles"
os.makedirs(OUT, exist_ok=True)
im = Image.open(SRC).convert("RGBA")

BLOCKS = [
    ("a_ground", 0, 0, 256, 160),
    ("b_fence", 256, 0, 512, 176),
    ("c_blue", 480, 0, 768, 300),
    ("d_trees", 640, 0, 1024, 200),
    ("e_red", 224, 352, 512, 480),
    ("f_purple", 224, 608, 512, 768),
    ("g_objects", 512, 520, 900, 690),
    ("h_props", 512, 150, 800, 400),
]
S = 4
for name, x0, y0, x1, y1 in BLOCKS:
    crop = im.crop((x0, y0, x1, y1))
    w, h = crop.size
    big = crop.resize((w * S, h * S), Image.NEAREST)
    d = ImageDraw.Draw(big)
    for x in range(x0, x1 + 1, 16):
        px = (x - x0) * S
        col = (255, 60, 60, 90) if x % 64 == 0 else (255, 255, 255, 45)
        d.line([(px, 0), (px, h * S)], fill=col, width=1)
    for y in range(y0, y1 + 1, 16):
        py = (y - y0) * S
        col = (255, 60, 60, 90) if y % 64 == 0 else (255, 255, 255, 45)
        d.line([(0, py), (w * S, py)], fill=col, width=1)
    for x in range(x0, x1, 64):
        for y in range(y0, y1, 64):
            d.text(((x - x0) * S + 2, (y - y0) * S + 1), f"{x},{y}", fill=(0, 0, 0, 255))
            d.text(((x - x0) * S + 3, (y - y0) * S + 2), f"{x},{y}", fill=(255, 255, 0, 255))
    big.save(os.path.join(OUT, name + ".png"))
    print("saved", name, big.size)
