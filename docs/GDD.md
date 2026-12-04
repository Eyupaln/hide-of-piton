# Kayıp Piton: Hayvanat Bahçesi Dedektifi — Oyun Tasarım Dokümanı

3 Ara 2026 · @eyüp

## 1. Oyun özeti

Kayıp Piton, Godot 4 ile yapılan top-down 2D bir dedektif oyunudur: oyuncu, hayvanat bahçesinden kaçan Zeytin adlı pitonu NPC'lerle konuşup mini oyunlar çözerek bulur.

| Başlık | Karar |
| --- | --- |
| Tür | Top-down 2D dedektif / keşif + mini oyunlar |
| Motor ve dil | Godot 4.x, GDScript (Python'a çok benzer sözdizimi) |
| Oyun süresi | 15-20 dakika |
| Ekip | Tek geliştirici (ben); sınıftan 18 kişi karakter olarak yer alır (6 telsiz + 12 NPC) |
| Harita | Tek hayvanat bahçesi, 4 bölge |
| Python bağı | 3 mini oyun Python kodu okutur (bölüm 5) |

> **Önemli:** Dönem projesi "Python ile" isteniyorsa Godot kullanmadan önce hocadan yazılı ya da sözlü onay al. Onay çıkmazsa aynı tasarım Pygame'e taşınır; sahneler ve diyalog verisi aynı kalır.

## 2. Hikaye ve senaryo

Sabah 09:00'da hayvanat bahçesinin sürüngenler bölümünde Zeytin adlı 2 metrelik piton kafesinden kaybolur. Oyuncu, bahçeye çağrılan dedektiftir ve 6 kişilik arama ekibini telsizden yönetir.

- **Perde 1: Kayıp.** Oyuncu giriş kapısında telsizden görevi alır. Şef durumu anlatır, ekip bölgelere dağılır.
- **Perde 2: Soruşturma.** Oyuncu 12 NPC ile konuşur. Her NPC önce küçük bir mini oyun ister, sonra ipucu verir. İpuçlarının 4'ü yanlıştır (kırmızı balık). Telsiz ekibi de bazen çelişkili bilgi verir.
- **Perde 3: Final.** Doğru ipuçları arka bahçedeki seraya işaret eder. Oyuncu pitonun yerini seçer, yanılırsa tahmin hakkı kaybeder.

**Sürpriz son:** Kimse kötü niyetli değildir. Komik stajyer kafesin kilidini yanlışlıkla açık bırakmıştır ve telsizde bunu kazara itiraf ederek asıl ipucunu verir. "Şüpheli ziyaretçi" ise sadece pitonu fotoğraflamaya çalışan meraklı bir turisttir. Zeytin seranın sıcağında uyuyor halde bulunur.

## 3. Oynanış döngüsü

Oyun giriş kapısında başlar ve arka bahçede pitonun yeri seçilince biter; arada oyuncu 12 NPC'den 8 doğru ipucu toplar.

1. **Başla:** Giriş kapısında telsiz görevi verir, defter açılır.
2. **Gez:** Oyuncu WASD ile bölgelerde yürür, NPC'ye yaklaşıp E tuşuna basar.
3. **Konuş:** Diyalog açılır, NPC mini oyunu önerir.
4. **Oyna:** Mini oyunu kazanırsa ipucu defterine yazılır; kaybederse tekrar deneyebilir.
5. **Dinle:** Telsiz ekibi araya girip yorum yapar, bazen yanlış yönlendirir.
6. **Değerlendir:** Defterde ipuçları "doğru gibi / şüpheli" diye işaretlenir.
7. **Kapı açılır:** 5 doğru ipucu toplanınca arka bahçe kapısı açılır.
8. **Bitir:** Oyuncu 3 olası yerden birini seçer (sera, kafe arkası, kaya havuzu).

| Durum | Koşul |
| --- | --- |
| Kazanma | Doğru yeri seçmek (sera) |
| Yanlış tahmin | 3 hakkın 1'i gider |
| Kaybetme | 3 hak biterse Zeytin başka bahçeye geçmiştir, bölüm baştan oynanır |

**Defter (UI):** Tek sahne, 12 satır, her NPC için kutucuk; ipucu metni NPC'nin JSON dosyasından gelir.

## 4. Harita ve bölgeler

Harita tek bir hayvanat bahçesidir ve 4 bölgeye ayrılır; her bölgede 3 NPC durur, böylece 4 x 3 = 12 NPC yerleşir.

| Bölge | NPC'ler | Atmosfer | Sahne dosyası |
| --- | --- | --- | --- |
| 1. Giriş ve sokak | Bilet gişesi, Dondurmacı, Hediyelik eşya satıcısı | Kalabalık, renkli, gürültülü | `zone_entrance.tscn` |
| 2. Kafe | Simitçi, Çocuk, Kafe garsonu | Sıcak, sohbet ağırlıklı | `zone_cafe.tscn` |
| 3. Hayvan bölümü | Turist fotoğrafçı, Yaşlı bakıcı, Güvenlik amiri | Kafesler, izler, kamera odası | `zone_animals.tscn` |
| 4. Arka bahçe | Bahçıvan, Sokak sanatçısı, Şüpheli ziyaretçi | Sakin, gerilimli, sera görünür | `zone_backyard.tscn` |

> **Kural:** Bölgeler arası geçiş kapı ile olur (Area2D + sahne değiştirme). Tek TileMap paleti kullanılır; Kenney ya da itch.io hazır asset'i yeter, özel harita çizimi gerekmez.

## 5. Karakterler ve mini oyunlar

Oyunda 18 sınıf arkadaşı karakter olarak yer alır, hepsini ben yazarım: 6'sı telsizden konuşan arama ekibi, 12'si sahada duran NPC'dir. "Sorumlu" sütununa karakterin esinlendiği sınıf arkadaşının adını yazarım.

### Telsiz ekibi (6 kişi)

Oyuncunun canlandırdığı dedektif: **Musa**.

Ekip sahada da gezinir; E ile konuşulur. Telsiz mesajı gelmeden önce kendi işinden bahseder, geldikten sonra telsizde söylediğini yüz yüze tekrarlar (mini oyun ve ipucu yok). Konum ve satırlar `data/radio_TX.json` içindeki `field` alanında.

| # | Rol | Telsizde görevi | Arkadaş | Sahada |
| --- | --- | --- | --- | --- |
| T1 | Merkez / Şef | Görev verir, baskı kurar | Eyyüp | Giriş |
| T2 | İzci | Ayak izi bulur, bazen yanlış yön söyler | Mehemmed | Sürüngenler |
| T3 | Veteriner | Pitonun davranışını anlatır | Aysel | Sürüngenler |
| T4 | Güvenlik | Kamera kaydından haber getirir | Kenan | Giriş |
| T5 | Bakıcı | Alışkanlıkları anlatır, bir yerde yanılır | Halit | Arka bahçe |
| T6 | Stajyer | Hata yapar, kilidi açık bıraktığını kazara söyler | Bilal | Kafe |

### Sahadaki NPC'ler (12 kişi)

4 NPC kırmızı balıktır (yanlış ipucu verir): Dondurmacı, Turist, Garson, Hediyelik satıcısı.

| # | NPC | Mini oyun | İpucu | Tür | Arkadaş |
| --- | --- | --- | --- | --- | --- |
| N1 | Bilet gişesi | Bilet numarası eşleştirme | Sabahtan beri kaç kişi girdi | Doğru || Gülçin |
| N2 | Dondurmacı | Doğru dondurma siparişi | "Yılan kafeye gitti" | Kırmızı balık || Rıza |
| N3 | Simitçi | Para üstü hesabı | Bir çocuk bir şey gördü | Doğru || Müseyip |
| N4 | Çocuk | Hafıza kartları | Yılan çalıların arkasında kayboldu | Doğru || Eylül |
| N5 | Turist fotoğrafçı | Fotoğrafta farkı bul | Eski deri izi, yanlış yön | Kırmızı balık || Duygu |
| N6 | Yaşlı bakıcı | Ayak izi eşleştirme (liste/indeks) | İz arka bahçeye gidiyor | Doğru || Ertuğrul |
| N7 | Kafe garsonu | Sipariş döngüsü | "Mutfağa girdi" | Kırmızı balık || Diyar |
| N8 | Güvenlik amiri | Python çıktısı tahmini | Kamera: sera yönü | Doğru || Mircefer |
| N9 | Bahçıvan | Sarsılan çalıyı bul | Çalı sera yolunda | Doğru || Nazar |
| N10 | Hediyelik satıcısı | Pazarlık seçimi | "Havuza düştü" | Kırmızı balık || Zümra |
| N11 | Sokak sanatçısı | Seçim sorusu (ritim yerine) | Şüpheli biri dolaşıyordu | Doğru || Ali |
| N12 | Şüpheli ziyaretçi | Yalan tespiti (diyalog seçimi) | Kilit ipucu: sera sıcak, piton orada | Doğru || Ertan |

**Python'lu mini oyunlar:** Üç mini oyun Python bağını kurar: N8 (kod çıktısını tahmin et), N6 (liste ve indeks), N7 (döngüyle sipariş sayma). Kodlar 3-5 satırı geçmez.

## 6. Tek kişilik iş planı

12 NPC'yi tek başıma yetiştirmek için her NPC'ye özel mini oyun yazmıyorum; 4 ortak şablon yazıp NPC'leri sadece JSON ile dolduruyorum.

| Mini oyun şablonu | Kullanan NPC'ler | İçerik nereden gelir |
| --- | --- | --- |
| Çoktan seçmeli soru | N2, N3, N7, N8, N10 | JSON: soru, 3-4 şık, doğru şık |
| Eşleştirme / hafıza kartı | N1, N4, N5, N6 | JSON: eşleşecek çiftler |
| Tıklayıp bul | N9 | JSON: hedef konum |
| Diyalog seçimi (yalan tespiti) | N11, N12 | JSON: seçenekler ve doğru cevap |

**Git:** Tek main branch yeterli; her işten sonra commit at, haftada bir yedeğini başka yere al.

**Sonuç:** 12 NPC için 12 ayrı oyun yerine 4 sahne + 12 JSON dosyası yazılır; yeni NPC eklemek yalnızca bir JSON yazmaktır.

**Haftalık kontrol noktaları:**
- [ ] Hafta 2 sonu: 4 bölge gezilebiliyor, diyalog JSON'dan çalışıyor
- [ ] Hafta 3 sonu: 4 mini oyun şablonu çalışıyor
- [ ] Hafta 4 sonu: 12 NPC ve 6 telsiz mesajı dolu
- [ ] Hafta 5: final, ses, test

## 7. Teknik mimari (Godot 4)

Oyun 5 ortak parçadan oluşur ve içerik tamamen JSON dosyalarından gelir, bu yüzden sınıf arkadaşları kod bilmeden de katkı verebilir.

| Parça | Tür | Görevi |
| --- | --- | --- |
| GameState | Autoload | Toplanan ipuçları, kalan tahmin hakkı, hangi NPC'yle konuşuldu |
| EventBus | Autoload | Sinyal merkezi: `clue_found`, `dialogue_started`, `radio_message` |
| Player.tscn | CharacterBody2D | WASD hareket, etkileşim alanı |
| NPC.tscn | Area2D | JSON yolunu alır, E ile diyalog başlatır |
| DialogueBox.tscn | Control | JSON'dan satır ve seçenek gösterir |
| RadioBox.tscn | Control | Zamanlayıcıyla telsiz mesajı gösterir |
| MiniGame_Base.tscn | Temel sahne | Her mini oyun bunu miras alır, `finished(success)` sinyali verir |

**Klasör yapısı:**

```
res://
  autoload/   game_state.gd, event_bus.gd
  scenes/     player, npc, ui, zones
  data/       npc_01.json ... npc_12.json, radio_T1.json ...
  minigames/  quiz.tscn, matching.tscn, click_find.tscn, choice.tscn
  art/        sprite ve portreler
  audio/
```

**NPC JSON örneği:**

```json
{
  "id": "npc_06",
  "name": "Yaşlı Bakıcı",
  "zone": "animals",
  "is_red_herring": false,
  "dialogue": [
    "Zeytin'i çocukluğundan beri tanırım.",
    "Yardım edersen sana iz hakkında bir şey söylerim."
  ],
  "minigame": "res://minigames/matching.tscn",
  "clue": "İz arka bahçeye doğru gidiyor."
}
```

**Akış:** NPC'ye E → DialogueBox JSON'u okur → mini oyun sahnesi açılır → `finished(true)` gelirse `GameState.add_clue(id)` → defter güncellenir.

## 8. Yol haritası: nereden başlayıp nerede biteceğim

İlk gün yazılacak şey tek bir odada yürüyen karakter ve konuşan tek bir NPC'dir; proje, 12 NPC'li bahçe oyunu tam çalışıp teslim edildiğinde biter. Takvim 5 haftaya göre kurulmuştur, dönem bitiş tarihin farklıysa haftaları ona göre sıkıştır.

### İlk 3 gün (başlangıç noktası)

1. Godot 4 projesi aç, Git deposu kur, klasör yapısını (bölüm 7) oluştur.
2. `Player.tscn`: WASD ile yürüyen kare sprite, `Camera2D`.
3. `NPC.tscn`: bir NPC, E'ye basınca "Merhaba" yazan `DialogueBox`.

Bu üç adım çalışınca temel hazırdır; gerisi bunun tekrarı ve genişletilmesidir.

### Haftalık plan

| Hafta | Hedef | Çıkış kriteri (bitti sayılır) |
| --- | --- | --- |
| 1 | Oyuncu, kamera, TileMap, tek bölge, tek NPC | Karakter yürür, NPC konuşur |
| 2 | JSON diyalog, defter UI, 4 bölge iskeleti ve geçişler | 4 bölge arasında gezilir |
| 3 | MiniGame_Base + 4 şablon (soru, eşleştirme, tıklama, seçim) | Her şablon bir NPC'de çalışır |
| 4 | Telsiz sistemi, 12 NPC ve 6 telsiz içeriği JSON olarak dolar | 12 NPC çalışır, telsiz mesajı gelir |
| 5 | Final sahnesi, ses, menüler, test | Baştan sona oynanır, takılma yok |
| Teslim | Sunum, README, demo videosu | Kontrol listesi (bölüm 9) tamam |

**Bitiş kriteri (Definition of Done):**
- [ ] Giriş kapısından başlayıp final seçimine kadar oyun kesintisiz oynanıyor
- [ ] 12 NPC'nin hepsi konuşuyor ve mini oyunu çalışıyor
- [ ] 6 telsiz mesajı doğru zamanda geliyor
- [ ] Kazanma ve kaybetme ekranları var
- [ ] Oyun 15-20 dakikada bitiyor

**Zaman yetmezse önce neyi kes:**
1. Ses efektleri ve müzik
2. Telsizde zamanlı mesajlar, yerine olay tetikli mesajlar
3. Hafıza kartları (N4), yerine tek soru
4. Telsizin sesli konuşması, yerine yalnızca metin

**Asla kesilmeyecekler:** Diyalog sistemi, ipucu defteri, final seçimi.

## 9. Riskler ve teslim kontrol listesi

En büyük risk hocanın "Python" şartıdır, ikincisi ise işi tek başıma yetiştirmektir.

| Risk | Olasılık | Önlem |
| --- | --- | --- |
| Hoca Godot/GDScript'i Python saymaz | Yüksek | Başlamadan onay al; olmazsa Pygame'e taşı |
| Tek kişi olduğum için zaman yetmez | Yüksek | 4 ortak şablon kullan, gerekirse bölüm 8'deki kesme listesine göre kes |
| Mini oyunlar hata verir, oyun çöker | Orta | MiniGame_Base her sahneyi try-benzeri korur; hata olursa NPC ipucunu doğrudan verir |
| Bozulan ya da kaybolan proje dosyası | Orta | Düzenli commit ve haftalık yedek |
| Kapsam büyümesi | Orta | Bölüm 8'deki kesme listesine uy |

**Teslim kontrol listesi:**
- [ ] Hocadan Godot/GDScript onayı alındı
- [ ] Oyun baştan sona oynanıyor (kazanma ve kaybetme)
- [ ] 18 sınıf arkadaşı karakter olarak oyunda yer alıyor
- [ ] Python'lu 3 mini oyun çalışıyor
- [ ] Kredi ekranında sınıf arkadaşlarının adları yazıyor
- [ ] README: kurulum, kontroller, kim ne yaptı
- [ ] Dışa aktarılmış sürüm (Windows .exe ya da web) test edildi
- [ ] Sunum için 2 dakikalık demo videosu kaydedildi

## Açık sorular

- Dönem projesi teslim tarihi ne zaman? (Haftalık plan buna göre ayarlanacak)
- Hoca Godot'u kabul ediyor mu?
