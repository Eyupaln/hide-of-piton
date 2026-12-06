from PIL import Image, ImageDraw
import os

SRC = r"C:\Users\eypal\KayipPiton\assets\sunnyside\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_Assets\Tileset\spr_tileset_sunnysideworld_16px.png"
OUT = r"C:\Users\eypal\AppData\Local\Temp\opencode\tiles"
im = Image.open(SRC).convert("RGBA")

CANDS = [
    ("house_blue_roof", 288, 96, 336, 160),
    ("house_green", 288, 272, 176, 112),
    ("house_orange", 288, 400, 176, 112),
    ("house_red", 288, 528, 176, 112),
    ("house_pink", 288, 656, 176, 112),
    ("blob1", 296, 0, 108, 102),
    ("tree_big", 851, 16, 122, 130),
    ("tree_small", 816, 16, 32, 32),
    ("fence_wood", 16, 112, 80, 64),
    ("water", 176, 288, 64, 64),
    ("pine", 16, 448, 48, 80),
    ("bale", 73, 457, 62, 62),
    ("barn", 144, 448, 80, 96),
    ("eave", 328, 231, 128, 25),
    ("door_s", 566, 368, 42, 96),
    ("bench", 576, 474, 64, 27),
    ("wall_log", 16, 192, 80, 32),
    ("wall_stone", 16, 240, 80, 32),
]

S = 3
pad = 12
label_h = 14
items = []
for name, x, y, w, h in CANDS:
    crop = im.crop((x, y, x + w, y + h))
    items.append((name, x, y, crop))

maxw = max(c[3].width * S for c in items) + 2 * pad
rows = []
total_h = 0
row = []
row_w = 0
for it in items:
    cw = it[3].width * S + pad
    if row_w + cw > 1400 and row:
        rows.append(row)
        row = []
        row_w = 0
    row.append(it)
    row_w += cw
if row:
    rows.append(row)

heights = [max(i[3].height * S for i in r) + label_h + pad for r in rows]
W = 1420
H = sum(heights) + pad
sheet = Image.new("RGBA", (W, H), (255, 0, 255, 255))
d = ImageDraw.Draw(sheet)
yy = pad
for ri, r in enumerate(rows):
    xx = pad
    for name, x, y, crop in r:
        big = crop.resize((crop.width * S, crop.height * S), Image.NEAREST)
        sheet.alpha_composite(big, (xx, yy + label_h))
        d.text((xx, yy), f"{name} {x},{y} {crop.width}x{crop.height}", fill=(0, 0, 0, 255))
        d.text((xx + 1, yy + 1), f"{name} {x},{y} {crop.width}x{crop.height}", fill=(255, 255, 0, 255))
        xx += crop.width * S + pad
    yy += heights[ri]
sheet.save(os.path.join(OUT, "contact_sheet.png"))
print("sheet", sheet.size)

# --- seamless grass tile search ---
def diff(a, b):
    return sum(abs(a[i] - b[i]) for i in range(4))

best = []
for ty in range(0, 40):
    for tx in range(0, 20):
        x0, y0 = tx * 16, ty * 16
        if x0 + 16 > 512 or y0 + 16 > 512:
            continue
        t = im.crop((x0, y0, x0 + 16, y0 + 16))
        p = t.load()
        # require mostly opaque and green
        op = sum(1 for yy in range(16) for xx in range(16) if p[xx, yy][3] > 200)
        if op < 240:
            continue
        rs = sum(p[xx, yy][0] for yy in range(16) for xx in range(16)) / 256
        gs = sum(p[xx, yy][1] for yy in range(16) for xx in range(16)) / 256
        bs = sum(p[xx, yy][2] for yy in range(16) for xx in range(16)) / 256
        if not (gs > rs + 5 and gs > bs + 20):
            continue
        e = 0
        for k in range(16):
            e += diff(p[0, k], p[15, k]) + diff(p[k, 0], p[k, 15])
        best.append((e, tx, ty, int(rs), int(gs), int(bs)))
best.sort()
print("--- seamless green tiles (err,tx,ty,rgb) ---")
for b in best[:12]:
    print(b)
