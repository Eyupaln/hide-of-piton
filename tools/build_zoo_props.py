"""Hayvanat bahçesi eşyalarını kodla çizer -> art/sunny/

  prop_lamp.png       10x30   fener direği
  prop_bin.png        12x14   çöp kutusu
  prop_fountain.png   4 x 48x34  fıskiye (su animasyonu)
  prop_arch.png       136x76  giriş kemeri (yazısı oyunda tabela olarak eklenir)
  art/_props_preview.png

Kullanım:  python tools/build_zoo_props.py
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image

from build_zoo_animals import Canvas, tone

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "sunny"

IRON = (66, 70, 84, 255)
WOOD = (150, 96, 56, 255)
STONE = (176, 174, 168, 255)
WATER = (92, 176, 232, 255)
FOAM = (226, 244, 255, 255)


def lamp() -> Image.Image:
    cv = Canvas(10, 30)
    cv.rect(2, 27, 7, 29, IRON)                       # ayak
    cv.rect(4, 9, 5, 27, IRON)                        # direk
    cv.rect(4, 9, 4, 27, tone(IRON, 1.25))            # parlak kenar
    cv.rect(1, 2, 8, 8, IRON)                         # fener kafesi
    cv.rect(2, 3, 7, 7, (255, 222, 120, 255))         # sıcak ışık
    cv.rect(2, 3, 3, 4, (255, 246, 200, 255))
    cv.rect(3, 0, 6, 1, IRON)                         # şapka
    return cv.image()


def trash_bin() -> Image.Image:
    cv = Canvas(12, 14)
    green = (74, 146, 92, 255)
    cv.rect(2, 4, 9, 13, green)
    for x in (3, 6, 8):
        cv.rect(x, 5, x, 12, tone(green, 0.8))        # dikey çıtalar
    cv.rect(1, 2, 10, 3, tone(green, 1.15))           # kapak
    cv.rect(5, 0, 6, 1, IRON)                         # tutamak
    return cv.image()


def fountain(f: int) -> Image.Image:
    cv = Canvas(48, 34)
    cv.ellipse(24, 26, 22, 7, STONE)                  # havuz taşı
    cv.ellipse(24, 25, 19, 5, WATER, shade=False)     # su
    cv.ellipse(24, 24, 19, 1.2, tone(WATER, 1.15), shade=False)
    cv.rect(22, 12, 26, 25, STONE)                    # orta sütun
    cv.ellipse(24, 12, 7, 2.5, STONE)                 # üst çanak
    cv.ellipse(24, 11.5, 5, 1.4, WATER, shade=False)
    # fışkıran su: kare kare yükselip yanlara düşen damlalar
    top = 3 + (f % 2)
    cv.rect(23, top, 25, 11, FOAM)
    for k, (dx, dy) in enumerate([(-5, 6), (5, 6), (-8, 12), (8, 12), (-12, 18), (12, 18)]):
        if (k + f) % 2 == 0:
            cv.ellipse(24 + dx, top + dy, 1, 1, FOAM, shade=False)
    # su halkaları
    for x in ((10, 36), (14, 32), (18, 30), (12, 34))[f]:
        cv.dot(x, 25, FOAM)
    return cv.image()


def arch() -> Image.Image:
    cv = Canvas(136, 76)
    for x0 in (4, 120):                               # iki kalın ağaç direk
        cv.rect(x0 - 2, 68, x0 + 13, 75, STONE)       # taş kaide
        cv.rect(x0, 10, x0 + 11, 67, WOOD)
        cv.rect(x0, 10, x0 + 2, 67, tone(WOOD, 1.2))
        cv.rect(x0 + 9, 10, x0 + 11, 67, tone(WOOD, 0.8))
        for y in (24, 44):                            # sarmaşık yaprakları
            for dx, dy in ((1, 0), (3, 2), (6, 1), (8, 3), (10, 0)):
                cv.dot(x0 + dx, y + dy, (86, 164, 72, 255))
    cv.rect(0, 4, 135, 11, WOOD)                      # üst kiriş
    cv.rect(0, 4, 135, 5, tone(WOOD, 1.2))
    cv.rect(26, 12, 109, 30, (236, 214, 160, 255))    # asılı tabela (yazı oyunda)
    cv.rect(26, 28, 109, 30, (206, 180, 124, 255))
    for x in (34, 100):                               # tabela ipleri
        cv.rect(x, 11, x, 12, IRON)
    return cv.image()


def main() -> None:
    lamp().save(OUT / "prop_lamp.png")
    trash_bin().save(OUT / "prop_bin.png")
    frames = [fountain(f) for f in range(4)]
    strip = Image.new("RGBA", (48 * 4, 34))
    for i, fr in enumerate(frames):
        strip.alpha_composite(fr, (48 * i, 0))
    strip.save(OUT / "prop_fountain.png")
    a = arch()
    a.save(OUT / "prop_arch.png")

    prev = Image.new("RGBA", (200, 120), (96, 180, 84, 255))
    prev.alpha_composite(a, (2, 2))
    prev.alpha_composite(lamp(), (142, 2))
    prev.alpha_composite(trash_bin(), (160, 2))
    prev.alpha_composite(frames[0], (142, 40))
    prev.alpha_composite(frames[1], (142, 80))
    prev.resize((1000, 600), Image.NEAREST).save(ROOT / "art" / "_props_preview.png")
    print("-> eşyalar hazır")


if __name__ == "__main__":
    main()
