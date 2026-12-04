extends "res://scenes/zones/zone.gd"

## Bölge 1 — Giriş: bilet gişesi, dondurmacı, hediyelik eşya.
## Tek çıkış: doğudaki kafe yolu.

const CAFE := "res://scenes/zones/zone_cafe.tscn"

const GAPS := [[0, 6, 5], [1, 6, 5]]
const LAYOUT := [
	["dirt", 0, 7, 30, 2],
	["dirt", 9, 4, 12, 9],
	["cobble", 10, 5, 10, 7],
	["bed", 11, 5, 3, 2, "red"],
	["bed", 16, 5, 3, 2, "white"],
	["bed", 11, 10, 3, 2, "blue"],
	["bed", 16, 10, 3, 2, "red"],
	["house", 2, 2, 5, "rust", 3, "orange"],
	["house", 22, 10, 5, "teal", 3, ""],
	["house", 23, 3, 4, "gray", 2, "green"],
	["pond", 2, 11, 7, 5],
	["fenceh", 9, 2, 12],
	["hedge", 9, 3, 12, "dark"],
	["sign", 296, 430, "GİRİŞ"],
	["bush", 100, 380, 0],
	["bush", 620, 455, 1],
	["bush", 860, 350, 0],
	["tree", 60, 90, 0],
	["tree", 900, 110, 3],
	["tree", 630, 500, 4],
]


func _build() -> void:
	build_map(LAYOUT, GAPS)

	add_npc(Vector2(150, 252), "npc_01")
	add_npc(Vector2(815, 255), "npc_02")
	add_npc(Vector2(784, 480), "npc_10")

	add_exit(Vector2(930, 270), Vector2(52, 150), CAFE, Vector2(96, 270), "KAFE  →")
