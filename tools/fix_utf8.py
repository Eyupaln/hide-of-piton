# -*- coding: utf-8 -*-
"""Tek seferlik: smoke_test.gd icindeki bozuk Turkce baslik literallerini duzeltir."""
from pathlib import Path

p = Path(__file__).resolve().parent.parent / "tests" / "smoke_test.gd"
text = p.read_text(encoding="utf-8")

fixes = {
    '"GÄ°RÄ°Å\x9e"': '"GİRİŞ"',
    '"SÃœRÃœNGENLER"': '"SÜRÜNGENLER"',
    '"ARKA BAHÃ‡E"': '"ARKA BAHÇE"',
    '"baÅŸlÄ±k': '"başlık',
    '"hiÃ§ Ã§Ä±kÄ±ÅŸ kapÄ±sÄ± yok"': '"hiç çıkış kapısı yok"',
    '"oyuncu doÄŸuÅŸ noktasÄ±nda deÄŸil"': '"oyuncu doğuş noktasında değil"',
    '"Test baÅŸÄ±nda arka bahÃ§e kilitli olmalÄ±ydÄ±"': '"Test başında arka bahçe kilitli olmalıydı"',
    '"SÃ¼rÃ¼ngenler bÃ¶lgesinde 1 kilitli kapÄ± bekleniyordu, %d bulundu"':
        '"Sürüngenler bölgesinde 1 kilitli kapı bekleniyordu, %d bulundu"',
}
for bad, good in fixes.items():
    text = text.replace(bad, good)

p.write_text(text, encoding="utf-8", newline="\n")
print("fixed", p)
