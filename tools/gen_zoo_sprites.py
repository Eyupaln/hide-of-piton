"""Hayvanat bahçesi hayvanlarını Google Gemini (görüntü üretimi) ile çizdirir -> art/sunny/

Her hayvan için tek bir görsel üretilir, sonra:
  1. Beyaz/düz arka plan kenardan başlayan renk-eşiğiyle saydam yapılır.
  2. Hayvan kırpılıp SPRITE_SIZE kareye sığdırılır (ayaklar alta yakın, 1 px pay).
  3. Alfa sertleştirilir (yarı saydam kenar yok), palet en fazla PALETTE_COLORS renge indirilir.
  4. Oyunun beklediği 4 kareli yatay şerit üretilir (animal.gd: fw = genişlik / 4).
     Kareler gerçek animasyon değil; 1 px dikey "zıplama" ile sallanır.

Çıktı: art/sunny/animal_<ad>.png  (SPRITE_SIZE*4 x SPRITE_SIZE)
Bu dosyalar tools/build_zoo_animals.py ile de yazılıyor; o betiği çalıştırırsanız
bu çıktıların üzerine yazar.

Anahtar: ortam değişkeni GEMINI_API_KEY. Kodda, dosyada veya logda yazılmaz.
Bağımlılık: yalnızca Pillow (zaten kurulu). Gemini REST çağrısı standart kütüphane
(urllib) ile yapılır; google-genai paketi gerekmez.

Kullanım:
  set GEMINI_API_KEY=...            (PowerShell: $env:GEMINI_API_KEY = "...")
  python tools/gen_zoo_sprites.py                  # hepsi
  python tools/gen_zoo_sprites.py --only cat       # tek hayvan
  python tools/gen_zoo_sprites.py --dry-run        # API çağrısı yok, anahtar gerekmez
"""

from __future__ import annotations

import argparse
import base64
import io
import json
import os
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "sunny"

# Görüntü üretimi modeli. DOĞRULANMADI: Gemini'nin güncel görüntü modeli adı
# değişmiş olabilir; 404 alırsanız burayı güncelleyin.
GEMINI_MODEL = os.environ.get("GEMINI_MODEL", "gemini-2.5-flash-image")
GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
API_KEY_ENV = "GEMINI_API_KEY"
HTTP_TIMEOUT = 120
RETRIES = 3

# Çıktı sprite'ının kenar uzunluğu (kare). 32 veya 48.
SPRITE_SIZE = 48
# animal.gd 4 kare bekliyor.
STRIP_FRAMES = 4
# Kareler arası dikey sallanma (px). Kare 0..3.
BOB = (0, -1, 0, -1)
# Sprite ile tuval kenarı arasındaki boşluk (px).
PAD = 1
# Arka plan eşiği: köşe rengine bu kadar yakın renkler (RGBA kanal farkı) silinir.
BG_TOLERANCE = 40
# Palet üst sınırı.
PALETTE_COLORS = 32

# Tüm hayvanlar için sabit stil; hayvana özgü kısım ANIMAL_DESC'te.
STYLE = (
    "Cute cartoon animal sprite in 2D pixel-art style, thick dark brown outline "
    "around the whole character, soft pastel colors, simple flat shading, "
    "side view facing right, full body visible, centered, standing on the ground, "
    "no ground shadow, single character only, no text, no border, "
    "plain pure white background."
)

# Hayvan adı -> hayvana özgü tarif. Dosya adı: art/sunny/animal_<ad>.png
ANIMAL_DESC = {
    "cat": "an orange tabby cat with darker stripes, tail raised, walking pose",
    "lion": "a young lion cub with golden fur and a small darker mane, tail raised, walking pose",
    "penguin": "a chubby penguin with black back, white belly, small orange beak and orange feet",
    "monkey": "a brown monkey with a light peach face and a curled tail, crouching pose",
    "giraffe": "a young giraffe with orange-brown spots, long neck, head held up, walking pose",
}


def prompt_for(name: str) -> str:
    """Hayvan için tam prompt: sabit stil + hayvana özgü tarif."""
    return f"{STYLE} Subject: {ANIMAL_DESC[name]}."


def gemini_image(prompt: str, api_key: str) -> Image.Image:
    """Gemini'ye prompt gönderir, dönen ilk görseli RGBA olarak döndürür."""
    url = GEMINI_URL.format(model=GEMINI_MODEL)
    body = json.dumps({
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {"responseModalities": ["IMAGE"]},
    }).encode("utf-8")

    data = None
    for attempt in range(1, RETRIES + 1):
        # Anahtar yalnızca başlıkta gider; hata mesajlarına yazılmaz.
        req = urllib.request.Request(url, data=body, method="POST", headers={
            "Content-Type": "application/json",
            "x-goog-api-key": api_key,
        })
        try:
            with urllib.request.urlopen(req, timeout=HTTP_TIMEOUT) as resp:
                data = json.loads(resp.read().decode("utf-8"))
            break
        except urllib.error.HTTPError as e:
            msg = ""
            try:
                msg = json.loads(e.read().decode("utf-8")).get("error", {}).get("message", "")
            except Exception:
                pass
            msg = msg.replace(api_key, "***")[:200]
            if e.code not in (429, 500, 502, 503, 504) or attempt == RETRIES:
                raise RuntimeError(f"Gemini HTTP {e.code}: {msg}") from None
        except urllib.error.URLError as e:
            if attempt == RETRIES:
                raise RuntimeError(f"ağ hatası: {e.reason}") from None
        time.sleep(2 ** attempt)

    for cand in (data or {}).get("candidates", []):
        for part in cand.get("content", {}).get("parts", []):
            inline = part.get("inlineData") or part.get("inline_data")
            if inline and inline.get("data"):
                raw = base64.b64decode(inline["data"])
                return Image.open(io.BytesIO(raw)).convert("RGBA")

    reason = (data or {}).get("promptFeedback") or [c.get("finishReason") for c in (data or {}).get("candidates", [])]
    raise RuntimeError(f"yanıtta görsel yok (filtre/model sorunu olabilir): {reason}")


def remove_background(im: Image.Image) -> Image.Image:
    """Dört köşeden başlayıp köşe rengine benzeyen bağlı alanı saydam yapar.

    Sprite'ın içindeki beyaz alanlar (penguen göğsü gibi) koyu dış çizgiyle
    kapalıysa dış bağlantısı olmadığı için silinmez.
    """
    im = im.convert("RGBA")
    w, h = im.size
    draw = ImageDraw.Draw(im)
    for xy in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        if im.getpixel(xy)[3] == 0:
            continue
        draw.floodfill(xy, (0, 0, 0, 0), thresh=BG_TOLERANCE)
    return im


def fit_sprite(im: Image.Image) -> Image.Image:
    """Hayvanı kırpar, SPRITE_SIZE kareye sığdırır; alfa 0/255 olur."""
    bbox = im.getchannel("A").getbbox()
    if bbox is None:
        raise RuntimeError("arka plan temizlendikten sonra hayvan kalmadı (eşik/prompt kontrol edin)")
    im = im.crop(bbox)

    box = SPRITE_SIZE - 2 * PAD
    scale = min(box / im.width, box / im.height)
    nw = max(1, round(im.width * scale))
    nh = max(1, round(im.height * scale))
    # Premultiplied küçültme: saydam kenarlardan koyu hale oluşmasın.
    small = im.convert("RGBa").resize((nw, nh), Image.Resampling.BOX).convert("RGBA")
    small.putalpha(small.getchannel("A").point(lambda v: 255 if v >= 128 else 0))

    canvas = Image.new("RGBA", (SPRITE_SIZE, SPRITE_SIZE), (0, 0, 0, 0))
    x = (SPRITE_SIZE - nw) // 2
    y = SPRITE_SIZE - PAD - nh  # alta yakın; yukarı sallanma için en az 1 px boşluk
    canvas.paste(small, (x, y), small)
    return canvas


def reduce_palette(im: Image.Image) -> Image.Image:
    """Görünür pikselleri en fazla PALETTE_COLORS renge indirir (dithering yok)."""
    alpha = im.getchannel("A")
    q = im.convert("RGB").quantize(
        colors=PALETTE_COLORS,
        method=Image.Quantize.MEDIANCUT,
        dither=Image.Dither.NONE,
    ).convert("RGB")
    out = q.convert("RGBA")
    out.putalpha(alpha)
    return out


def build_strip(sprite: Image.Image) -> Image.Image:
    """Oyunun beklediği 4 kareli yatay şerit."""
    strip = Image.new("RGBA", (SPRITE_SIZE * STRIP_FRAMES, SPRITE_SIZE), (0, 0, 0, 0))
    for i in range(STRIP_FRAMES):
        strip.paste(sprite, (i * SPRITE_SIZE, BOB[i % len(BOB)]), sprite)
    return strip


def main() -> None:
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass

    ap = argparse.ArgumentParser(description="Hayvanat bahçesi sprite'larını Gemini ile üretir.")
    ap.add_argument("--dry-run", action="store_true", help="API çağrısı yapmadan prompt'ları yazdır")
    ap.add_argument("--only", choices=list(ANIMAL_DESC), help="yalnızca bu hayvanı üret")
    args = ap.parse_args()

    names = [args.only] if args.only else list(ANIMAL_DESC)

    if args.dry_run:
        print(f"Kuru çalışma (API çağrısı yok). Model: {GEMINI_MODEL}")
        print(f"Boyut: {SPRITE_SIZE}px kare, {STRIP_FRAMES} kare şerit ({SPRITE_SIZE * STRIP_FRAMES}x{SPRITE_SIZE})")
        for n in names:
            print(f"\n[{n}] -> {OUT / f'animal_{n}.png'}")
            print("Prompt: " + prompt_for(n))
        return

    api_key = os.environ.get(API_KEY_ENV, "").strip()
    if not api_key:
        print(f"HATA: {API_KEY_ENV} ortam değişkeni tanımlı değil.\n"
              f"Ayarlayın (PowerShell: $env:{API_KEY_ENV} = \"...\") ya da --dry-run kullanın.",
              file=sys.stderr)
        sys.exit(1)

    OUT.mkdir(parents=True, exist_ok=True)
    failed: list[str] = []
    for n in names:
        print(f"{n}: Gemini'den görsel isteniyor ({GEMINI_MODEL})...")
        try:
            raw = gemini_image(prompt_for(n), api_key)
            sprite = reduce_palette(fit_sprite(remove_background(raw)))
        except RuntimeError as e:
            print(f"  HATA ({n}): {e}", file=sys.stderr)
            failed.append(n)
            continue
        path = OUT / f"animal_{n}.png"
        build_strip(sprite).save(path, optimize=True)
        print(f"  kaydedildi: {path} ({SPRITE_SIZE * STRIP_FRAMES}x{SPRITE_SIZE})")

    if failed:
        print(f"Başarısız: {', '.join(failed)}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
