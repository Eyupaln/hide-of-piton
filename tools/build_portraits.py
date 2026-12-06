"""Gemini ile çizilen portrelerden oyun portreleri üretir.

Kaynak:  oyuncularınportresi/*.jpg   (2048x2048, düz yeşil arka plan)
Üretilen: art/portraits/<id>.png     (192x192, arka planı saydam)
          art/portraits/_preview.png (hepsi bir arada, kontrol için)

Portre oyunda 64x64 oyun pikselinlik kutuda gösterilir ama dosya 3 kat
büyüktür (192). Telefon ekranı oyunu kesirli bir oranla büyütür (ör. 1604x720
-> ~2.67x); 64'lük bir resmi en yakın komşu ile büyütmek eşit olmayan, bulanık
pikseller verir. Bunun yerine dialogue_box.gd bu kutuda yumuşak süzgeç
(LINEAR_WITH_MIPMAPS) kullanır: ekran daha keskin bir kaynağı küçültür.

Kullanım:
    python tools/build_portraits.py

Yeşil arka plan "kenardan doldurma" ile silinir: yalnızca resmin kenarına bağlı
yeşil gider. Yeşil kıyafetler (Eylül, Nazar, Halit, Musa) karakterin koyu dış
çizgisinin içinde kaldığı için silinmez. Kenarda kalan yeşil hale de griye çekilir.

Gereksinim: Pillow  (krita-mcp venv'inde kurulu)
"""

from __future__ import annotations

from collections import deque
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "oyuncularınportresi"
OUT = ROOT / "art" / "portraits"

SIZE = 192         # dosyadaki portre boyutu (oyunda 64x64 kutuya sığdırılır)
WORK = 512         # maske bu çözünürlükte çıkarılır (JPG gürültüsü azalır)
TOLERANCE = 40     # arka plan rengine uzaklık eşiği (RGB, öklid)
ISLAND_MIN = 20    # içerideki yeşil adacık en az bu kadar piksel (512'lik resimde)
ISLAND_MEAN = 16   # ve ortalama rengi arka plana bu kadar yakın olmalı

# dosya adı -> oyun kimliği (data/npc_XX.json, radio_TX.json, player)
FILES = {
    "dedektif": "player",          # Eyyüp
    "şef": "team_T1",              # Musa
    "izci": "team_T2",             # Mehemmed
    "veteriner": "team_T3",        # Aysel
    "güvenlik": "team_T4",         # Kenan
    "bakıcı": "team_T5",           # Halit
    "stajer": "team_T6",           # Bilal
    "biletgişesi": "npc_01",       # Gülçin
    "dondurmacı": "npc_02",        # Rıza
    "simitçi": "npc_03",           # Müseyip
    "çocuk": "npc_04",             # Eylül
    "fotografcıkız": "npc_05",     # Duygu
    "yaşlıbakıcı": "npc_06",       # Ertuğrul
    "garson": "npc_07",            # Diyar
    "güvenlikamiri": "npc_08",     # Mircefer
    "bahcıvan": "npc_09",          # Nazar
    "hediyelikcikız": "npc_10",    # Zümra
    "sokaksanatcısı": "npc_11",    # Ali
    "şüpheliziyaretci": "npc_12",  # Ertan
}


def dist(a, b) -> float:
    return ((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2 + (a[2] - b[2]) ** 2) ** 0.5


def background_color(im: Image.Image) -> tuple[int, int, int]:
    """Üst kenar ve yan kenarların üst yarısından ortalama renk."""
    w, h = im.size
    px = im.load()
    pts = [px[x, 1] for x in range(0, w, 8)]
    pts += [px[1, y] for y in range(0, h // 2, 8)] + [px[w - 2, y] for y in range(0, h // 2, 8)]
    return tuple(sorted(c[i] for c in pts)[len(pts) // 2] for i in range(3))


def remove_background(im: Image.Image) -> Image.Image:
    w, h = im.size
    bg = background_color(im)
    px = im.load()
    is_bg = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            q.append((x, y))
    while q:
        x, y = q.popleft()
        if is_bg[y][x] or dist(px[x, y], bg) > TOLERANCE:
            continue
        is_bg[y][x] = True
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not is_bg[ny][nx]:
                q.append((nx, ny))

    # İçeride kalmış arka plan adacıkları (kol ile baş arası, saçın arkası):
    # rengi arka planla neredeyse aynı (ortalama uzaklık küçük) olan bölgeler.
    # Yeşil tişört gibi gerçek kıyafetler arka plandan belirgin farklı olduğu için kalır.
    seen = [[False] * w for _ in range(h)]
    for sy in range(h):
        for sx in range(w):
            if is_bg[sy][sx] or seen[sy][sx] or dist(px[sx, sy], bg) > TOLERANCE:
                continue
            comp, total = [], 0.0
            q = deque([(sx, sy)])
            seen[sy][sx] = True
            while q:
                x, y = q.popleft()
                comp.append((x, y))
                total += dist(px[x, y], bg)
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] and not is_bg[ny][nx] \
                            and dist(px[nx, ny], bg) <= TOLERANCE:
                        seen[ny][nx] = True
                        q.append((nx, ny))
            if len(comp) >= ISLAND_MIN and total / len(comp) <= ISLAND_MEAN:
                for x, y in comp:
                    is_bg[y][x] = True

    out = Image.new("RGBA", (w, h))
    op = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            if is_bg[y][x]:
                op[x, y] = (0, 0, 0, 0)
                continue
            # Arka plana değen kenar pikselleri: yeşil haleyi temizle
            edge = any(
                0 <= x + dx < w and 0 <= y + dy < h and is_bg[y + dy][x + dx]
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
            )
            if edge and g > r and g > b:
                g = max(r, b)
            op[x, y] = (r, g, b, 255)
    return out


def build(src: Path) -> Image.Image:
    im = Image.open(src).convert("RGB").resize((WORK, WORK), Image.BOX)
    cut = remove_background(im)
    # Pillow RGBA küçültmeyi alfa ile çarpılmış yapar (kenarda yeşil/siyah sızmaz).
    # Alfa yumuşak kalır: portre yumuşak süzgeçle gösterildiği için kenar
    # kademeli değil, düzgün görünür. Yalnızca neredeyse saydam kırıntılar silinir.
    small = cut.resize((SIZE, SIZE), Image.LANCZOS, reducing_gap=3.0)
    sp = small.load()
    for y in range(SIZE):
        for x in range(SIZE):
            r, g, b, a = sp[x, y]
            if a < 16:
                sp[x, y] = (0, 0, 0, 0)
            elif a > 239:
                sp[x, y] = (r, g, b, 255)
    return small


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    made = []
    for stem, char_id in FILES.items():
        src = SRC / f"{stem}.jpg"
        if not src.exists():
            print(f"  yok: {src.name}")
            continue
        im = build(src)
        im.save(OUT / f"{char_id}.png")
        made.append(im)
        print(f"  {src.name} -> {char_id}.png")

    # Kontrol sayfası: koyu zeminde, dosyadaki boyutta
    cols = 7
    rows = (len(made) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * (SIZE + 4), rows * (SIZE + 4)), "#2e2219")
    for i, im in enumerate(made):
        sheet.alpha_composite(im, ((i % cols) * (SIZE + 4) + 2, (i // cols) * (SIZE + 4) + 2))
    sheet.save(OUT / "_preview.png")
    print(f"{len(made)} portre -> {OUT}")


if __name__ == "__main__":
    main()
