extends "res://scenes/zones/zone.gd"

## Bölge 3 — Sürüngenler: fotoğrafçı, yaşlı bakıcı, güvenlik.
## Doğudaki arka bahçe kapısı 5 doğru ipucuna kadar kilitli.

const CAFE := "res://scenes/zones/zone_cafe.tscn"
const ENTRANCE := "res://scenes/zones/zone_entrance.tscn"
const BACKYARD := "res://scenes/zones/zone_backyard.tscn"

const GAPS := [[0, 6, 5], [1, 6, 5], [2, 5, 5]]
## Tasarım: kuzeyde sürüngen evi, kum zeminli çitli teraryum (bilerek boş:
## oyuncu kayıp pitonu bulduğunu sanmasın) ve kayalık havuz; tabelalar yol
## tarafında. Güneyde çitli penguen göleti ve ağaçlı maymun ağılı, aralarında
## yaşlı bakıcının bankı ve küçük bir koru.
const LAYOUT := [
	["dirt", 0, 7, 30, 2],             # ana yol
	["dirt", 7, 0, 2, 8],              # giriş kapısına çıkan kuzey yolu
	["dirt", 14, 7, 2, 10],            # kafe kapısına inen güney yolu
	["house", 1, 3, 5, "green", 3, ""],  # sürüngen evi
	["flowers", 184, 192, 5, 12],
	["bush", 304, 214, 2],

	# --- teraryum (boş): kum zemin, kaktüs, kaya
	["sand", 10, 3, 6, 3],
	["pen", 9, 2, 8, 4],
	["cactus", 352, 150, 4],
	["cactus", 486, 128, 5],
	["cactus", 470, 176, 4],
	["rock", 400, 176, 0],
	["rock", 420, 118, 0],
	["rock", 508, 166, 0],
	["sign", 416, 220, "SÜRÜNGENLER"],
	["lamp", 284, 220],
	["lamp", 592, 214],

	# --- kayalık havuz (arama noktası güneyinde)
	["water", 19, 3, 6, 3],
	["rock", 598, 120, 0],
	["rock", 812, 112, 0],
	["rock", 826, 176, 0],
	["rock", 640, 204, 0],
	["bush", 610, 92, 3],
	["bush", 840, 140, 1],
	["flowers", 870, 196, 6, 18],
	["grove", 900, 110, 2],

	# --- penguen göleti (güneybatı), çitli
	["pen", 2, 10, 7, 4],
	["water", 3, 11, 4, 2],
	["animal", 250, 380, "penguin", 12.0],
	["animal", 140, 430, "penguin", 14.0],
	["animal", 210, 432, "penguin", 12.0],
	["rock", 268, 430, 0],
	["sign", 176, 314, "PENGUENLER"],
	["lamp", 300, 300],

	# --- bakıcının bankı ve orta koru
	["seat", 318, 448],
	["bin", 298, 450],
	["flowers", 340, 488, 6, 20],
	["grove", 560, 350, 4],
	["flowers", 430, 470, 6, 20],
	["bush", 560, 470, 0],

	# --- maymun ağılı (güneydoğu), içinde ağaç ve kaya
	["pen", 19, 11, 7, 3],
	["tree", 800, 420, 0],
	["rock", 640, 430, 0],
	["animal", 670, 400, "monkey", 18.0],
	["animal", 730, 418, "monkey", 18.0],
	["animal", 780, 395, "monkey", 14.0],
	["sign", 640, 344, "MAYMUNLAR"],
	["lamp", 600, 300],
	["grove", 900, 400, 2],
	["flowers", 890, 480, 6, 20],
]


func _build() -> void:
	build_map(LAYOUT, GAPS)

	add_npc(Vector2(740, 320), "npc_05")    # fotoğrafçı, ağılın önünde
	add_npc(Vector2(352, 420), "npc_06")    # yaşlı bakıcı, gölet yanında
	add_npc(Vector2(560, 238), "npc_08")    # güvenlik, yolda

	add_search_spot(Vector2(700, 206), "kaya_havuzu", "Kaya havuzu")

	add_exit(Vector2(240, 42), Vector2(180, 52), ENTRANCE, Vector2(480, 400), "GİRİŞ  ↑", false, "up")
	add_exit(Vector2(480, 506), Vector2(180, 56), CAFE, Vector2(240, 100), "KAFE  ↓", false, "down")
	add_exit(Vector2(930, 270), Vector2(52, 150), BACKYARD, Vector2(96, 270), "ARKA BAHÇE  →", true)
