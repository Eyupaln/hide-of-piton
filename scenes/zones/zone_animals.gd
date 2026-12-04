extends "res://scenes/zones/zone.gd"

## Bölge 3 — Sürüngenler: fotoğrafçı, yaşlı bakıcı, güvenlik.
## Doğudaki arka bahçe kapısı 5 doğru ipucuna kadar kilitli.

const CAFE := "res://scenes/zones/zone_cafe.tscn"
const BACKYARD := "res://scenes/zones/zone_backyard.tscn"

const GAPS := [[0, 6, 5], [1, 6, 5]]
## Tasarım: kuzeyde sürüngen evi, kum zeminli çitli teraryum ve kayalık havuz;
## güneyde kaplumbağa göleti ve keçi ağılı (fotoğrafçının baktığı yer).
const LAYOUT := [
	["dirt", 0, 7, 30, 2],             # ana yol
	["house", 1, 3, 5, "green", 3, ""],  # sürüngen evi
	["sand", 10, 3, 6, 3],             # teraryum zemini
	["pen", 9, 2, 8, 4],               # teraryum çiti
	["cactus", 360, 150, 4],
	["cactus", 470, 130, 5],
	["rock", 410, 175, 0],
	["animal", 440, 168, "python", 0.0],   # teraryumdaki piton (kayıp Zeytin değil)
	["rock", 500, 170, 0],
	["water", 19, 3, 6, 3],            # kaya havuzu
	["rock", 600, 120, 0],
	["rock", 812, 112, 0],
	["rock", 830, 180, 0],
	["flowers", 560, 200, 8, 20],
	["water", 3, 11, 5, 3],            # kaplumbağa göleti
	["animal", 150, 395, "duck", 18.0],
	["animal", 120, 470, "penguin", 16.0],
	["animal", 200, 475, "penguin", 16.0],
	["animal", 250, 465, "penguin", 12.0],
	["sign", 330, 360, "PENGUENLER"],
	["seat", 300, 430],
	["flowers", 120, 490, 9, 40],
	["pen", 19, 11, 7, 3],             # keçi ağılı
	["animal", 670, 410, "monkey", 18.0],
	["animal", 740, 420, "monkey", 18.0],
	["animal", 790, 405, "monkey", 14.0],
	["sign", 860, 330, "MAYMUNLAR"],
	["lamp", 290, 300],
	["lamp", 600, 300],
	["bin", 320, 440],
	["lamp", 300, 218],
	["grove", 500, 440, 4],
	["flowers", 880, 300, 6, 18],
	["sign", 420, 330, "SÜRÜNGENLER"],
]


func _build() -> void:
	build_map(LAYOUT, GAPS)

	add_npc(Vector2(740, 320), "npc_05")    # fotoğrafçı, ağılın önünde
	add_npc(Vector2(352, 420), "npc_06")    # yaşlı bakıcı, gölet yanında
	add_npc(Vector2(560, 238), "npc_08")    # güvenlik, yolda

	add_search_spot(Vector2(700, 206), "kaya_havuzu", "Kaya havuzu")

	add_exit(Vector2(30, 270), Vector2(52, 150), CAFE, Vector2(864, 270), "←  KAFE", false, true)
	add_exit(Vector2(930, 270), Vector2(52, 150), BACKYARD, Vector2(96, 270), "ARKA BAHÇE  →", true)
