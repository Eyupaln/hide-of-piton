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
    """48x48 portre için 52x52 çerçeve (ortası boş)."""
    im, d = new(52, 52)
    rounded_frame(d, 52, 52, INK, WOOD, WOOD_L, WALNUT, WALNUT_HI)
    d.rectangle([2, 2, 49, 49], fill=(0, 0, 0, 0))
    d.rectangle([1, 1, 50, 50], outline=WOOD)
    d.rectangle([0, 0, 51, 51], outline=INK)
    d.line([(2, 1), (49, 1)], fill=WOOD_L)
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
    n = 56
    im, d = _disc(n, [(27.6, INK), (26.4, WOOD_D), (24.6, WALNUT), (23.4, WALNUT_HI),
                      (9.5, WALNUT), (8.4, WALNUT)], alpha=170)
    c = n // 2
    # 4 yön oku (üçgen), açık ahşap
    for i in range(4):
        w = i            # uç dışta: ok dışarıyı gösterir
        for k in range(-w, w + 1):
            px(d, c - 1 + k, 6 + i, WOOD_L)      # yukarı
            px(d, c - 1 + k, n - 7 - i, WOOD_L)  # aşağı
            px(d, 6 + i, c - 1 + k, WOOD_L)      # sol
            px(d, n - 7 - i, c - 1 + k, WOOD_L)  # sağ
    return im


def joy_knob():
    n = 26
    im, d = _disc(n, [(12.6, INK), (11.4, WOOD_D), (10.2, WOOD), (6.5, WOOD_L)])
    # üstte parlama
    for x, y in ((9, 6), (10, 6), (11, 6), (8, 7), (9, 7)):
        px(d, x, y, WOOD_XL)
    return im


def _round_button(n, icon, fill=WOOD, fill_hi=WOOD_L, alpha=210):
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
        im.alpha_composite(ic, ((n - ic.width) // 2, (n - ic.height) // 2))
    return im


def touch_action():
    """Büyük eylem düğmesi (E): konuş / incele / devam."""
    return _round_button(34, icon_magnifier, fill=GREEN, fill_hi="#9cc94a")


def touch_journal():
    return _round_button(26, icon_notebook)


def touch_back():
    """Esc: konuşmadan / defterden çık."""
    return _round_button(26, icon_close, fill=WOOD_D, fill_hi=WOOD)


def touch_radio():
    """R: telsizde sonraki mesaj."""
    return _round_button(26, icon_radio, fill=TEAL, fill_hi=TEAL_L)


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
    "icon_heart_full.png": lambda: icon_heart(True),
    "icon_heart_empty.png": lambda: icon_heart(False),
    "portrait_frame.png": portrait_frame,
    "joy_base.png": joy_base,
    "joy_knob.png": joy_knob,
    "touch_action.png": touch_action,
    "touch_journal.png": touch_journal,
    "touch_back.png": touch_back,
    "touch_radio.png": touch_radio,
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
