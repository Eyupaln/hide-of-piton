extends "res://scenes/zones/zone.gd"

## Bölge 4 — Arka bahçe: bahçıvan, sokak sanatçısı, şüpheli ziyaretçi.
## Sera burada; final tahmini sera kapısına gidip E ile yapılır.

const ANIMALS := "res://scenes/zones/zone_animals.tscn"

const GAPS := [[0, 6, 5]]
## Tasarım: yol doğuda seraya kıvrılır. Kuzeybatıda sebze tarhları, güneyde
## gölet, inek ağılı ve değirmen: çalışan bir bahçe görüntüsü.
const LAYOUT := [
	["dirt", 0, 7, 25, 2],             # ana yol
	["dirt", 21, 6, 5, 3],             # sera önü
	["house", 21, 2, 5, "green", 3, ""],  # sera
	["bed", 2, 3, 4, 2],
	["bed", 7, 3, 4, 2],
	["bed", 2, 5, 4, 1],
	["bed", 7, 5, 4, 1],
	["flowers", 420, 150, 10, 30],
	["grove", 560, 110, 4],
	["bed", 2, 11, 3, 2],
	["bed", 6, 11, 3, 2],
	["water", 12, 11, 5, 3],
	["animal", 470, 400, "duck", 18.0],
	["pen", 19, 11, 6, 3],
	["animal", 660, 410, "lion", 20.0],
	["animal", 740, 420, "lion", 16.0],
	["sign", 760, 335, "ASLANLAR"],
	["lamp", 330, 300],
	["lamp", 560, 300],
	["animal", 250, 320, "cat", 40.0],
	["windmill", 870, 480],
	["flowers", 300, 480, 8, 30],
	["sign", 660, 300, "SERA"],
]


func _build() -> void:
	build_map(LAYOUT, GAPS)

	add_npc(Vector2(210, 318), "npc_09")    # bahçıvan, tarhların yanında
	add_npc(Vector2(380, 318), "npc_11")    # sokak sanatçısı
	add_npc(Vector2(600, 318), "npc_12")    # şüpheli ziyaretçi

	add_search_spot(Vector2(752, 212), "sera", "Sera")

	add_exit(Vector2(30, 270), Vector2(52, 150), ANIMALS, Vector2(864, 270), "←  SÜRÜNGENLER", false, true)
