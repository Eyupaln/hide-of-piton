from PIL import Image, ImageDraw
import os

SRC = r"C:\Users\eypal\KayipPiton\assets\sunnyside\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_Assets\Tileset\spr_tileset_sunnysideworld_16px.png"
OUT = r"C:\Users\eypal\AppData\Local\Temp\opencode\tiles"
im = Image.open(SRC).convert("RGBA")

CROPS = {
    "p_path": (96, 0, 208, 192, 8),
    "p_grassdetail": (0, 0, 96, 128, 10),
    "p_stone": (640, 0, 800, 128, 7),
}
for name, (x0, y0, x1, y1, S) in CROPS.items():
    crop = im.crop((x0, y0, x1, y1))
    w, h = crop.size
    big = crop.resize((w * S, h * S), Image.NEAREST)
    bg = Image.new("RGBA", big.size, (255, 0, 255, 255))
    bg.alpha_composite(big)
    big = bg
    d = ImageDraw.Draw(big)
    for x in range(x0, x1 + 1, 16):
        px = (x - x0) * S
        d.line([(px, 0), (px, h * S)], fill=(255, 0, 0, 110), width=1)
    for y in range(y0, y1 + 1, 16):
        py = (y - y0) * S
        d.line([(0, py), (w * S, py)], fill=(255, 0, 0, 110), width=1)
    for tx in range(x0 // 16, x1 // 16):
        for ty in range(y0 // 16, y1 // 16):
            px = (tx * 16 - x0) * S
            py = (ty * 16 - y0) * S
            d.text((px + 2, py + 1), f"{tx},{ty}", fill=(0, 0, 0, 255))
            d.text((px + 3, py + 2), f"{tx},{ty}", fill=(255, 255, 0, 255))
    big.save(os.path.join(OUT, name + ".png"))
    print("saved", name, big.size)
