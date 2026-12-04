extends "res://scenes/zones/zone.gd"

## Bölge 1 — Giriş: bilet gişesi, hediyelik eşya, gölet.
## Tek çıkış: doğudaki kafe yolu.

const CAFE := "res://scenes/zones/zone_cafe.tscn"

const GAPS := [[0, 6, 5], [1, 6, 5]]
## Tasarım: yolun kuzeyinde iki dükkân (gişe, hediyelik) ve aralarında koru;
## güneyde ortada dondurma meydanı, solda ördek göleti, sağda çiftlik ağılı.
const LAYOUT := [
	["dirt", 0, 7, 30, 2],             # ana yol
	["dirt", 11, 9, 8, 3],             # dondurma meydanı
	["house", 2, 3, 5, "rust", 3, ""],  # bilet gişesi
	["house", 22, 3, 5, "purple", 3, ""],  # hediyelik eşya
	["dirt", 11, 4, 8, 3],             # fıskiyeli meydan
	["fountain", 480, 196],
	["lamp", 360, 150],
	["lamp", 600, 150],
	["seat", 400, 214],
	["seat", 560, 214, true],
	["bin", 330, 214],
	["grove", 300, 110, 3],
	["grove", 660, 110, 3],
	["flowers", 290, 190, 8, 20],
	["flowers", 670, 190, 8, 20],
	["dirt", 14, 12, 2, 5],            # otoparka inen yol
	["arch", 480, 500, "HAYVANAT BAHÇESİ"],
	["lamp", 420, 300],
	["lamp", 540, 300],
	["stall", 480, 330],
	["seat", 380, 400],
	["seat", 580, 400, true],
	["flowers", 360, 440, 7, 16],
	["flowers", 600, 440, 7, 16],
	["water", 2, 11, 6, 3],            # ördek göleti
	["bush", 60, 352, 2],
	["bush", 262, 470, 3],
	["flowers", 160, 500, 9, 40],
	["pen", 21, 10, 6, 4],             # çiftlik ağılı
	["animal", 730, 420, "giraffe", 20.0],
	["animal", 820, 430, "giraffe", 16.0],
	["animal", 120, 395, "duck", 18.0],
	["animal", 200, 420, "duck", 18.0],
	["sign", 70, 320, "GİRİŞ"],
	["sign", 900, 330, "ZÜRAFALAR"],
	["lamp", 250, 220],
	["lamp", 710, 220],
]


func _build() -> void:
	build_map(LAYOUT, GAPS)

	add_npc(Vector2(150, 246), "npc_01")    # gişenin önünde
	add_npc(Vector2(480, 356), "npc_02")    # dondurma tezgâhı
	add_npc(Vector2(790, 246), "npc_10")    # hediyelik dükkânının önünde

	add_exit(Vector2(930, 270), Vector2(52, 150), CAFE, Vector2(96, 270), "KAFE  →")
