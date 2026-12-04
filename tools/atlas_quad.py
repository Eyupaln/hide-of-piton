from PIL import Image, ImageDraw
import os

SRC = r"C:\Users\eypal\KayipPiton\assets\sunnyside\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_Assets\Tileset\spr_tileset_sunnysideworld_16px.png"
OUT = r"C:\Users\eypal\AppData\Local\Temp\opencode\tiles"
im = Image.open(SRC).convert("RGBA")

# Whole atlas split into 4 quadrants, scale 3, coords every 64px
S = 3
for qi, (x0, y0) in enumerate([(0, 0), (512, 0), (0, 512), (512, 512)]):
    x1, y1 = x0 + 512, y0 + 512
    crop = im.crop((x0, y0, x1, y1))
    big = crop.resize((512 * S, 512 * S), Image.NEAREST)
    bg = Image.new("RGBA", big.size, (255, 0, 255, 255))
    bg.alpha_composite(big)
    big = bg
    d = ImageDraw.Draw(big)
    for x in range(x0, x1 + 1, 16):
        px = (x - x0) * S
        c = (255, 40, 40, 160) if x % 64 == 0 else (255, 255, 255, 40)
        d.line([(px, 0), (px, 512 * S)], fill=c, width=1)
    for y in range(y0, y1 + 1, 16):
        py = (y - y0) * S
        c = (255, 40, 40, 160) if y % 64 == 0 else (255, 255, 255, 40)
        d.line([(0, py), (512 * S, py)], fill=c, width=1)
    for x in range(x0, x1, 64):
        for y in range(y0, y1, 64):
            px = (x - x0) * S
            py = (y - y0) * S
            d.text((px + 2, py + 1), f"{x//16},{y//16}", fill=(0, 0, 0, 255))
            d.text((px + 3, py + 2), f"{x//16},{y//16}", fill=(0, 255, 255, 255))
    big.save(os.path.join(OUT, f"quad{qi}.png"))
    print("saved", qi, big.size)
