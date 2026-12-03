# assets/

Hazır asset paketleri buraya çıkarılır. **Her paket kendi lisansıyla gelir.**
Bu klasör git'e eklenmez (`assets/sunnyside/` .gitignore içinde) ve Godot
tarafından taranmaz (`assets/sunnyside/.gdignore`).

## Sunnyside World (danieldiggle)

https://danieldiggle.itch.io/sunnyside

| Dosya | İçerik |
| --- | --- |
| `Sunnyside_World_ASSET_PACK_V2.1.zip` | 16x16 tileset, dekor, UI, yan görünüm karakterler |
| `Sunnyside_Human_4-6-8way_BETA.zip` | **aslında `.aseprite`**: 310 kare, S/SE/NE/N yönleri |

> İkinci dosya zip değil Aseprite kaynağıdır; uzantısı olmadığı için `.zip`
> adıyla inmiş olabilir. `tools/aseprite_export.py` ve
> `tools/build_character_sheets.py` bu dosyayı doğrudan okur.

Lisans: ticari kullanım ✅, değiştirme ✅, yeniden satış ❌, NFT ❌, AI eğitimi ❌.

## Üretilen karakterler

`tools/build_character_sheets.py` → `art/characters/`

| Dosya | İçerik |
| --- | --- |
| `<id>_walk.png` | 4 yön x 4 kare, 24x24 |
| `<id>_idle.png` | 4 yön x 4 kare, 24x24 |
| `<id>_frames.tres` | Godot SpriteFrames (walk/idle_down/right/up/left) |

13 karakter: `player` + `npc_01..npc_12`. Aynı gövdeden ten, gömlek ve saç
rengi değiştirilerek üretilir; saç modeli kaynak dosyada 4 yön için tek
("bowl hair") olduğundan tüm karakterler aynı saç kesimini kullanır.

## Klasör kuralı

```
assets/
  sunnyside/          ham paket (git dışı, Godot dışı)
  ui/                 buton, ikon, font
  audio/              müzik, SFX
```

Oyun kodu yalnızca `res://art/characters/...` gibi **üretilmiş** dosyalara bağlanır.
