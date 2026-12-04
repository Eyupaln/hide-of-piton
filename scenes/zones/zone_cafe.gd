extends "res://scenes/zones/zone.gd"

## Bölge 2 — Kafe: simitçi, çocuk, garson.
## Batı giriş, doğu sürüngenler.

const ENTRANCE := "res://scenes/zones/zone_entrance.tscn"
const ANIMALS := "res://scenes/zones/zone_animals.tscn"

const GAPS := [[0, 6, 5], [1, 6, 5]]
const LAYOUT := [
	["dirt", 0, 7, 30, 2],
	["cobble", 4, 9, 22, 5],
	["house", 10, 2, 10, "rust", 3, "orange"],
	["house", 2, 3, 4, "green", 2, "green"],
	["house", 25, 3, 3, "teal", 2, "orange"],
	["hedge", 10, 1, 10, "dark"],
	["table", 6, 11],
	["table", 14, 11],
	["table", 22, 11],
	["bed", 2, 10, 2, 3, "red"],
	["bed", 26, 10, 2, 3, "white"],
	["bush", 150, 300, 0],
	["bush", 880, 300, 1],
	["bush", 130, 470, 0],
	["tree", 45, 150, 1],
	["tree", 915, 150, 3],
	["sign", 60, 300, "KAFE"],
]


func _build() -> void:
	build_map(LAYOUT, GAPS)

	add_npc(Vector2(352, 392), "npc_03")
	add_npc(Vector2(610, 392), "npc_04")
	add_npc(Vector2(800, 330), "npc_07")

	add_search_spot(Vector2(690, 120), "kafe_arkasi", "Kafe arkası")

	add_exit(Vector2(30, 270), Vector2(52, 150), ENTRANCE, Vector2(864, 270), "←  GİRİŞ", false, true)
	add_exit(Vector2(930, 270), Vector2(52, 150), ANIMALS, Vector2(96, 270), "SÜRÜNGENLER  →")
