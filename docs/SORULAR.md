# NPC soruları: ders konuları

Her NPC, dersin 17 Python başlığından birini (bazen ikisini) sorar. Sorular mesleğe bağlıdır.

| NPC | Konu (ders başlığı no.) | Soru sayısı | Biçim |
| --- | --- | --- | --- |
| Gülçin · Bilet Gişesi | Algoritma (1), değişkenler (3) | 2 | kavram + çıktı tahmini |
| Rıza · Dondurmacı | Veri tipleri (4) | 5 çift | eşleştirme |
| Müseyip · Simitçi | İlk program (2), `input()` ve tip dönüşümü (6) | 2 | doğru satırı seç + boşluk doldur |
| Eylül · Çocuk | Listeler: indeksleme (11) | 2 | çıktı tahmini |
| Duygu · Turist Fotoğrafçı | Metin metotları, `type()` (16) | 2 | çıktı tahmini |
| Ertuğrul · Yaşlı Bakıcı | Listede ekleme/silme/değiştirme (12) | 2 | çıktı tahmini |
| Diyar · Kafe Garsonu | `for` ve `while` (9) | 2 | çıktı tahmini |
| Mircefer · Güvenlik Amiri | `if/elif/else`, mantıksal operatörler (8) | 2 | çıktı tahmini |
| Nazar · Bahçıvan | `break`, `continue`, `pass` (10) | 3 | çıktı tahmini + kavram |
| Zümra · Hediyelik Satıcısı | Operatörler (5), `print` biçimlendirme (7) | 3 | çıktı tahmini |
| Ali · Sokak Sanatçısı | Sözlükler ve `get()` (14), dosyaya yazma, `with` (17) | 3 | çıktı tahmini + boşluk doldur |
| Ertan · Şüpheli Ziyaretçi | `try/except/finally` (13), `eval`/`exit` (15), `import` (17) | 4 | çıktı + kavram + boşluk doldur |

## Nasıl oynanır

- Yanlış cevapta **ipucu** çıkar (cevabı söylemez, düşündürür). Oyuncu tekrar dener.
- Doğru cevapta **açıklama** çıkar (neden doğru olduğunu anlatır), sonra "Sonraki soru".
- Şıkların sırası her açılışta karışır.
- Bütün sorular bilinince NPC ipucunu verir.

## Soru eklemek / değiştirmek

Sorular `data/npc_XX.json` → `minigame_data.questions` içinde:

```json
{
  "question": "Bu kod ekrana ne yazar?",
  "python": "x = 5\nprint(x * 2)",
  "options": ["5", "10", "52", "hata verir"],
  "correct": 1,
  "hint": "Yanlışta gösterilir: düşündürsün, cevabı söylemesin.",
  "explain": "Doğruda gösterilir: neden doğru olduğunu anlatsın.",
  "check": "output"
}
```

- `correct`: doğru şıkkın sırası, **0'dan başlar**.
- Boşluk doldurma: kodda boşluğu `____` (4 alt çizgi) ile göster, `"check": "blank"` ve `"expect": "beklenen çıktı"` yaz.
- Kavram sorusu (kod çalıştırılmaz): `"check": "none"`.

**Değiştirdikten sonra mutlaka çalıştır:**

```powershell
python tools/check_questions.py
```

Bu betik her kodu gerçek Python'da çalıştırır. Doğru şık gerçekten doğru mu, yanlış şıklardan biri yanlışlıkla doğru mu, ipucu ve açıklama boş mu, hepsini kontrol eder. Yanlış bir "doğru cevap" öğrenciye yanlış şey öğretir.
