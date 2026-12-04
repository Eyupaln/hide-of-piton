extends "res://scenes/zones/zone.gd"

## Bölge 3 — Sürüngenler: fotoğrafçı, yaşlı bakıcı, güvenlik.
## Doğudaki arka bahçe kapısı 5 doğru ipucuna kadar kilitli.

const CAFE := "res://scenes/zones/zone_cafe.tscn"
const BACKYARD := "res://scenes/zones/zone_backyard.tscn"

const GAPS := [[0, 6, 5], [1, 6, 5]]
const LAYOUT := [
	["dirt", 0, 7, 30, 2],
	["sand", 4, 3, 8, 3],
	["fenceh", 3, 2, 10],
	["fenceh", 3, 6, 10],
	["fencev", 3, 3, 3],
	["fencev", 12, 3, 3],
	["cactus", 200, 150, 0],
	["cactus", 330, 170, 0],
	["rock", 260, 130, 0],
	["rock", 300, 175, 1],
	["rock", 150, 170, 2],
	["house", 15, 2, 5, "green", 3, ""],
	["pond", 23, 2, 6, 5],
	["rock", 720, 230, 1],
	["rock", 860, 150, 2],
	["tent", 8, 11, "green"],
	["bed", 16, 11, 4, 3, "red"],
	["sign", 420, 440, "SÜRÜNGENLER"],
	["bush", 120, 400, 0],
	["bush", 900, 420, 1],
	["tree", 60, 480, 0],
	["tree", 910, 490, 4],
]


func _build() -> void:
	build_map(LAYOUT, GAPS)

	add_npc(Vector2(740, 372), "npc_05")
	add_npc(Vector2(352, 430), "npc_06")
	add_npc(Vector2(560, 238), "npc_08")

	add_search_spot(Vector2(700, 150), "kaya_havuzu", "Kaya havuzu")

	add_exit(Vector2(30, 270), Vector2(52, 150), CAFE, Vector2(864, 270), "←  KAFE", false, true)
	add_exit(Vector2(930, 270), Vector2(52, 150), BACKYARD, Vector2(96, 270), "ARKA BAHÇE  →", true)
