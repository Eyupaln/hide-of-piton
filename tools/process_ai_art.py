"""Kullanıcının tarayıcıdan ürettiği görselleri (art/ai_in/) oyun dosyalarına çevirir.

Kaynaklar 2048x2048 JPG ve arka planı düz magenta (#FF00FF). Bu betik:
  1. magenta arka planı şeffaf yapar (renk eşiği, kenardaki yarı saydam kenarları da temizler),
  2. tüm kareler için ORTAK bir kutuyu kırpar (kareler arasında boyut kaymasın diye),
  3. istenen yüksekliğe LANCZOS ile indirir ve alfayı sert (0/255) yapar,
  4. animasyonlu hayvanlar için 4 kareyi yatay şerit olarak birleştirir (animal.gd fw = genişlik/4).

Kullanım:
    python tools/process_ai_art.py            # tüm eşlemeleri üretir
    python tools/process_ai_art.py --dry-run  # hangi dosyanın nereye gideceğini yazar

Not: build_all_art.py yeniden çalışırsa build_zoo_animals.py ve build_sunnyside.py
bu çıktıların bir kısmının üstüne yazar. Bu yüzden üretimden sonra build_all_art çalıştırılmamalı.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art" / "ai_in"
SUNNY = ROOT / "art" / "sunny"

KEY = (255, 0, 255)
KEY_TOL = 90  # RGB uzaklık eşiği; kenardaki karışık pikseller de bu eşikte temizlenir


def chroma_key(img: Image.Image) -> Image.Image:
    """Magenta arka planı şeffaf yapar; alfa 0 veya 255 (sert kenar)."""
    rgba = img.convert("RGBA")
    px = rgba.load()
    w, h = rgba.size
    kr, kg, kb = KEY
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            d = abs(r - kr) + abs(g - kg) + abs(b - kb)
            px[x, y] = (r, g, b, 0 if d < KEY_TOL else 255)
    return rgba


MIN_LINE = 8  # bir satır/sütunda bu kadar opak piksel yoksa "gürültü" sayılır
MIN_RUN = 3  # kenardaki kısa JPEG artifaktlarını içerik sınırına katma


def content_bbox(alpha: Image.Image) -> tuple[int, int, int, int] | None:
    """Gerçek içeriğin kutusu: kenardaki tek tük kalmış magenta pikselleri yok sayar."""
    w, h = alpha.size
    px = alpha.load()
    cols = [sum(1 for y in range(h) if px[x, y]) for x in range(w)]
    rows = [sum(1 for x in range(w) if px[x, y]) for y in range(h)]

    def supported_bounds(counts: list[int]) -> tuple[int, int] | None:
        spans: list[tuple[int, int]] = []
        start: int | None = None
        for i, count in enumerate(counts + [0]):
            if count >= MIN_LINE:
                if start is None:
                    start = i
            elif start is not None:
                if i - start >= MIN_RUN:
                    spans.append((start, i))
                start = None
        if not spans:
            return None
        return spans[0][0], spans[-1][1]

    x_bounds = supported_bounds(cols)
    y_bounds = supported_bounds(rows)
    if x_bounds is None or y_bounds is None:
        return None
    return x_bounds[0], y_bounds[0], x_bounds[1], y_bounds[1]


def common_bbox(frames: list[Image.Image]) -> tuple[int, int, int, int]:
    """Tüm karelerin gerçek içeriğinin birleşik kutusu."""
    left, top, right, bottom = 10**9, 10**9, -1, -1
    for f in frames:
        bb = content_bbox(f.getchannel("A"))
        if bb is None:
            continue
        left, top = min(left, bb[0]), min(top, bb[1])
        right, bottom = max(right, bb[2]), max(bottom, bb[3])
    if right < 0:
        raise SystemExit("Kare boş: magenta eşiği her şeyi sildi")
    return left, top, right, bottom


def fit_height(img: Image.Image, height: int) -> Image.Image:
    """Yüksekliği verilen değere indirir, en-boy oranını korur; alfayı sertleştirir."""
    w = max(1, round(img.width * height / img.height))
    out = img.resize((w, height), Image.LANCZOS)
    a = out.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
    out.putalpha(a)
    return out


PAD = 2  # kare kenarından içeride bırakılan boşluk (kuyruk/boynuz kesilmesin)


def make_strip(paths: list[Path], frame_h: int, frame_w: int) -> Image.Image:
    """4 kareyi aynı kutudan ve AYNI ölçekle kırpıp tek satır şerit yapar.

    Ölçek, tüm karelerin ortak kutusuna göre seçilir: kare kare ölçeklenirse
    hayvan kareden kareye büyür/küçülür. Kenardan PAD piksel boşluk bırakılır.
    """
    frames = [chroma_key(Image.open(p)) for p in paths]
    box = common_bbox(frames)
    bw, bh = box[2] - box[0], box[3] - box[1]
    avail_w, avail_h = frame_w - 2 * PAD, frame_h - 2 * PAD
    scale = min(avail_w / bw, avail_h / bh)
    out_w, out_h = max(1, round(bw * scale)), max(1, round(bh * scale))
    strip = Image.new("RGBA", (frame_w * len(frames), frame_h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        crop = f.crop(box).resize((out_w, out_h), Image.LANCZOS)
        crop.putalpha(crop.getchannel("A").point(lambda v: 255 if v >= 128 else 0))
        # Alt kenar: ayaklar tabana (sprite'ın alt kenarına) yakın dursun.
        x = i * frame_w + (frame_w - out_w) // 2
        y = frame_h - PAD - out_h
        strip.alpha_composite(crop, (x, y))
    return strip


def make_single(path: Path, height: int) -> Image.Image:
    img = chroma_key(Image.open(path))
    bb = img.getchannel("A").getbbox()
    return fit_height(img.crop(bb), height)


# (girdi, çıktı, tip, boyut). Strip: (kare listesi, kare yüksekliği, kare genişliği).
JOBS = [
    ("animal_cat", ["cat1", "cat2", "cat3", "cat4"], 32, 32),
    ("animal_giraffe", ["zürafa1", "zürafa2", "zürafa3", "zürafa4"], 48, 32),
]
SINGLES = [
    ("bench.png", "bank1", 24),   # ağaç bank (yan yana iki kişilik)
    ("chair.png", "bank2", 40),   # koltuk: sandalye tipi
    ("python_sleep.png", "yilan", 128),  # final sahnesi, uyuyan piton
]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    for out_name, frames, fh, fw in JOBS:
        paths = [SRC / f"{n}.jpg" for n in frames]
        print(f"{out_name}: {', '.join(frames)} -> art/sunny/{out_name}.png ({fw}x{fh}/kare)")
        if args.dry_run:
            continue
        for p in paths:
            if not p.exists():
                print(f"HATA: {p} yok", file=sys.stderr)
                return 1
        make_strip(paths, fh, fw).save(SUNNY / f"{out_name}.png")

    for out_name, src, h in SINGLES:
        p = SRC / f"{src}.jpg"
        dst = SRC / out_name if out_name.startswith("python") else SUNNY / out_name
        print(f"{out_name}: {src}.jpg -> {dst.relative_to(ROOT)} (yükseklik {h})")
        if args.dry_run:
            continue
        if not p.exists():
            print(f"HATA: {p} yok", file=sys.stderr)
            return 1
        make_single(p, h).save(dst)

    print("Bitti." if not args.dry_run else "Kuru çalışma: dosya yazılmadı.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
