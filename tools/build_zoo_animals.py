"""Hayvanat bahçesi hayvanlarını kodla piksel piksel çizer (4 karelik animasyon şeridi).

Üretilen (art/sunny/):
  animal_cat.png      24x16  kare  yürüyen kedi
  animal_lion.png     32x24  kare  yürüyen aslan
  animal_penguin.png  16x20  kare  paytak paytak yürüyen penguen
  animal_monkey.png   20x20  kare  zıplayan maymun
  animal_giraffe.png  32x48  kare  boynunu sallayarak yürüyen zürafa
  art/_zoo_preview.png  8x büyütülmüş kontrol resmi

Hepsi sağa bakar (oyundaki diğer Sunnyside hayvanları gibi); sola yürürken
oyun resmi aynalar. 1 px koyu dış çizgi + üstte açık, altta koyu ton.

Kullanım:  python tools/build_zoo_animals.py
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "sunny"
OUTLINE = (52, 34, 30, 255)


def tone(c, k: float):
    return (max(0, min(255, int(c[0] * k))), max(0, min(255, int(c[1] * k))),
            max(0, min(255, int(c[2] * k))), 255)


class Canvas:
    """Basit piksel tuvali: şekiller sırayla boyanır, sonunda dış çizgi eklenir."""

    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.px: dict[tuple[int, int], tuple] = {}

    def dot(self, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[(x, y)] = c

    def ellipse(self, cx, cy, rx, ry, c, shade=True):
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                dx, dy = (x + 0.5 - cx) / max(rx, 0.1), (y + 0.5 - cy) / max(ry, 0.1)
                if dx * dx + dy * dy <= 1.0:
                    col = c
                    if shade and dy > 0.45:
                        col = tone(c, 0.8)
                    elif shade and dy < -0.55:
                        col = tone(c, 1.12)
                    self.dot(x, y, col)

    def rect(self, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                self.dot(x, y, c)

    def line(self, pts, c, r=0.5):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
            for i in range(n + 1):
                t = i / n
                x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                if r <= 0.5:
                    self.dot(x, y, c)
                else:
                    self.ellipse(x, y, r, r, c, shade=False)

    def image(self, outline=True) -> Image.Image:
        im = Image.new("RGBA", (self.w, self.h))
        p = im.load()
        for (x, y), c in self.px.items():
            p[x, y] = c
        if outline:
            for y in range(self.h):
                for x in range(self.w):
                    if (x, y) in self.px:
                        continue
                    if any((x + a, y + b) in self.px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                        p[x, y] = OUTLINE
        return im


def legs(cv, xs, top, length, c, frame):
    """Dört bacak; çapraz bacaklar birlikte kalkar (yürüyüş)."""
    for i, x in enumerate(xs):
        lift = 1 if (i + frame) % 2 == 0 and frame % 2 == 1 else 0
        cv.rect(x, top, x + 1, top + length - lift, tone(c, 0.85))


# ---------------------------------------------------------------- kedi
def cat(f: int) -> Image.Image:
    cv = Canvas(24, 16)
    fur, dark = (236, 152, 70, 255), (190, 104, 44, 255)
    bob = 1 if f in (1, 3) else 0
    cv.line([(5, 10), (3, 7), (3, 4 + (f % 2))], fur, r=1.0)            # kuyruk
    legs(cv, [7, 10, 14, 17], 11, 3, fur, f)
    cv.ellipse(12, 9 + bob * 0.5, 7, 3.2, fur)                          # gövde
    for x in (9, 12, 15):                                              # tekir çizgileri
        cv.rect(x, 6 + bob, x, 8 + bob, dark)
    cv.ellipse(19, 6, 3.3, 3, fur)                                      # baş
    cv.rect(17, 2, 17, 3, fur); cv.rect(21, 2, 21, 3, fur)              # kulaklar
    cv.dot(17, 1, fur); cv.dot(21, 1, fur)
    cv.dot(20, 5, (30, 30, 30, 255))                                    # göz
    cv.dot(22, 7, (240, 130, 150, 255))                                 # burun
    cv.rect(17, 8, 20, 8, (250, 230, 200, 255))                         # açık çene
    return cv.image()


# ---------------------------------------------------------------- aslan
def lion(f: int) -> Image.Image:
    cv = Canvas(32, 24)
    fur = (222, 170, 86, 255)
    mane = (168, 92, 40, 255)
    bob = 1 if f in (1, 3) else 0
    cv.line([(5, 13), (2, 10), (2, 6)], fur, r=0.7)                     # kuyruk
    cv.ellipse(2, 5, 1.6, 1.6, mane, shade=False)                       # kuyruk püskülü
    legs(cv, [8, 11, 18, 21], 16, 6, fur, f)
    cv.ellipse(14, 14 + bob * 0.5, 9, 4.5, fur)                         # gövde
    cv.ellipse(23, 10 + bob * 0.5, 6.5, 6.5, mane)                      # yele
    cv.ellipse(25, 11 + bob * 0.5, 3.6, 3.4, (232, 186, 104, 255))      # yüz
    cv.dot(25, 10 + bob, (30, 24, 20, 255)); cv.dot(27, 10 + bob, (30, 24, 20, 255))
    cv.rect(27, 12 + bob, 28, 12 + bob, (120, 70, 50, 255))             # burun
    return cv.image()


# ---------------------------------------------------------------- penguen
def penguin(f: int) -> Image.Image:
    cv = Canvas(16, 20)
    black, white = (44, 48, 64, 255), (240, 240, 236, 255)
    orange = (246, 150, 40, 255)
    sway = (0, 1, 0, -1)[f]
    lf = 1 if f == 1 else 0
    rf = 1 if f == 3 else 0
    cv.rect(5, 18 - lf, 6, 18 - lf, orange)                             # ayaklar
    cv.rect(9, 18 - rf, 10, 18 - rf, orange)
    cv.ellipse(8 + sway, 11, 5, 7, black)                               # gövde
    cv.ellipse(9 + sway, 12, 3.2, 5.2, white)                           # göğüs
    cv.ellipse(8 + sway, 4.5, 3.5, 3.2, black)                          # baş
    cv.dot(9 + sway, 4, white); cv.dot(10 + sway, 4, (20, 20, 20, 255))  # göz
    cv.rect(11 + sway, 5, 12 + sway, 5, orange)                         # gaga
    cv.line([(4 + sway, 9), (2 + sway, 13 + (f % 2))], black, r=0.6)    # kanat
    return cv.image()


# ---------------------------------------------------------------- maymun
def monkey(f: int) -> Image.Image:
    # Zıplama yukarı taşıyor; tepe kırpılmasın diye çizim 3 px aşağı alındı,
    # tuval 22 px yüksek (eski 20 px'te kafa yarım kalıyordu).
    cv = Canvas(20, 22)
    fur, face = (128, 82, 52, 255), (232, 192, 150, 255)
    hop = 3 + (0, -2, -3, -1)[f]
    cv.line([(5, 14 + hop), (2, 11 + hop), (2, 7 + hop), (4, 6 + hop)], fur, r=0.6)  # kıvrık kuyruk
    cv.rect(7, 16 + hop, 8, 18 + hop, tone(fur, 0.85))                  # bacaklar
    cv.rect(11, 16 + hop, 12, 18 + hop, tone(fur, 0.85))
    cv.ellipse(10, 12 + hop, 4.5, 4.8, fur)                             # gövde
    cv.ellipse(10.5, 13 + hop, 2.4, 3, face, shade=False)               # karın
    arm = -3 if f in (1, 2) else 0                                      # zıplarken kollar havada
    cv.line([(6, 11 + hop), (4, 14 + hop + arm)], fur, r=0.6)
    cv.line([(14, 11 + hop), (16, 14 + hop + arm)], fur, r=0.6)
    cv.ellipse(11, 5.5 + hop, 4, 3.8, fur)                              # baş
    cv.dot(7, 5 + hop, face); cv.dot(15, 5 + hop, face)                 # kulaklar
    cv.ellipse(12, 6 + hop, 2.6, 2.4, face, shade=False)                # yüz
    cv.dot(11, 5 + hop, (24, 18, 14, 255)); cv.dot(13, 5 + hop, (24, 18, 14, 255))
    return cv.image()


# ---------------------------------------------------------------- zürafa
def giraffe(f: int) -> Image.Image:
    cv = Canvas(32, 48)
    body, spot = (240, 196, 92, 255), (170, 104, 46, 255)
    sway = (0, 1, 0, -1)[f]
    for i, x in enumerate([8, 11, 19, 22]):                             # uzun bacaklar
        lift = 1 if (i + f) % 2 == 0 and f % 2 == 1 else 0
        cv.rect(x, 33, x + 1, 46 - lift, tone(body, 0.88))
    cv.line([(6, 29), (4, 33)], body)                                   # kuyruk
    cv.ellipse(15, 30, 10, 5, body)                                     # gövde
    cv.line([(21, 28), (24 + sway, 16), (25 + sway, 8)], body, r=1.6)   # boyun
    cv.ellipse(27 + sway, 6, 4, 2.6, body)                              # baş
    cv.rect(26 + sway, 1, 26 + sway, 3, spot); cv.rect(28 + sway, 1, 28 + sway, 3, spot)  # boynuzcuklar
    cv.dot(27 + sway, 5, (24, 18, 14, 255))
    for x, y in [(10, 28), (14, 31), (18, 28), (12, 33), (19, 32), (23, 23), (24 + sway, 18),
                 (24 + sway, 12)]:                                      # benekler
        cv.rect(x, y, x + 1, y + 1, spot)
    return cv.image()


ANIMALS = {"cat": cat, "lion": lion, "penguin": penguin, "monkey": monkey, "giraffe": giraffe}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    strips = []
    for name, fn in ANIMALS.items():
        frames = [fn(f) for f in range(4)]
        w, h = frames[0].size
        strip = Image.new("RGBA", (w * 4, h))
        for i, fr in enumerate(frames):
            strip.alpha_composite(fr, (w * i, 0))
        strip.save(OUT / f"animal_{name}.png")
        strips.append(strip)
        print(f"  animal_{name}.png {strip.size}")
    pw = max(s.width for s in strips)
    ph = sum(s.height + 4 for s in strips)
    prev = Image.new("RGBA", (pw, ph), (96, 180, 84, 255))
    y = 0
    for s in strips:
        prev.alpha_composite(s, (0, y))
        y += s.height + 4
    prev.resize((pw * 6, ph * 6), Image.NEAREST).save(ROOT / "art" / "_zoo_preview.png")


if __name__ == "__main__":
    main()
