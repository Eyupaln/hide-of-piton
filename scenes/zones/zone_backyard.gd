extends "res://scenes/zones/zone.gd"

## Bölge 4 — Arka bahçe: bahçıvan, sokak sanatçısı, şüpheli ziyaretçi.
## Sera burada; final tahmini sera kapısına gidip E ile yapılır.

const ANIMALS := "res://scenes/zones/zone_animals.tscn"

const GAPS := [[0, 6, 5]]
## Tasarım: yol doğuda seraya kıvrılır; seranın önü küçük meydan, tabelası
## yanında. Kuzeybatıda çitli sebze bahçesi ve rüzgâr gülü; güneyde küçük
## tarhlar, banklı ördek göleti ve kayalı aslan ağılı: çalışan bir bahçe.
const LAYOUT := [
	["dirt", 0, 7, 25, 2],             # ana yol
	["dirt", 21, 6, 5, 3],             # sera önü
	["house", 21, 2, 5, "green", 3, ""],  # sera
	["sign", 620, 214, "SERA"],
	["flowers", 870, 214, 6, 16],
	["bush", 900, 250, 2],
	["bush", 880, 300, 5],
	["lamp", 650, 300],
	["lamp", 846, 300],

	# --- kuzeybatı sebze bahçesi: tarhlar, alt kenarında çit, rüzgâr gülü
	["bed", 2, 3, 4, 2],
	["bed", 7, 3, 4, 2],
	["bed", 2, 5, 4, 1],
	["bed", 7, 5, 4, 1],
	["fenceh", 1, 6, 5],
	["fenceh", 7, 6, 5],
	["windmill", 448, 190],
	["flowers", 520, 150, 8, 26],
	["grove", 560, 100, 3],
	["bush", 40, 140, 3],
	["animal", 300, 150, "cat", 30.0],

	# --- güneybatı küçük tarhlar
	["bed", 2, 11, 3, 2],
	["bed", 6, 11, 3, 2],
	["flowers", 120, 460, 8, 30],
	["tree", 290, 470, 1],

	# --- ördek göleti, banklı
	["water", 12, 11, 5, 3],
	["animal", 470, 400, "duck", 18.0],
	["animal", 430, 420, "duck", 14.0],
	["seat", 350, 400],
	["bin", 330, 402],
	["lamp", 330, 300],
	["flowers", 466, 478, 8, 30],
	["bush", 568, 470, 4],

	# --- aslan ağılı (güneydoğu), içinde kaya ve ağaç
	["pen", 19, 11, 6, 3],
	["rock", 760, 420, 0],
	["rock", 772, 428, 0],
	["tree", 640, 420, 2],
	["animal", 690, 400, "lion", 20.0],
	["animal", 750, 390, "lion", 16.0],
	["sign", 704, 340, "ASLANLAR"],
	["grove", 880, 390, 3],
	["flowers", 880, 480, 6, 20],
]


func _build() -> void:
	build_map(LAYOUT, GAPS)

	add_npc(Vector2(210, 318), "npc_09")    # bahçıvan, tarhların yanında
	add_npc(Vector2(380, 318), "npc_11")    # sokak sanatçısı
	add_npc(Vector2(600, 318), "npc_12")    # şüpheli ziyaretçi

	add_search_spot(Vector2(752, 212), "sera", "Sera")

	add_exit(Vector2(30, 270), Vector2(52, 150), ANIMALS, Vector2(864, 270), "←  SÜRÜNGENLER", false, "left")
