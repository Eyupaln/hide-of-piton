"""UI parçalarını piksel piksel üretir (PNG @1x) -> art/ui/

Çalıştır:  python tools/build_ui.py
Gerekli: Pillow

Renkler oyunun karo atlasından (roguelike_sheet.png) alınmıştır.
9-slice paneller için köşe payları NINE_SLICE sözlüğünde; Godot teması
(art/ui/ui_theme.tres) bu paylarla kurulur. Bir parçayı Krita'da elle
düzeltirsen bu betiği tekrar çalıştırma: üstüne yazar.
"""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "ui"

# --- Palet (hex) ---------------------------------------------------------
INK = "#1a120c"          # en dış çizgi
WALNUT = "#2e2219"       # panel içi
WALNUT_HI = "#3a2b20"    # panel içi üst ışık
WOOD_D = "#5a3f26"
WOOD = "#8f673f"
WOOD_L = "#b98b5e"
WOOD_XL = "#c8a480"
PAPER = "#e6dabf"
PAPER_D = "#d9caa9"
PAPER_LINE = "#c5cbd9"
RED = "#b65e26"
GREEN = "#7bad2c"
TEAL = "#37aaa5"
TEAL_L = "#63c5cf"
SLATE = "#1f2a30"
SLATE_HI = "#2a3840"
GOLD = "#f0c860"
GRAY = "#868686"
GRAY_D = "#404040"

PALETTE = {
    "ink": INK, "walnut": WALNUT, "wood_dark": WOOD_D, "wood": WOOD,
    "wood_light": WOOD_L, "wood_xlight": WOOD_XL, "paper": PAPER,
    "paper_dark": PAPER_D, "red": RED, "green": GREEN, "teal": TEAL,
    "teal_light": TEAL_L, "slate": SLATE, "gold": GOLD, "gray": GRAY,
}

# dosya -> köşe payı (px). Godot StyleBoxTexture texture_margin_* değerleri.
NINE_SLICE = {
    "panel_wood.png": 6,
    "panel_radio.png": 6,
    "panel_paper.png": 6,
    "btn_normal.png": 4,
    "btn_hover.png": 4,
    "btn_pressed.png": 4,
    "btn_disabled.png": 4,
    "btn_focus.png": 4,
    "journal_cover.png": 12,
    "journal_page.png": "sol 14, üst 6, sağ 6, alt 6 (orta döşenir)",
}


def new(w: int, h: int) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def px(d: ImageDraw.ImageDraw, x: int, y: int, c: str) -> None:
    d.point((x, y), fill=c)


def rounded_frame(d, w, h, outline, ring, ring_hi, fill, fill_hi):
    """1px dış çizgi + 2px çerçeve + iç dolgu, köşeler 1px kırpık."""
    # dış çizgi (köşeler kırpık)
    d.line([(1, 0), (w - 2, 0)], fill=outline)
    d.line([(1, h - 1), (w - 2, h - 1)], fill=outline)
    d.line([(0, 1), (0, h - 2)], fill=outline)
    d.line([(w - 1, 1), (w - 1, h - 2)], fill=outline)
    # çerçeve
    d.rectangle([1, 1, w - 2, h - 2], fill=ring)
    d.line([(2, 1), (w - 3, 1)], fill=ring_hi)          # üst ışık
    d.line([(1, 2), (1, h - 3)], fill=ring_hi)          # sol ışık
    # iç çizgi + dolgu
    d.rectangle([3, 3, w - 4, h - 4], fill=outline)
    d.rectangle([4, 4, w - 5, h - 5], fill=fill)
    d.line([(4, 4), (w - 5, 4)], fill=fill_hi)
    # köşe perçinleri
    for x, y in [(2, 2), (w - 3, 2), (2, h - 3), (w - 3, h - 3)]:
        px(d, x, y, WOOD_XL if ring == WOOD else ring_hi)


def panel_wood():
    im, d = new(24, 24)
    rounded_frame(d, 24, 24, INK, WOOD, WOOD_L, WALNUT, WALNUT_HI)
    return im


def panel_radio():
    im, d = new(24, 24)
    rounded_frame(d, 24, 24, INK, "#2b6f6c", TEAL, SLATE, SLATE_HI)
    return im


def panel_paper():
    """Defter sayfası: parşömen + sol kırmızı kenar çizgisi."""
    im, d = new(24, 24)
    rounded_frame(d, 24, 24, INK, WOOD_D, WOOD, PAPER, PAPER)
    d.line([(4, 23 - 5), (19, 23 - 5)], fill=PAPER_D)
    return im


def button(fill, top, bottom, pressed=False, text_shadow=None):
    im, d = new(16, 16)
    off = 1 if pressed else 0
    # dış çizgi
    d.rectangle([1, 0 + off, 14, 15], outline=None)
    d.line([(1, off), (14, off)], fill=INK)
    d.line([(1, 15), (14, 15)], fill=INK)
    d.line([(0, 1 + off), (0, 14)], fill=INK)
    d.line([(15, 1 + off), (15, 14)], fill=INK)
    # gövde
    d.rectangle([1, 1 + off, 14, 14], fill=fill)
    d.line([(1, 1 + off), (14, 1 + off)], fill=top)            # üst ışık
    if not pressed:
        d.line([(1, 13), (14, 13)], fill=bottom)                # alt gölge (kalınlık)
        d.line([(1, 14), (14, 14)], fill=bottom)
    else:
        d.line([(1, 14), (14, 14)], fill=bottom)
    return im


def btn_focus():
    """Klavye odağı: altın renkli 1px çerçeve (düğmenin üstüne biner)."""
    im, d = new(16, 16)
    d.rectangle([0, 0, 15, 15], outline=GOLD)
    for x, y in [(0, 0), (15, 0), (0, 15), (15, 15)]:
        d.point((x, y), fill=(0, 0, 0, 0))
    return im


# --- ikonlar 16x16 -------------------------------------------------------

def icon_close():
    im, d = new(16, 16)
    d.rectangle([1, 1, 14, 14], fill=RED, outline=INK)
    d.line([(2, 2), (13, 2)], fill="#d07a3e")
    for i in range(8):                       # 2px kalın, temiz çapraz
        px(d, 4 + i, 4 + i, PAPER)
        px(d, 5 + i, 4 + i, PAPER) if i < 7 else None
        px(d, 11 - i, 4 + i, PAPER)
        px(d, 10 - i, 4 + i, PAPER) if i < 7 else None
    return im


def icon_notebook():
    im, d = new(16, 16)
    d.rectangle([3, 1, 13, 14], fill=WOOD, outline=INK)
    d.rectangle([5, 2, 12, 13], fill=PAPER)
    for y in (5, 7, 9, 11):
        d.line([(6, y), (11, y)], fill=PAPER_LINE)
    for y in (3, 6, 9, 12):
        px(d, 2, y, GRAY)
        px(d, 3, y, GRAY_D)
    d.line([(6, 3), (11, 3)], fill=RED)
    return im


def icon_magnifier():
    im, d = new(16, 16)
    d.ellipse([1, 1, 10, 10], fill=TEAL_L, outline=INK)
    d.ellipse([2, 2, 9, 9], outline=WOOD_XL)
    px(d, 4, 4, "#ffffff")
    px(d, 4, 5, "#ffffff")
    px(d, 5, 4, "#ffffff")
    d.line([(9, 9), (14, 14)], fill=INK, width=3)
    d.line([(10, 10), (13, 13)], fill=WOOD)
    return im


def icon_lock(open_: bool):
    im, d = new(16, 16)
    sh = GRAY
    if open_:
        d.arc([2, 0, 9, 9], 180, 360, fill=INK, width=2)
        d.line([(2, 4), (2, 7)], fill=INK, width=2)
    else:
        d.arc([4, 1, 11, 10], 180, 360, fill=INK, width=2)
        d.line([(4, 5), (4, 7)], fill=INK, width=2)
        d.line([(11, 5), (11, 7)], fill=INK, width=2)
        sh = GRAY
    body = GREEN if open_ else GOLD
    d.rectangle([3, 7, 12, 14], fill=body, outline=INK)
    d.line([(4, 8), (11, 8)], fill="#ffffff" if open_ else "#fbe7a0")
    d.rectangle([7, 10, 8, 12], fill=INK)
    _ = sh
    return im


def icon_radio():
    im, d = new(16, 16)
    d.line([(11, 1), (11, 5)], fill=INK)
    px(d, 11, 0, RED)
    d.rectangle([3, 5, 12, 15], fill=SLATE, outline=INK)
    d.rectangle([5, 7, 10, 9], fill=TEAL_L)
    for y in (11, 13):
        d.line([(5, y), (10, y)], fill=GRAY)
    return im


def icon_key_e():
    """Etkileşim balonu: klavye tuşu 'E' (14x14)."""
    im, d = new(14, 14)
    d.rectangle([0, 0, 13, 13], fill=INK)
    d.rectangle([1, 1, 12, 11], fill=PAPER)
    d.line([(1, 12), (12, 12)], fill=PAPER_D)
    # E harfi
    d.line([(4, 3), (4, 9)], fill=INK)
    d.line([(4, 3), (9, 3)], fill=INK)
    d.line([(4, 6), (8, 6)], fill=INK)
    d.line([(4, 9), (9, 9)], fill=INK)
    return im


def icon_talk():
    """Telefonda E yerine: konuşma balonu (16x14), 'dokunabilirsin' işareti."""
    im, d = new(16, 14)
    d.rectangle([0, 0, 15, 10], fill=INK)
    d.rectangle([1, 1, 14, 9], fill=PAPER)
    d.line([(1, 9), (14, 9)], fill=PAPER_D)
    for x in (4, 7, 10):                       # üç nokta
        d.rectangle([x, 4, x + 1, 5], fill=INK)
    # kuyruk
    px(d, 3, 11, INK); px(d, 4, 11, INK); px(d, 5, 11, INK)
    px(d, 4, 10, PAPER); px(d, 3, 12, INK); px(d, 4, 12, INK)
    px(d, 3, 13, INK)
    return im


def icon_heart(full: bool):
    """Tahmin hakkı."""
    im, d = new(16, 16)
    shape = [
        "..XX...XX..",
        ".XooX.XooX.",
        "XoooOXoooOX",
        "XoooooooooX",
        "XoooooooooX",
        ".XoooooooX.",
        "..XoooooX..",
        "...XoooX...",
        "....XoX....",
        ".....X.....",
    ]
    fill = RED if full else GRAY_D
    hi = "#e08a5a" if full else GRAY
    for y, row in enumerate(shape):
        for x, ch in enumerate(row):
            c = {"X": INK, "o": fill, "O": hi}.get(ch)
            if c:
                px(d, x + 2, y + 3, c)
    if full:
        px(d, 4, 5, "#ffd0b0")
    return im


def portrait_frame():
    """64x64 portre için 68x68 çerçeve: ahşap kenar, koyu ceviz zemin."""
    n = 68
    im, d = new(n, n)
    d.rectangle([0, 0, n - 1, n - 1], fill=INK)
    d.rectangle([1, 1, n - 2, n - 2], fill=WOOD)
    d.line([(1, 1), (n - 2, 1)], fill=WOOD_L)
    d.line([(1, n - 2), (n - 2, n - 2)], fill=WOOD_D)
    d.rectangle([2, 2, n - 3, n - 3], fill=INK)
    d.rectangle([3, 3, n - 4, n - 4], fill=WALNUT_HI)
    # zeminde hafif üst ışık
    d.rectangle([3, 3, n - 4, 20], fill="#3f2f23")
    return im


# ---------------------------------------------------------------- dokunmatik
# Telefon kontrolleri: sol altta joystick, sağ altta düğmeler.
# Yarı saydam çizilir ki altındaki harita görünsün.

def _disc(size, rings, alpha=255):
    """rings: [(yarıçap, renk), ...] büyükten küçüğe. Piksel piksel daire."""
    im, d = new(size, size)
    c = (size - 1) / 2
    pix = im.load()
    for y in range(size):
        for x in range(size):
            r = ((x - c) ** 2 + (y - c) ** 2) ** 0.5
            col = None
            for rad, rc in rings:
                if r <= rad:
                    col = rc
            if col:
                h = col.lstrip("#")
                pix[x, y] = (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)
    return im, d


def joy_base():
    n = 80
    h = n / 2
    im, d = _disc(n, [(h - 0.4, INK), (h - 1.6, WOOD_D), (h - 3.4, WALNUT), (h - 4.6, WALNUT_HI),
                      (13.5, WALNUT)], alpha=165)
    c = n // 2
    # 4 yön oku: uç dışta, ok dışarıyı gösterir
    for i in range(6):
        w = i
        for k in range(-w, w + 1):
            px(d, c - 1 + k, 9 + i, WOOD_L)       # yukarı
            px(d, c - 1 + k, n - 10 - i, WOOD_L)  # aşağı
            px(d, 9 + i, c - 1 + k, WOOD_L)       # sol
            px(d, n - 10 - i, c - 1 + k, WOOD_L)  # sağ
    return im


def joy_knob():
    n = 36
    h = n / 2
    im, d = _disc(n, [(h - 0.4, INK), (h - 1.6, WOOD_D), (h - 3.0, WOOD), (h - 8.0, WOOD_L)])
    for x, y in ((12, 8), (13, 8), (14, 8), (15, 8), (11, 9), (12, 9), (13, 9), (11, 10)):
        px(d, x, y, WOOD_XL)                    # üstte parlama
    return im


def _round_button(n, icon, fill=WOOD, fill_hi=WOOD_L, alpha=210, icon_scale=1):
    im, d = _disc(n, [(n / 2 - 0.4, INK), (n / 2 - 1.6, WOOD_D), (n / 2 - 2.8, fill)], alpha=alpha)
    pix = im.load()
    c = (n - 1) / 2
    for y in range(n):                         # üst yarıda ışık
        for x in range(n):
            r = ((x - c) ** 2 + (y - c + 2) ** 2) ** 0.5
            if pix[x, y][3] and r <= n / 2 - 4.5 and y < c:
                h = fill_hi.lstrip("#")
                pix[x, y] = (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)
    if icon is not None:
        ic = icon()
        if icon_scale != 1:
            ic = ic.resize((ic.width * icon_scale, ic.height * icon_scale), Image.NEAREST)
        im.alpha_composite(ic, ((n - ic.width) // 2, (n - ic.height) // 2))
    return im


def touch_action():
    """Büyük eylem düğmesi (E): konuş / incele / devam."""
    return _round_button(48, icon_magnifier, fill=GREEN, fill_hi="#9cc94a", icon_scale=2)


def touch_journal():
    return _round_button(36, icon_notebook)



def touch_radio():
    """R: telsizde sonraki mesaj."""
    return _round_button(36, icon_radio, fill=TEAL, fill_hi=TEAL_L)


# ---------------------------------------------------------------- defter
# Dedektif defteri: deri kapak + kareli sayfa + spiral + kurdele + fotoğraf.
# Çanta, defterin "çantadan çıkarılma" animasyonunda görünür.

LEATHER = "#6b3a22"
LEATHER_D = "#4e2816"
LEATHER_L = "#84492b"
STITCH = "#d9b483"
METAL = "#c9c2b0"
METAL_D = "#8a8475"
GRID = "#cfd6e3"
MARGIN_RED = "#d98b7a"
RIBBON = "#b8322a"
RIBBON_D = "#86221c"


def journal_cover():
    """48x48, 9-slice payı 12. Dikişli deri, metal köşelikler."""
    n = 48
    im, d = new(n, n)
    d.rectangle([0, 0, n - 1, n - 1], fill=INK)
    d.rectangle([1, 1, n - 2, n - 2], fill=LEATHER)
    # deri dokusu: seyrek açık/koyu benekler (deterministik)
    for y in range(2, n - 2):
        for x in range(2, n - 2):
            h = (x * 73 + y * 151 + x * y * 7) % 29
            if h == 0:
                px(d, x, y, LEATHER_L)
            elif h == 1:
                px(d, x, y, LEATHER_D)
    d.line([(1, 1), (n - 2, 1)], fill=LEATHER_L)          # üst ışık
    d.line([(1, n - 2), (n - 2, n - 2)], fill=LEATHER_D)  # alt gölge
    # dikiş: 4px içeride kesik çizgi
    for i in range(5, n - 5):
        if i % 3 != 0:
            px(d, i, 4, STITCH); px(d, i, n - 5, STITCH)
            px(d, 4, i, STITCH); px(d, n - 5, i, STITCH)
    # metal köşelikler
    for cx, cy, sx, sy in ((1, 1, 1, 1), (n - 2, 1, -1, 1), (1, n - 2, 1, -1), (n - 2, n - 2, -1, -1)):
        for k in range(7):
            for j in range(7 - k):
                px(d, cx + sx * j, cy + sy * k, METAL if j + k < 5 else METAL_D)
        px(d, cx + sx * 2, cy + sy * 2, "#f2eee0")
    return im


def journal_page():
    """56x48, 9-slice: sol 14, üst 6, sağ 6, alt 6. Orta 36x36 kareli (6px), döşenir."""
    w, h = 56, 48
    im, d = new(w, h)
    d.rectangle([0, 0, w - 1, h - 1], fill=PAPER)
    # orta bölgede kareler: (x-14) % 6 == 0 ve (y-6) % 6 == 0
    for x in range(14, w - 6):
        for y in range(6, h - 6):
            if (x - 14) % 6 == 0 or (y - 6) % 6 == 0:
                px(d, x, y, GRID)
    # sol kenar: kırmızı çift çizgi
    d.line([(10, 0), (10, h - 1)], fill=MARGIN_RED)
    d.line([(12, 0), (12, h - 1)], fill=MARGIN_RED)
    # sağ ve alt: altta kalan sayfaların kenarı
    d.line([(w - 1, 0), (w - 1, h - 1)], fill=PAPER_D)
    d.line([(w - 3, 0), (w - 3, h - 1)], fill=PAPER_D)
    d.line([(0, h - 1), (w - 1, h - 1)], fill="#b9a983")
    d.line([(0, h - 3), (w - 1, h - 3)], fill=PAPER_D)
    return im


def journal_rings():
    """12x16, yatayda döşenir: sayfayı kapağa bağlayan spiral tel."""
    im, d = new(12, 16)
    # delik
    d.rectangle([4, 11, 7, 13], fill=INK)
    # tel halkası (üstten kapağa doğru kıvrılır)
    for x, y in ((5, 12), (5, 10), (4, 9), (4, 8), (4, 7), (4, 6), (5, 5), (5, 4), (6, 3), (7, 3),
                 (8, 4), (8, 5), (8, 6)):
        px(d, x, y, METAL)
    for x, y in ((6, 12), (6, 10), (5, 9), (5, 8), (5, 7), (5, 6), (6, 5), (6, 4), (7, 4)):
        px(d, x, y, METAL_D)
    px(d, 7, 2, INK); px(d, 6, 2, INK); px(d, 4, 4, INK); px(d, 3, 6, INK); px(d, 3, 7, INK)
    px(d, 3, 8, INK); px(d, 9, 4, INK); px(d, 9, 5, INK)
    return im


def journal_ribbon():
    """10x44 kırmızı ayraç kurdelesi, ucu çatallı."""
    im, d = new(10, 44)
    d.rectangle([1, 0, 8, 39], fill=RIBBON)
    d.line([(1, 0), (1, 39)], fill=RIBBON_D)
    d.line([(8, 0), (8, 39)], fill=RIBBON_D)
    d.line([(4, 0), (4, 38)], fill="#cc4a3f")
    for k in range(4):                         # çatal uç
        px(d, 1 + k, 40 + k, RIBBON); px(d, 8 - k, 40 + k, RIBBON)
        px(d, 4 - k + 1, 39 + k, (0, 0, 0, 0)); px(d, 4 + k, 39 + k, (0, 0, 0, 0))
    d.line([(0, 0), (0, 39)], fill=INK)
    d.line([(9, 0), (9, 39)], fill=INK)
    return im


def journal_photo():
    """30x34 polaroid: Zeytin'in fotoğrafı, ataşla tutturulmuş."""
    im, d = new(30, 34)
    d.rectangle([1, 3, 28, 33], fill=INK)
    d.rectangle([2, 4, 27, 32], fill="#f4efe2")
    d.rectangle([4, 6, 25, 25], fill="#5c7a4a")          # yeşil zemin (yaprak)
    for x in range(4, 26):
        for y in range(6, 26):
            if (x * 5 + y * 3) % 11 == 0:
                px(d, x, y, "#6f8f58")
    # S biçiminde piton (sarı-yeşil, koyu benekli)
    snake = [(7, 20), (8, 21), (9, 21), (10, 21), (11, 20), (12, 19), (12, 18), (11, 17), (10, 16),
             (10, 15), (11, 14), (12, 13), (13, 13), (14, 13), (15, 14), (16, 15), (17, 16), (18, 16),
             (19, 15), (20, 14), (20, 13), (19, 12), (18, 11), (18, 10)]
    for x, y in snake:
        px(d, x, y, "#c9b84a"); px(d, x, y + 1, "#a89a3a")
    for i, (x, y) in enumerate(snake):
        if i % 3 == 0:
            px(d, x, y, "#6b5a1e")
    px(d, 18, 9, "#c9b84a"); px(d, 19, 9, "#c9b84a"); px(d, 17, 9, "#c9b84a")   # baş
    px(d, 19, 8, "#c9b84a"); px(d, 18, 8, INK)                                   # göz
    px(d, 20, 9, RED)                                                             # dil
    # alt yazı yeri: iki kurşun kalem çizgisi
    d.line([(6, 28), (17, 28)], fill=GRAY)
    d.line([(6, 30), (13, 30)], fill=GRAY)
    # ataş
    for x, y in ((20, 0), (21, 0), (22, 0), (19, 1), (23, 1), (19, 2), (23, 2), (19, 3), (23, 3),
                 (19, 4), (21, 4), (23, 4), (19, 5), (21, 5), (23, 5), (19, 6), (21, 6), (23, 6),
                 (20, 7), (21, 7), (22, 7)):
        px(d, x, y, METAL_D if y > 3 else METAL)
    return im


def journal_bag():
    """96x44 deri çanta (kapaklı, tokalı). Defter bunun içinden çıkar."""
    w, h = 96, 44
    im, d = new(w, h)
    d.rectangle([0, 8, w - 1, h - 1], fill=INK)
    d.rectangle([1, 9, w - 2, h - 2], fill=LEATHER)
    for y in range(10, h - 2):
        for x in range(2, w - 2):
            if (x * 37 + y * 91) % 23 == 0:
                px(d, x, y, LEATHER_D)
    d.line([(1, h - 2), (w - 2, h - 2)], fill=LEATHER_D)
    # dikiş
    for x in range(4, w - 4):
        if x % 3:
            px(d, x, 12, STITCH)
    # kapak (üstte, ortada aşağı sarkar)
    d.polygon([(18, 8), (w - 19, 8), (w - 25, 30), (24, 30)], fill=LEATHER_D, outline=INK)
    d.line([(19, 9), (w - 20, 9)], fill=LEATHER_L)
    # toka
    d.rectangle([w // 2 - 6, 24, w // 2 + 5, 33], fill=INK)
    d.rectangle([w // 2 - 5, 25, w // 2 + 4, 32], fill=GOLD)
    d.rectangle([w // 2 - 3, 27, w // 2 + 2, 30], fill=LEATHER_D)
    # kayış tutamağı
    d.line([(10, 8), (10, 0), (w - 11, 0), (w - 11, 8)], fill=INK)
    d.line([(11, 8), (11, 1), (w - 12, 1), (w - 12, 8)], fill=LEATHER_L)
    return im


ASSETS = {
    "panel_wood.png": panel_wood,
    "panel_radio.png": panel_radio,
    "panel_paper.png": panel_paper,
    "btn_normal.png": lambda: button(WOOD_D, WOOD, "#3e2a19"),
    "btn_hover.png": lambda: button(WOOD, WOOD_L, WOOD_D),
    "btn_pressed.png": lambda: button("#4a3320", WOOD_D, "#3e2a19", pressed=True),
    "btn_disabled.png": lambda: button(GRAY_D, GRAY, "#2a2a2a"),
    "btn_focus.png": btn_focus,
    "icon_close.png": icon_close,
    "icon_notebook.png": icon_notebook,
    "icon_magnifier.png": icon_magnifier,
    "icon_lock_closed.png": lambda: icon_lock(False),
    "icon_lock_open.png": lambda: icon_lock(True),
    "icon_radio.png": icon_radio,
    "icon_key_e.png": icon_key_e,
    "icon_talk.png": icon_talk,
    "icon_heart_full.png": lambda: icon_heart(True),
    "icon_heart_empty.png": lambda: icon_heart(False),
    "portrait_frame.png": portrait_frame,
    "joy_base.png": joy_base,
    "joy_knob.png": joy_knob,
    "touch_action.png": touch_action,
    "touch_journal.png": touch_journal,
    "touch_radio.png": touch_radio,
    "journal_cover.png": journal_cover,
    "journal_page.png": journal_page,
    "journal_rings.png": journal_rings,
    "journal_ribbon.png": journal_ribbon,
    "journal_photo.png": journal_photo,
    "journal_bag.png": journal_bag,
}


def preview(images: dict[str, Image.Image], scale: int = 6) -> Image.Image:
    """Krita'da bakmak için tüm parçaları büyütülmüş tek sayfada toplar."""
    pad = 6
    row_h = max(im.height for im in images.values()) + pad
    width = 0
    x = pad
    rows = [[]]
    for name, im in images.items():
        if x + im.width + pad > 140:
            rows.append([])
            x = pad
        rows[-1].append((name, im, x))
        x += im.width + pad
        width = max(width, x)
    sheet = Image.new("RGBA", (width, row_h * len(rows) + pad), "#4b6a3a")
    for r, row in enumerate(rows):
        for _name, im, xx in row:
            sheet.alpha_composite(im, (xx, pad + r * row_h))
    return sheet.resize((sheet.width * scale, sheet.height * scale), Image.NEAREST)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    made = {}
    for name, fn in ASSETS.items():
        im = fn()
        im.save(OUT / name)
        made[name] = im
        print("yazıldı", name, im.size)
    preview(made).save(OUT / "_preview.png")
    (OUT / "palette.txt").write_text(
        "\n".join(f"{k:12s} {v}" for k, v in PALETTE.items()) + "\n"
        + "\n9-slice köşe payları (px):\n"
        + "\n".join(f"  {k}: {v}" for k, v in NINE_SLICE.items()) + "\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
