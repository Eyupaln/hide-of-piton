"""Sunnyside World paketinden harita parçaları üretir -> art/sunny/

Kaynak: assets/sunnyside/.../Sunnyside_World_Assets (git dışı, lisans: assets/README.md)

Üretilenler:
  grass_0..N.png    16x16 çim varyantları
  dirt_0..N.png     16x16 toprak varyantları
  fringe_n/e/s/w.png toprak kenarına binen yumuşak çim saçağı (kodla çizilir)
  house_<ad>.png    örnek haritadan kesilmiş evler (zemin silinir, en büyük parça kalır)
  tree_a/b.png      ağaç şeritleri (4 kare, rüzgârda sallanır)
  decor_*.png       16x16 küçük süsler (çalı, çiçek, mantar, taş...)
  animal_*.png      hayvan şeritleri (4 kare)
  _preview.png      kontrol sayfası

Kullanım:  python tools/build_sunnyside.py
"""

from __future__ import annotations

import random
import shutil
from collections import deque
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
PACK = next((ROOT / "assets" / "sunnyside").rglob("Sunnyside_World_Assets"))
OUT = ROOT / "art" / "sunny"
SHEET = Image.open(PACK / "Tileset" / "spr_tileset_sunnysideworld_16px.png").convert("RGBA")
SCENE = Image.open(PACK / "Sunnyside_World_ExampleScene.png").convert("RGBA")

# Düz çim karoları: üzerinde leke/ot olmayanlar. Süsler ayrıca serpiştirilir.
GRASS = [(1, 1), (2, 1)]
DIRT_BASE = (3, 1)
DIRT_N = 5

# Tileset'ten tek tek kesilen eşyalar: (ad, x, y, w, h)
PROPS = {
    "fence": (608, 16, 32, 32),
    # Tek karo çit parçaları: yatay sol/orta/sağ, dikey üst/orta/alt
    "fence_hl": (608, 32, 16, 16),
    "fence_hm": (624, 32, 16, 16),
    "fence_hr": (672, 32, 16, 16),
    "fence_vt": (640, 16, 16, 16),
    "fence_vm": (640, 48, 16, 16),
    "fence_vb": (640, 64, 16, 16),      # 2 karo yüksek ahşap çit (yatay/dikey döşenir)
    "sign": (704, 104, 16, 27),      # ahşap tabela direği
    "chair": (604, 592, 24, 48),     # kırmızı minderli sandalye
    "counter": (672, 530, 77, 22),   # kafe tezgahı (ürünlü)
    "bench": (576, 474, 22, 27),     # park bankı
    "stool": (656, 608, 32, 16),     # alçak ahşap masa (piknik masası)
    "tree_cluster": (851, 16, 122, 130),  # sık ağaç kümesi (harita kenarı)
}

# Çim üstüne serpiştirilen küçük çiçek/taş/ot parçaları (saydam zeminli).
TILE_DECOR = {
    "daisy": (832, 208, 16, 16),
    "orange_flower": (816, 208, 16, 16),
    "pink_flower": (928, 208, 16, 16),
    "white_flower": (832, 160, 16, 16),
    "sunflower": (880, 160, 16, 16),
    "dirt_patch": (800, 208, 16, 16),
    "stone_small": (768, 176, 16, 16),
    "stump": (768, 192, 16, 16),
    "tuft": (864, 208, 16, 16),
    "bushlet": (896, 208, 16, 16),
}

# Örnek haritada evlerin bulunduğu kutular (zemin + çevre silinir, ev kalır)
HOUSES = {
    "blue": (2661, 342, 2862, 517),
    "wide": (2868, 1603, 3125, 1815),
    "red": (1216, 1708, 1460, 1939),
}
# Mavi çatılı evin çatısı başka renklere boyanır: (ad, hedef ton 0-1)
RECOLOR = [("rose", 0.98), ("purple", 0.80), ("mint", 0.40), ("rust", 0.0)]
# Küçük süslerin bulunduğu karo aralıkları (sütun0, satır0, sütun1, satır1) dahil
DECOR_RANGES = [(27, 1, 31, 4), (48, 2, 56, 8)]


def tile(c: int, r: int) -> Image.Image:
    return SHEET.crop((c * 16, r * 16, c * 16 + 16, r * 16 + 16))


def ground_palette() -> set:
    pal = set()
    # Eski toprak/çim karoları da palette: ev keserken çevredeki yol/fener
    # zemininin arkasına geçebilmek için gerekli.
    extra = [(9, 7), (10, 7), (11, 7), (9, 8), (10, 8),
             (4, 2), (6, 2), (1, 4), (2, 1), (3, 1)]
    for c, r in GRASS + [DIRT_BASE] + extra:
        for p in tile(c, r).get_flattened_data():
            if p[3] == 255:
                pal.add(p[:3])
    return pal


def near(p, pal, tol=24) -> bool:
    r, g, b = p[:3]
    if g > r + 15 and g > b + 5:      # her tonda çim (gölge, açık leke)
        return True
    if p[:3] in pal:
        return True
    return any(abs(p[0] - q[0]) + abs(p[1] - q[1]) + abs(p[2] - q[2]) <= tol for q in pal)


def cut_house(box, pal) -> Image.Image:
    im = SCENE.crop(box)
    w, h = im.size
    px = im.load()
    bg = [[False] * w for _ in range(h)]
    q = deque([(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)])
    cache = {}
    while q:
        x, y = q.popleft()
        if bg[y][x]:
            continue
        p = px[x, y]
        k = p[:3]
        if k not in cache:
            cache[k] = near(p, pal)
        if not cache[k]:
            continue
        bg[y][x] = True
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx]:
                q.append((nx, ny))
    # En büyük bağlı parça (ev) kalsın; ağaç, goblin, çiçek gibi ayrık şeyler gider.
    seen = [[False] * w for _ in range(h)]
    best = []
    for sy in range(h):
        for sx in range(w):
            if bg[sy][sx] or seen[sy][sx]:
                continue
            comp = []
            q = deque([(sx, sy)])
            seen[sy][sx] = True
            while q:
                x, y = q.popleft()
                comp.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] and not bg[ny][nx]:
                        seen[ny][nx] = True
                        q.append((nx, ny))
            if len(comp) > len(best):
                best = comp
    out = Image.new("RGBA", (w, h))
    op = out.load()
    for x, y in best:
        op[x, y] = px[x, y]
    return out.crop(out.getbbox())


def recolor(im: Image.Image, hue: float) -> Image.Image:
    """Mavi/camgöbeği pikselleri (çatı, kapı) başka tona çevirir."""
    import colorsys
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if a and s > 0.30 and 0.45 < h < 0.70:
                nr, ng, nb = colorsys.hsv_to_rgb(hue, s, v)
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
    return out


def fringe(side: str) -> Image.Image:
    """Toprağın kenarına binen çim saçağı: dalgalı, altında koyu bir çizgi."""
    g = tile(*GRASS[0]).load()
    light = g[8, 8]
    dark = (70, 130, 78, 255)
    im = Image.new("RGBA", (16, 16))
    px = im.load()
    depth = [3, 3, 4, 4, 3, 2, 2, 3, 4, 4, 3, 3, 2, 2, 3, 3]
    for i in range(16):
        d = depth[i]
        for j in range(d + 1):
            col = dark if j == d else light
            if side == "n":
                px[i, j] = col
            elif side == "s":
                px[i, 15 - j] = col
            elif side == "w":
                px[j, i] = col
            else:
                px[15 - j, i] = col
    return im


def make_water() -> Image.Image:
    """Dikişsiz, yumuşak dalgalı su karosu (düz mavi lekeden daha canlı)."""
    im = Image.new("RGBA", (16, 16), (74, 176, 212, 255))
    px = im.load()
    for x in range(16):
        px[x, 15] = (54, 152, 194, 255)
        px[x, 7] = (58, 158, 198, 255)
    for x, y in ((2, 3), (3, 3), (4, 3), (10, 11), (11, 11), (12, 11),
                 (6, 4), (14, 12)):
        px[x, y] = (108, 205, 232, 255)
    return im


def make_dirt(seed: int) -> Image.Image:
    """Düz toprak zemin + hafif çakıl benekleri (yol gürültüsüz görünsün)."""
    im = tile(*DIRT_BASE).copy()
    px = im.load()
    rng = random.Random(seed)
    for _ in range(9):
        x, y = rng.randrange(16), rng.randrange(16)
        r, g, b, a = px[x, y]
        d = rng.choice([-12, -8, 6, 9])
        px[x, y] = (max(0, min(255, r + d)), max(0, min(255, g + int(d * 0.7))),
                    max(0, min(255, b + int(d * 0.5))), a)
        if rng.random() < 0.3:
            px[min(15, x + 1), y] = px[x, y]
    return im


def make_grass_tex(seed: int = 3) -> Image.Image:
    """64x64 dikişsiz çim dokusu: düz renk yerine küçük ot tutamları ve açık benekler.
    Tutamlar seyrek ve kümeli; 16 px'lik dama tahtası etkisi olmasın diye 64'lük karo."""
    base = (95, 193, 76, 255)
    dark = (74, 162, 64, 255)
    light = (128, 211, 92, 255)
    im = Image.new("RGBA", (64, 64), base)
    px = im.load()
    rng = random.Random(seed)

    def put(x, y, c):
        px[x % 64, y % 64] = c

    # ot tutamları: "v" biçiminde 3-5 piksel, altta koyu, uçta açık
    for _ in range(26):
        x, y = rng.randrange(64), rng.randrange(64)
        put(x, y, dark)
        put(x - 1, y - 1, dark)
        put(x + 1, y - 1, dark)
        if rng.random() < 0.5:
            put(x - 1, y - 2, light)
            put(x + 1, y - 2, light)
    # açık benek kümeleri (Sunnyside çiminin noktaları)
    for _ in range(7):
        cx, cy = rng.randrange(64), rng.randrange(64)
        for _ in range(4):
            put(cx + rng.randint(-2, 2), cy + rng.randint(-1, 1), light)
    return im


def main() -> None:
    if OUT.exists():
        # .import dosyaları silinmesin: Godot oyun çalışırken yeniden içe aktarmaz.
        for p in OUT.glob("*.png"):
            p.unlink()
    OUT.mkdir(parents=True, exist_ok=True)
    pal = ground_palette()
    for i, (c, r) in enumerate(GRASS):
        tile(c, r).save(OUT / f"grass_{i}.png")
    for i in range(DIRT_N):
        make_dirt(i + 1).save(OUT / f"dirt_{i}.png")
    for s in "nesw":
        fringe(s).save(OUT / f"fringe_{s}.png")

    made = []
    for name, box in HOUSES.items():
        im = cut_house(box, pal)
        if name == "wide":        # sol üstte kalan çit parçası
            im.paste((0, 0, 0, 0), (0, 0, 40, 40))
        im.save(OUT / f"house_{name}.png")
        made.append(im)
        print(f"  house_{name}: {im.size}")
        if name == "blue":
            for rn, hue in RECOLOR:
                rc = recolor(im, hue)
                rc.save(OUT / f"house_{rn}.png")
                made.append(rc)

    for ri, (c0, r0, c1, r1) in enumerate(DECOR_RANGES):
        n = 0
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                t = tile(c, r)
                bb = t.getbbox()
                if bb is None or sum(1 for p in t.get_flattened_data() if p[3] > 0) < 20:
                    continue
                # Tam dolu karo (zemin) süs değildir
                if all(p[3] == 255 for p in t.get_flattened_data()):
                    continue
                t.save(OUT / f"decor_{'sb'[ri]}{n}.png")
                made.append(t)
                n += 1
        print(f"  {'sb'[ri]}: {n} süs")

    # Çalılar: tek karo ya da yan yana iki karo (decor_b numaraları)
    for i, parts in enumerate([(17,), (18,), (10, 11), (8, 9), (24, 25), (42, 43), (33, 34)]):
        ims = [Image.open(OUT / f"decor_b{k}.png") for k in parts]
        b = Image.new("RGBA", (16 * len(ims), 16))
        for j, im in enumerate(ims):
            b.alpha_composite(im, (16 * j, 0))
        b.save(OUT / f"bush_{i}.png")
    # Küçük serpiştirme süsleri: çiçek, mantar
    for i, k in enumerate([0, 7, 14, 23, 40, 41, 47, 48]):
        shutil.copy(OUT / f"decor_b{k}.png", OUT / f"bloom_{i}.png")

    for src, dst in [("Plants/spr_deco_tree_01_strip4.png", "tree_a.png"),
                     ("Plants/spr_deco_tree_02_strip4.png", "tree_b.png"),
                     ("Plants/spr_deco_mushroom_red_01_strip4.png", "shroom.png"),
                     ("Other/spr_deco_windmill_withshadow_strip9.png", "windmill.png")]:
        shutil.copy(PACK / "Elements" / src, OUT / dst)
    for a in ["chicken_01", "cow", "pig_01", "sheep_01", "duck_01", "bird_01"]:
        f = next((PACK / "Elements" / "Animals").glob(f"spr_deco_{a}_strip4.png"))
        shutil.copy(f, OUT / f"animal_{a.split('_')[0]}.png")

    # Tileset'ten eşyalar (saydam zeminli, doğrudan kullanılır)
    for name, (x, y, w, h) in PROPS.items():
        tile_im = SHEET.crop((x, y, x + w, y + h))
        tile_im.save(OUT / f"{name}.png")
        made.append(tile_im)
    for name, (x, y, w, h) in TILE_DECOR.items():
        SHEET.crop((x, y, x + w, y + h)).save(OUT / f"deco_{name}.png")
    make_water().save(OUT / "water.png")
    make_grass_tex().save(OUT / "grass_tex.png")

    # Ekinler: toprak + olgun sebze (sera/bahçe tarhları için)
    crops = PACK / "Elements" / "Crops"
    shutil.copy(crops / "soil_00.png", OUT / "soil.png")
    shutil.copy(crops / "rock.png", OUT / "rock.png")
    for c in ("cabbage", "carrot", "pumpkin", "radish"):
        shutil.copy(crops / f"{c}_05.png", OUT / f"crop_{c}.png")

    # Kontrol sayfası
    W = 900
    sheet = Image.new("RGBA", (W, 700), (60, 140, 80, 255))
    x = y = rowh = 0
    for im in made:
        if x + im.width > W:
            x, y, rowh = 0, y + rowh + 4, 0
        sheet.alpha_composite(im, (x, y))
        x += im.width + 4
        rowh = max(rowh, im.height)
    sheet.crop((0, 0, W, y + rowh)).save(OUT.parent / "_sunny_preview.png")
    print(f"-> {OUT}")


if __name__ == "__main__":
    main()
