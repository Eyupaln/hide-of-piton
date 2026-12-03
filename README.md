# Kayıp Piton: Hayvanat Bahçesi Dedektifi

Top-down 2D dedektif oyunu (Godot 4.x, GDScript).
Hayvanat bahçesinden kaçan Zeytin adlı pitonu, 12 NPC ile konuşup mini oyunlar çözerek bul.

- Tasarım dokümanı: [docs/GDD.md](docs/GDD.md)
- Oyun süresi: 15-20 dakika
- Ekip: 1 geliştirici, 18 karakter (6 telsiz + 12 NPC)

## Klasör yapısı

```
KayipPiton/
  docs/        GDD ve tasarım notları
  autoload/    GameState, EventBus, Controls, MiniGames, Radio
  scenes/      player, npc, ui, zones
  data/        npc_01..npc_12.json, radio_T1..T6.json
  minigames/   quiz, matching, click_find, choice
  art/         üretilen sprite'lar (characters/)
  audio/       müzik ve ses efektleri
  assets/      indirilen hazır asset paketleri (git'e girmez)
  tools/       yardımcı betikler
```

## Kurulum

1. Godot 4.x indir: https://godotengine.org/download
2. Bu klasörü Godot'ta `Import` ile aç (`project.godot`).
3. `F5` ile çalıştır.

## Kontroller

| Tuş | İşlev |
| --- | --- |
| WASD / oklar | Yürü |
| E | Konuş / etkileşim |
| Tab | Defter |
| Esc | Defter açıksa kapat |

## Karakter görselleri

`art/characters/` içindeki 13 karakter Sunnyside World paketinden üretilir:

```powershell
# krita-mcp venv'inde aseprite-reader + Pillow gerekir
C:\Users\eypal\krita-mcp\.venv\Scripts\python.exe tools\build_character_sheets.py
```

| Dosya | İçerik |
| --- | --- |
| `<id>_walk.png` | 4 yön x 4 kare yürüme, 24x24 |
| `<id>_idle.png` | 4 yön x 4 kare dinlenme, 24x24 |
| `<id>_frames.tres` | Godot `SpriteFrames` (walk/idle x down/right/up/left) |

Kaynak `.aseprite` dosyası: `assets/sunnyside/` (lisans nedeniyle git'e eklenmez).
Karakterler aynı gövdeden ten/gömlek/saç rengi değiştirilerek üretilir; oyun içinde
`npc_XX.json` id'si ile eşleşir.

## Durum

- [x] Klasör iskeleti ve autoload'lar (GameState, EventBus, Controls, MiniGames, Radio)
- [x] 12 NPC + 6 telsiz verisi (JSON)
- [x] Player + NPC + DialogueBox + HUD (giriş bölgesi oynanabilir)
- [x] 4 mini oyun şablonu (quiz, matching, click_find, choice) + `MiniGames`
- [x] Telsiz sistemi: `data/radio_T*.json`, tetikleyici tabanlı (T1-T6)
- [x] Defter UI (Tab): bölgeye göre 12 NPC, ipuçları, final tahmini
- [x] Karakter sprite'ları + yön animasyonları (13 karakter, 4 yön)
- [x] Oyun sonu ekranı (kazandın/kaybettin + yeniden başlat)
- [x] Smoke test: `tests/smoke_test.tscn`
- [ ] 4 bölgenin haritaları ve bölgeler arası geçiş
- [ ] Ses efektleri / müzik

## Lisans / kaynaklar

Hazır asset paketleri `assets/` altında, her birinin kendi lisansı ile gelir.
Sunnyside World (danieldiggle): ticari kullanım serbest, yeniden satış ve AI eğitimi yasak.
