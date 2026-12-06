"""Üretilen tüm görselleri tek komutla, doğru sırayla yeniden kurar.

Kullanım:
    python tools/build_all_art.py            # temel görseller (art/sunny)
    python tools/build_all_art.py --all      # + portreler, arayüz, karakter sayfaları
    python tools/build_all_art.py --dry-run  # yalnızca planı yazdırır, hiçbir şey çalıştırmaz

Sıra neden önemli:
  1. build_sunnyside.py   art/sunny klasörünü SİLİP baştan kurar; bu yüzden
                          her zaman EN BAŞTA çalışır. Sonra çalışsaydı diğer
                          betiklerin art/sunny'ye yazdığı dosyaları silerdi.
  2. build_zoo_animals.py art/sunny'ye hayvanat bahçesi hayvanlarını ekler.
  3. build_zoo_props.py   build_zoo_animals'ı içe aktarır (Canvas, tone); bu
                          yüzden çalışma klasörü tools/ olmalıdır.
  4. build_python_snake.py kayıp pitonun kendisi.
  --all ile ayrıca (dosya varsa):
  5. build_portraits.py, build_ui.py      aynı Python ile.
  6. build_character_sheets.py            aseprite_reader gerektirir; KAYIP_KRITA_PY
                                          ortam değişkenindeki Python ile çalışır
                                          (tanımlı değilse atlanır).

İlk hatada durur ve hangi betiğin başarısız olduğunu yazar (çıkış kodu 1).
"""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parent

## Karakter sayfaları için ayrı sanal ortam (aseprite_reader orada kurulu).
## Makineye özel yol koda gömülmez: ortam değişkenini ayarlayın, ör.
##   set KAYIP_KRITA_PY=C:\yol\.venv\Scripts\python.exe
_krita = os.environ.get("KAYIP_KRITA_PY")
KRITA_PY = Path(_krita) if _krita else None

## Temel adımlar: (betik, python). Sıra değiştirilmemeli; bkz. docstring.
BASE = [
    ("build_sunnyside.py", None),
    ("build_zoo_animals.py", None),
    ("build_zoo_props.py", None),
    ("build_python_snake.py", None),
]

## --all ile eklenen adımlar; dosya yoksa atlanır.
## "krita" işaretli adım KAYIP_KRITA_PY tanımlı değilse atlanır.
EXTRA = [
    ("build_portraits.py", None),
    ("build_ui.py", None),
    ("build_character_sheets.py", "krita"),
]


def plan(include_extra: bool) -> list[tuple[Path, str]]:
    steps: list[tuple[Path, str]] = []
    for name, py in BASE:
        steps.append((TOOLS / name, str(py or sys.executable)))
    if include_extra:
        for name, py in EXTRA:
            script = TOOLS / name
            if not script.exists():
                print(f"[atla] {name} yok")
                continue
            if py == "krita":
                if KRITA_PY is None or not KRITA_PY.exists():
                    print(f"[atla] {name}: KAYIP_KRITA_PY ayarlı değil ya da yol yok")
                    continue
                py = str(KRITA_PY)
            steps.append((script, str(py or sys.executable)))
    return steps


def main() -> int:
    ap = argparse.ArgumentParser(description="Tüm üretilen görselleri yeniden kurar.")
    ap.add_argument("--all", action="store_true",
                    help="portreler, arayüz ve karakter sayfalarını da kur")
    ap.add_argument("--dry-run", action="store_true",
                    help="yalnızca planı yazdır, hiçbir betiği çalıştırma")
    args = ap.parse_args()

    steps = plan(args.all)
    print("Plan (çalışma klasörü: %s):" % TOOLS)
    for i, (script, py) in enumerate(steps, 1):
        print(f"  {i}. {py} {script.name}")
    if args.dry_run:
        return 0

    for i, (script, py) in enumerate(steps, 1):
        print(f"\n=== [{i}/{len(steps)}] {script.name} ===", flush=True)
        # cwd = tools/: build_zoo_props.py build_zoo_animals'ı içe aktarıyor.
        result = subprocess.run([py, str(script)], cwd=TOOLS)
        if result.returncode != 0:
            print(f"\nHATA: {script.name} başarısız oldu (çıkış kodu {result.returncode}). "
                  "Sonraki adımlar çalıştırılmadı.", file=sys.stderr)
            return 1
    print("\nTüm görseller yeniden kuruldu.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
