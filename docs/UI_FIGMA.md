# UI tasarım rehberi (Figma → Godot)

Bu dosya, UI'ı Figma'da çizerken gereken ölçüleri ve kuralları toplar.
Tüm sayılar **oyun pikseli** cinsindendir (aşağıda açıklanıyor).

---

## 1. Temel ölçü: 480 × 270

Oyun 480 × 270 piksellik küçük bir tuvale çizilir, sonra ekrana **tam sayı katıyla** büyütülür:

| Ekran | Kat | 1 oyun pikseli |
| --- | --- | --- |
| 1440 × 810 (şu anki pencere) | 3× | 3 ekran pikseli |
| 1920 × 1080 (PC, tam ekran) | 4× | 4 ekran pikseli |
| 2400 × 1080 telefon (yatay) | 4× | 4 ekran pikseli, yanlarda fazladan alan |

**Figma ayarı**
- Ana frame: **480 × 270**, yatay (landscape). Oyun mobilde de yalnızca yatay oynanacak.
- Izgara: **4 px** (ince ayar için 2 px). Her şey tam sayı koordinatta dursun: 0,5 px kenar olmasın.
- Dışa aktarma: **PNG @1x**. Büyütmeyi Godot yapar; @2x/@3x verirsen pikseller bulanıklaşır.
- Gölge ve bulanıklık efekti kullanma. Gerekiyorsa sert, 1–2 px ofsetli düz renkli gölge çiz.

### Geniş telefonlar (19.5:9)

Telefonlar 16:9'dan geniştir. Böyle bir ekranda oyun tuvali **585 × 270**'e kadar genişleyebilir.
- Önemli her şeyi ortadaki **480 × 270 güvenli alana** koy.
- Yan kenarlara yapışan öğeler (HUD, telsiz, joystick) kenara göre hizalanır, sabit x'e göre değil.
- Çentik / kamera deliği için sol ve sağdan **16 px** boş bırak.

> Not: Bunun çalışması için `project.godot` içinde `stretch/aspect="expand"` gerekiyor. UI'ı bağlarken ben ayarlarım.

---

## 2. Dokunmatik kuralları (mobil için şimdiden)

Kontroller şimdilik klavyede kalıyor, ama kartları baştan mobile uygun çiz:

| Kural | Ölçü (oyun pikseli) |
| --- | --- |
| En küçük dokunulabilir düğme | **28 × 28** (≈ 7 mm) |
| Liste satırı / şık düğmesi yüksekliği | **24–28** |
| Düğmeler arası boşluk | en az **4** |
| Joystick alanı (sol alt) | **96 × 96** alan, 64 px çap |
| Aksiyon düğmeleri (sağ alt) | **36 × 36** (E/konuş), **28 × 28** (defter, menü) |

Sol alt ve sağ alt köşeleri (~100 × 100) ileride joystick ve düğmeler alacak. Kalıcı UI'ı oraya koyma.

---

## 3. Yazı tipi

- **Piksel font** kullan. Şu an ekrandaki düz font, piksel dünyayla uyumsuz.
- Font **Türkçe karakterleri** desteklemeli: ç ğ ı İ ö ş ü. İndirmeden önce "İıĞğŞş" yazıp dene.
- Boyutlar fontun kendi ızgarasının katı olmalı (çoğu piksel font için **8 / 16** ya da **7 / 14**). Ara boyut bulanıklaşır.

| Kullanım | Boyut |
| --- | --- |
| Gövde metni, diyalog, liste | 8 (ya da fontun tabanı) |
| Başlık, isim etiketi | 16 (2×) |
| Bölge adı afişi | 16 |

Kullandığın fontun `.ttf` dosyasını bana ver; Godot tema dosyasına ben bağlarım.

---

## 4. Ekranlar ve şu anki ölçüler

Kutular şu an kodla çiziliyor. Aşağıdaki ölçüler **şu anki** yerleşim; bunları değiştirebilirsin, yeni ölçüyü söylemen yeterli.

### 4.1 HUD (her zaman görünür)
- Konum: sol üst, `x 8, y 6`, yükseklik **20**.
- İçerik: `Defter: 3 ipucu · Tahmin: 3 · Arka bahçe: kilitli`.
- Öneri: metin yerine **ikon + sayı** (defter ikonu, kalp/hak ikonu, kilit ikonu). İkon **16 × 16**.

### 4.2 Bölge adı afişi
- Bölgeye girince üst ortada ~2 sn görünüp kayboluyor. `y 30`, yükseklik **22**.
- 4 bölge: GİRİŞ, KAFE, SÜRÜNGENLER, ARKA BAHÇE. Afiş/şerit tasarımı için genişlik ~**160**.

### 4.3 Etkileşim balonu ("E")
- NPC'nin başının üstünde, ~**16 × 16**.
- Mobilde bu balonun kendisi dokunulabilir olacak; o yüzden çizimi **16 × 16**, dokunma alanı **28 × 28**.
- Arama noktaları (sera vb.) aynı balonu `?` ile kullanıyor.

### 4.4 Diyalog kutusu ⭐ en önemli kart
- Konum: alt, kenarlardan **12** içeride → **456 × 92** (`x 12, y 166`).
- İçerik: isim etiketi, 2–3 satır metin, "devam" ipucu.
- **Portre önerisi:** solda **48 × 48** karakter portresi. Karakter sprite'ları 24 × 24, yani portre onun 2 katı. 18 karakterin her biri için bir portre.
- Kapatma: sağ üstte **✕** (28 × 28 dokunma alanı). Esc'nin dokunmatik karşılığı bu olacak.
- "Devam" için kutunun **tamamı** dokunulabilir alan.

### 4.5 Telsiz paneli
- Konum: sağ üst, **224 × 58** (`x 248, y 8`). Şu an HUD metniyle üst üste biniyor; yeniden yerleştirilmeli.
- İçerik: konuşan (Şef, İzci, Veteriner, Güvenlik, Bakıcı, Stajyer) + 1–2 satır metin.
- Öneri: solda **24 × 24** telsiz portresi + küçük telsiz ikonu.

### 4.6 Dedektif defteri (Tab)
- Tam ekran kart, kenarlardan `24 yatay / 12 dikey` içeride → **432 × 246**.
- 4 bölge başlığı altında 12 NPC satırı (kaydırılabilir liste).
- Her satır: isim, ipucu metni, işaret durumu. Satıra dokununca işaret değişir:
  - işaretsiz → **✓ doğru gibi** (yeşil) → **? şüpheli** (kırmızımsı) → işaretsiz
  - Henüz ipucu yoksa satır soluk ve tıklanamaz.
- Satır yüksekliği en az **24** (dokunmatik için).
- Altta: "Piton nerede?" ipucu satırı ve kapat (✕).
- Öneri: gerçek bir defter gibi (kâğıt doku, spiral cilt). En güçlü görsel kimlik fırsatı bu ekranda.

### 4.7 Mini oyun kartı (4 şablon, aynı çerçeve)
- Genişlik en fazla **380** (seçim oyunu **400**), yükseklik ekranın tamamı eksi **8** üst/alt → en fazla **254**.
- Üst satır: başlık + sağda **✕** düğmesi (her zaman görünür).
- Altında kaydırılabilir içerik. Uzun içerik kaydırılır, ama tasarımda kaydırma gerektirmemeye çalış.
- Şablonlar:
  1. **Soru** (N2, N3, N7, N8, N10): soru, opsiyonel 3–5 satır Python kodu (monospace, yeşil), 3–4 şık düğmesi.
  2. **Eşleştirme** (N1, N4, N5, N6): iki sütun düğme, 3–4 çift.
  3. **Tıklayıp bul** (N9): **340 × 170** çizim alanı.
  4. **Seçim / yalan tespiti** (N11, N12): soru + 3 uzun şık.
- Doğru/yanlış geri bildirimi: kartın altında tek satır (yeşil / kırmızı).

### 4.8 Oyun sonu (kazandın / kaybettin)
- Ortada kart, en az **300** genişlik.
- Başlık (16), açıklama (11), **"Tekrar oyna"** (26 yüksek) ve **"Çık"** (24 yüksek) düğmeleri.

### 4.9 Henüz olmayan ekranlar (çizersen eklerim)
- **Başlangıç menüsü:** logo, Oyna, Ayarlar, Çık.
- **Duraklat menüsü:** Devam, Defter, Ayarlar, Ana menü.
- **Mobil kontrol katmanı:** joystick + E + defter düğmeleri (bkz. bölüm 2).

---

## 5. Kutular nasıl dışa aktarılır (9-slice)

Paneller her boyuta uzayabilsin diye **9-slice** kullanılacak:

1. Her panel türü için küçük bir kare çiz (ör. **24 × 24** ya da **32 × 32**). Köşeler süslü olabilir, kenarlar ve orta tekrarlanabilir düz desen olmalı.
2. Köşe kalınlığını not et (ör. "köşeler 8 px"). Bu, Godot'taki kenar payı (margin) olur.
3. **PNG @1x** olarak ver.

Gereken paneller: diyalog kutusu, telsiz, defter sayfası, mini oyun kartı, düğme (normal / üzerinde / basılı / pasif = 4 durum), ✕ düğmesi.

**Renkler:** Kullandığın paleti 8–16 renk arasında tut, hex kodlarını bir liste halinde ver. Sunnyside / Kenney karolarıyla uyumlu olsun diye sıcak, az doygun tonlar iyi gider.

---

## 6. Bana teslim ederken

- `art/ui/` klasörüne PNG'ler (@1x), isimler İngilizce ve küçük harf: `panel_dialogue.png`, `btn_normal.png` ...
- Her 9-slice için köşe payı.
- Font `.ttf` dosyası ve hangi boyutların kullanılacağı.
- Renk paleti (hex).
- Her ekranın 480 × 270 frame'den bir ekran görüntüsü (konumları oradan alırım).

## 7. Karakter isimleri

18 karakterin isimlerini şu formatta yaz, JSON'lara ben işlerim:

```
T1 Şef        : ...
T2 İzci       : ...
T3 Veteriner  : ...
T4 Güvenlik   : ...
T5 Bakıcı     : ...
T6 Stajyer    : ...
N1 Bilet gişesi      : ...
N2 Dondurmacı        : ...
N3 Simitçi           : ...
N4 Çocuk             : ...
N5 Turist fotoğrafçı : ...
N6 Yaşlı bakıcı      : ...
N7 Kafe garsonu      : ...
N8 Güvenlik amiri    : ...
N9 Bahçıvan          : ...
N10 Hediyelik satıcısı : ...
N11 Sokak sanatçısı  : ...
N12 Şüpheli ziyaretçi : ...
```
