# Hayvan görselleri: analiz ve üretim promptları

Bu not, görselleri tarayıcıdaki bir üretim aracıyla hazırlayıp `art/ai_in/` içine koymak içindir. API anahtarı gerekmez.

## Kullanılan türler

Mevcut harita kodundaki `animal` yerleşimleri:

| Tür (`kind`) | Bölge | Not |
| --- | --- | --- |
| `giraffe` | Giriş | Zürafa ağılı |
| `cat`, `duck`, `bird` | Kafe | Kedi, gölet ördekleri, kuş |
| `penguin`, `monkey` | Sürüngenler | Penguen göleti ve maymun ağılı |
| `cat`, `duck`, `lion` | Arka bahçe | Kedi, ördek göleti, aslan ağılı |

Bu yedi tür oyunda kullanılıyor ve kalite iyileştirmesi için öncelikli. Mevcut `art/sunny/animal_<kind>.png` dosyaları var; sorun eksik dosya değil, görsellerin yenilenmesi.

`python` (Zeytin) kod ve asset olarak mevcut olsa da şu an hiçbir bölgeye yerleştirilmiyor. Finalde görünmesi istenirse ayrıca sahneye eklenmeli; o zamana kadar isteğe bağlı. `chicken`, `cow`, `pig` ve `sheep` de mevcut haritalarda kullanılmıyor.

## Kare ve dosya biçimi

`scenes/zones/animal.gd`, `art/sunny/animal_<kind>.png` dosyasını yatay dört eşit kareye böler. Üretim girdileri tek kare olarak verilecek; birleştirme betiği daha sonra yazılacak.

- Her tür için dört ayrı kare: `f0`, `f1`, `f2`, `f3`.
- Kare başına hedef 32×32 piksel; zürafa gibi uzun türlerde 32×48 kullanılabilir.
- Dört karede aynı karakter boyutu, renkler, kamera açısı ve ayak tabanı hizası korunmalı.
- Hayvanlar sağa bakmalı; oyun sola giderken sprite'ı kendisi çevirir.
- Arka plan tercihen şeffaf olsun. Şeffaflık üretilemiyorsa düz saf magenta (`#FF00FF`) kullanılsın; beyaz arka plan penguenin karnıyla karışır. Gölge, zemin çizgisi ve başka nesne olmasın.
- Model tam piksel boyutunu tutturamıyorsa kareyi kırpmadan kare tuvale ortala; küçültme birleştirme aşamasında nearest-neighbor ile yapılabilir.

## Ortak prompt

Her kare üretiminde aşağıdaki metni, tür tanımı ve kare pozu ile birlikte kullan. Araç referans görsel destekliyorsa ilk kareyi sonraki karelere referans olarak ekle.

> Create ONE isolated 2D pixel-art game sprite frame of the described animal. Side view, facing RIGHT, full body visible, centered on a square canvas, consistent scale and exact same foot baseline as the reference frame. Crisp square pixels, limited cohesive palette, thick dark-brown outline, soft flat shading, cute cozy zoo-game style. No perspective change, no cropping, no text, no UI, no border, no ground shadow. Transparent background; if transparency is unavailable, use a perfectly solid pure magenta background (#FF00FF), with no gradients or shadows. This is one frame from a four-frame walk cycle; preserve the character design exactly from the reference.

## Kare pozları

Her tür için dört kareyi ayrı ayrı üret ve sadece son cümledeki pozu değiştir:

- `f0`: near-side front leg forward, far-side rear leg forward.
- `f1`: legs pass beneath the body, mid-stride.
- `f2`: opposite stride from f0; opposite legs forward.
- `f3`: legs pass beneath the body, opposite transition from f1.

Uçan/kanat çırpan kuş için aynı kare sırası ayak adımı yerine kanatların aşağıda, ortada, yukarıda ve ortada olduğu dört aşama olsun.

## Tür tanımları

Ortak prompta her kare için ilgili tanımı ekle:

- **giraffe:** A small friendly young giraffe, warm golden-yellow coat with a few large clean brown patches, short ossicones, long upright neck, four slim legs.
- **cat:** A small orange tabby cat, a few dark readable stripes, cream muzzle, upright curved tail, four short legs.
- **duck:** A small round yellow duck, simple orange bill and webbed feet, short wings.
- **bird:** A tiny blue songbird, rounded body, small orange beak and feet, short wings.
- **penguin:** A chubby penguin with a black back, clearly separate white belly, small orange beak and feet, short flippers.
- **monkey:** A small warm-brown monkey with a light tan face and belly, rounded ears, long curled tail, four limbs.
- **lion:** A young golden lion cub with a small darker mane, rounded ears, tufted tail and four paws.
- **python (isteğe bağlı):** A friendly olive-yellow python with dark-brown saddle blotches, long smoothly curved body, raised head and calm sleepy expression. Use a wider frame (for example 48×32); keep the body fully inside the frame.

## Girdi adları

Her tür için ayrı PNG kareleri şu adlarla kaydet:

```text
art/ai_in/cat_f0.png       art/ai_in/cat_f1.png       art/ai_in/cat_f2.png       art/ai_in/cat_f3.png
art/ai_in/duck_f0.png      art/ai_in/duck_f1.png      art/ai_in/duck_f2.png      art/ai_in/duck_f3.png
art/ai_in/bird_f0.png      art/ai_in/bird_f1.png      art/ai_in/bird_f2.png      art/ai_in/bird_f3.png
art/ai_in/giraffe_f0.png   art/ai_in/giraffe_f1.png   art/ai_in/giraffe_f2.png   art/ai_in/giraffe_f3.png
art/ai_in/penguin_f0.png   art/ai_in/penguin_f1.png   art/ai_in/penguin_f2.png   art/ai_in/penguin_f3.png
art/ai_in/monkey_f0.png    art/ai_in/monkey_f1.png    art/ai_in/monkey_f2.png    art/ai_in/monkey_f3.png
art/ai_in/lion_f0.png      art/ai_in/lion_f1.png      art/ai_in/lion_f2.png      art/ai_in/lion_f3.png
```

`art/ai_in/` klasörü şu an yok; ilk görseller hazırlanırken oluşturulabilir. Kareler geldikten sonra arka planı temizleme, boyutları eşleme ve `art/sunny/animal_<kind>.png` şeritlerini üretme adımı ayrıca doğrulanmalı.
