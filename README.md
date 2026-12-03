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
  autoload/    GameState, EventBus (global scriptler)
  scenes/      player, npc, ui, zones
  data/        npc_01..npc_12.json, radio_T1..T6.json
  minigames/   quiz, matching, click_find, choice
  art/         sprite ve portreler
  audio/       müzik ve ses efektleri
  assets/      indirilen hazır asset paketleri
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
| Esc | Duraklat |

## Durum

- [x] Klasör iskeleti ve autoload'lar (GameState, EventBus, Controls)
- [x] 12 NPC + 6 telsiz verisi (JSON)
- [x] Player + NPC + DialogueBox + HUD (giriş bölgesi oynanabilir)
- [x] 4 mini oyun şablonu (quiz, matching, click_find, choice) + `MiniGames`
- [x] Smoke test: `tests/smoke_test.tscn` (12 JSON + 4 mini oyun)
- [ ] Defter UI (12 satırlık ipucu listesi)
- [ ] Bölgeler arası geçiş + final seçimi

## Lisans / kaynaklar

Hazır asset paketleri `assets/` altında, her birinin kendi lisansı ile gelir.
Bu depoya eklenen asset'ler yeniden dağıtım için değil, proje içi kullanım içindir.
