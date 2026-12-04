extends "res://scenes/zones/zone.gd"

## Bölge 4 — Arka bahçe: bahçıvan, sokak sanatçısı, şüpheli ziyaretçi.
## Sera burada; final tahmini sera kapısına gidip E ile yapılır.

const ANIMALS := "res://scenes/zones/zone_animals.tscn"

const GAPS := [[0, 6, 5]]
const LAYOUT := [
	["dirt", 0, 7, 25, 2],
	["dirt", 22, 5, 3, 4],
	["house", 18, 1, 10, "teal", 4, ""],
	["bed", 2, 2, 4, 3, "red"],
	["bed", 7, 2, 4, 3, "white"],
	["bed", 2, 11, 4, 3, "blue"],
	["bed", 7, 11, 4, 3, "red"],
	["pool", 12, 11, 5, 4],
	["hedge", 12, 2, 5, "light"],
	["hedge", 12, 3, 5, "dark"],
	["barrel", 620, 300, 0],
	["barrel", 650, 305, 1],
	["sign", 620, 300, "SERA"],
	["bush", 340, 320, 0],
	["bush", 860, 380, 1],
	["tree", 900, 470, 3],
	["tree", 640, 500, 5],
]


func _build() -> void:
	build_map(LAYOUT, GAPS)

	add_npc(Vector2(210, 328), "npc_09")
	add_npc(Vector2(400, 330), "npc_11")
	add_npc(Vector2(680, 345), "npc_12")

	add_search_spot(Vector2(752, 212), "sera", "Sera")

	add_exit(Vector2(30, 270), Vector2(52, 150), ANIMALS, Vector2(864, 270), "←  SÜRÜNGENLER", false, true)
