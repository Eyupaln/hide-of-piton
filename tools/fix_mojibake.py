# -*- coding: utf-8 -*-
"""PowerShell'in cp1252 okuma hatasiyla bozulan UTF-8 dosyalarini onarir.

Satir satir calisir; zaten dogru olan Turkce satirlar cp1252'ye
kodlanamadigi icin dokunulmadan kalir (karisik dosyalar guvenli).

Kullanim: python tools/fix_mojibake.py tests/a.gd tests/b.gd
"""
import sys
from pathlib import Path

for arg in sys.argv[1:]:
    p = Path(arg)
    raw = p.read_text(encoding="utf-8-sig")
    out = []
    changed = 0
    for line in raw.split("\n"):
        fixed = None
        for codec in ("cp1252", "latin-1"):
            try:
                cand = line.encode(codec).decode("utf-8")
            except (UnicodeEncodeError, UnicodeDecodeError):
                continue
            fixed = cand
            break
        if fixed is not None and fixed != line:
            out.append(fixed)
            changed += 1
        else:
            out.append(line)
    if changed == 0:
        print("zaten temiz:", p)
        continue
    p.write_text("\n".join(out), encoding="utf-8", newline="\n")
    print("fixed %s (%d satir)" % (p, changed))
