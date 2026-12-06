# Sera iç mekânı ve final: görsel promptları

Karar (kullanıcı, 2026-12-05): Arka bahçedeki sera artık bir arama noktası değil, içine girilen bir oda olacak (Stardew Valley'deki ev içi gibi). Seranın ilerisinde düz bir koridor olacak ve koridorun sonunda Zeytin bulunacak; oyun orada bitecek.

Sahne akışı: doğru sera tahmini odaya geçirir; odanın üst-orta kapısı düz koridora açılır; oyuncu koridorun sonunda Zeytin'e yaklaşarak E'ye basar. Görseller `art/ai_in/` altından opsiyonel yüklenir; dosyalar henüz yoksa oyun prosedürel oda/koridor zemini ve mevcut piton sprite'ını kullanır.

## Boyut

- Oda ve koridor arka planlarının ikisi de **960x540** olmalı; mevcut bölge boyutuyla eşleşir.
- Oyuncunun geçtiği kapı ve koridor yollarını görseldeki saksı, masa veya başka nesnelerle kapatma.
- Oda girişini alt-ortada, koridor kapısını üst-ortada göster.
- Koridor görseli yataydır: giriş solda, Zeytin için bitiş/alcove sağ uçta olmalı.

## Görsel 1: Sera iç mekânı (oda)

Önerilen görünüm: üstten 3/4 açılı, sıcak ışıklı bir sera odası. Giriş alt-ortada; düz koridora açılan kapı üst-ortada.

> Interior background for a small greenhouse room in 2D pixel-art style, three-quarter top-down view, warm sunlight through glass panels, wooden floor, potted plants and hanging vines arranged along the walls, a wooden workbench and watering cans away from the walking path, warm amber and green palette, cozy but slightly mysterious mood. Leave a wide clear walkable path through the center, a player entrance centered on the bottom edge, and a second open doorway centered on the top edge leading to a corridor. No characters, no text, no border. Compose for a 960x540 game background.

## Görsel 2: Koridor (seranın ilerisi)

Oda kapısından devam eden düz ve dar bir koridor. Zeytin ayrı sprite olarak ekleneceği için koridor görselinde karakter olmasın; sağ uçta piton sprite'ı için boş alan bırak.

> Background for a long straight narrow corridor inside a greenhouse in 2D pixel-art style, three-quarter top-down view, plain wooden or stone floor, a few warm wall lamps, plants and small crates kept against the sides, dim warm light toward the far end. The corridor runs horizontally from a clear entrance at the left edge to a small open alcove at the far right; leave the alcove floor empty for a separate character sprite. No characters, no text, no border. Compose for a 960x540 game background.

## Görsel 3: Uyuyan Zeytin (piton, final sprite'ı)

Tek kare, yatay olarak uzanmış ve uyuyor. Bu sprite `animal_python` yürüme şeridinin yerine geçmez; final koridor sahnesine tek bir öğe olarak eklenir. Şeffaf PNG arka planı kullan; düz renk arka planı oyun içinde otomatik kaldırılmaz.

> Single sleeping olive-yellow python sprite with dark brown saddle blotches, lying horizontally in a loose coil on a small warm stone, eyes closed, head resting on its coils, relaxed and peaceful, three-quarter top-down pixel-art view, thick dark brown outline, soft natural colors. Isolated character only on a fully transparent background, no cast shadow beyond the sprite, no text, no border. One pose only, not a sprite sheet.

## Dosya adlandırma

Dosyaları `art/ai_in/` klasörüne şu adlarla koy:

- `sera_room.png` (oda)
- `sera_corridor.png` (koridor)
- `python_sleep.png` (uyuyan Zeytin, tek kare, şeffaf arka plan; önerilen tuval 256x128)

## Dikkat

- Kod arka planları 960x540 boyutunda, piton sprite'ını ise en fazla 96 oyun pikseli olacak şekilde ölçekler.
- Uyuyan piton tek kare olduğu için `animal.gd`'nin yürüme döngüsü bunu kullanmaz; `python_sleep.png` ayrı final sahne öğesi olarak yüklenir.
