"""Oyunun kahramanı pitonu çizer: kıvrılmış, başı kalkık, dil çıkaran 4 kare.

Üretilen: art/sunny/animal_python.png  (4 kare yan yana, her kare 32x24)
          art/_python_preview.png       (8x büyütülmüş kontrol resmi)

Sunnyside paletine yakın renkler; 1 px koyu dış çizgi, üstte parlak, altta gölge,
sırtta kahverengi benekler (gerçek piton deseni).

Kullanım:  python tools/build_python_snake.py
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "sunny"

W, H = 32, 24
BODY = (190, 168, 72, 255)       # zeytin-sarı
SHADE = (142, 120, 48, 255)
LIGHT = (226, 206, 112, 255)
BLOTCH = (96, 62, 36, 255)       # koyu kahve semer deseni
BLOTCH_L = (128, 86, 50, 255)
OUTLINE = (58, 36, 28, 255)
EYE = (24, 18, 16, 255)
TONGUE = (222, 64, 74, 255)


def path(frame: int) -> list[tuple[float, float, float]]:
    """Kuyruktan başa noktalar: (x, y, yarıçap). Gövde yukarıdan bakılan sarmal."""
    pts = []
    cx, cy = 16.0, 16.0
    breathe = 0.25 if frame % 2 else 0.0
    # sarmal: içten dışa 1.6 tur, yassı elips (üstten 3/4 bakış)
    n = 70
    for i in range(n):
        t = i / (n - 1)
        ang = math.pi * 0.2 + t * math.tau * 1.6
        rad = 3.0 + t * 9.5
        r = 1.6 + t * 1.6 + breathe
        pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad * 0.55, r))
    # boyun: dış halkanın ucundan yukarı-sola kalkar
    x0, y0, _ = pts[-1]
    bob = (0, -1, -1, 0)[frame]
    hx, hy = 8.0, 7.0 + bob
    for i in range(1, 14):
        t = i / 13
        # hafif S kıvrımı
        x = x0 + (hx - x0) * t + math.sin(t * math.pi) * 2.5
        y = y0 + (hy - y0) * t
        pts.append((x, y, 3.0 - t * 0.6 + breathe))
    return pts


def render(frame: int) -> Image.Image:
    im = Image.new("RGBA", (W, H))
    px = im.load()
    owner = {}  # (x, y) -> (sıra, dx, dy, yarıçap)
    pts = path(frame)
    for idx, (x, y, r) in enumerate(pts):
        for py in range(int(y - r - 1), int(y + r + 2)):
            for pxx in range(int(x - r - 1), int(x + r + 2)):
                dx, dy = pxx + 0.5 - x, py + 0.5 - y
                if dx * dx + dy * dy <= r * r and 0 <= pxx < W and 0 <= py < H:
                    # sonra gelen (başa yakın) parça üstte çizilir
                    owner[(pxx, py)] = (idx, dx, dy, r)

    for (x, y), (idx, dx, dy, r) in owner.items():
        col = BODY
        if dy > r * 0.35:
            col = SHADE
        elif dy < -r * 0.45:
            col = LIGHT
        # sırt benekleri: gövde boyunca aralıklı, başta yok
        if idx < len(pts) - 5 and (idx // 5) % 2 == 0 and abs(dy) < r * 0.75:
            col = BLOTCH if dy > -r * 0.3 else BLOTCH_L
        px[x, y] = col

    # dış çizgi
    for y in range(H):
        for x in range(W):
            if (x, y) in owner:
                continue
            if any((x + ox, y + oy) in owner for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                px[x, y] = OUTLINE
    # halkalar arasındaki ayrım çizgisi: komşusu çok farklı sıradaysa koyu
    for (x, y), (idx, *_rest) in owner.items():
        below = owner.get((x, y + 1))
        if below and idx - below[0] > 20:
            px[x, y + 1] = OUTLINE

    # baş: sola bakar; göz üstte, dil burundan sola uzanır
    hx, hy, hr = pts[-1]
    ex, ey = int(round(hx - 1)), int(round(hy - 1))
    px[ex, ey] = EYE
    if frame in (1, 2):
        tx, ty = int(round(hx - hr - 1)), int(round(hy + 0.5))
        for k in range(3):
            px[tx - k, ty] = TONGUE
        px[tx - 3, ty - 1] = TONGUE
        px[tx - 3, ty + 1] = TONGUE
    return im


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    strip = Image.new("RGBA", (W * 4, H))
    for f in range(4):
        strip.alpha_composite(render(f), (W * f, 0))
    strip.save(OUT / "animal_python.png")
    prev = Image.new("RGBA", strip.size, (220, 196, 140, 255))   # kum zemin
    prev.alpha_composite(strip)
    prev.resize((strip.width * 8, strip.height * 8), Image.NEAREST).save(ROOT / "art" / "_python_preview.png")
    print("-> art/sunny/animal_python.png")


if __name__ == "__main__":
    main()
