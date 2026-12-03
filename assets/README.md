# assets/

Hazır asset paketleri buraya çıkarılır. **Her paket kendi lisansıyla gelir.**

## İndirilmesi planlanan

### Sunnyside World (danieldiggle) — öncelikli
https://danieldiggle.itch.io/sunnyside

Şu iki dosya gerekli:
- `Sunnyside_World_ASSET_PACK_V2.1.zip`
- `Sunnyside World - Human - 4,6,8 way movement - BETA`

Buraya çıkar: `assets/sunnyside/`

| Not | Değer |
| --- | --- |
| Kare ölçüsü | 16×16 (ekranda 3× büyütme → 48 px) |
| 4 yön | Ayrı "4,6,8 way movement" beta paketinde |
| Ana paket karakterleri | Yalnız L/R (flip ile sol) |
| Lisans | Ticari ✅, değiştir ✅, yeniden satış ❌, NFT ❌, AI eğitimi ❌ |

## Klasör kuralı

```
assets/
  sunnyside/          16x16 karakter + tileset
  ui/                 buton, ikon, font
  audio/              müzik, SFX
```

Oyun kodu asset'lere **doğrudan göreli yol** ile erişir: `res://assets/sunnyside/...`

## Doğrulama

Paket indirildikten sonra kare sayılarını ve yön sırasını betikle doğrula:

```powershell
..\..\krita-mcp\.venv\Scripts\python.exe ..\..\krita-mcp\tools\sprite_tool.py sheet <klasor> out.png
```

(`sprite_tool.py` şu an 4×4 varsayıyor; Sunnyside 4/8 yönlü sheet'lerinde
satır-sütun sayısını `--rows/--cols` ile vermen gerekir.)
