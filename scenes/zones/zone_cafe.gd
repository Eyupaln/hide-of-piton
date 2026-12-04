extends "res://scenes/zones/zone.gd"

## Bölge 2 — Kafe: simitçi, çocuk, garson.
## Batı giriş, doğu sürüngenler.

const ENTRANCE := "res://scenes/zones/zone_entrance.tscn"
const ANIMALS := "res://scenes/zones/zone_animals.tscn"

const GAPS := [[0, 6, 5], [1, 6, 5]]
## Tasarım: kuzeyde ortada kafe binası, iki yanında küçük evler; kafenin
## doğusunda "kafe arkası" köşesi. Güneyde masalı teras, solda simit tezgâhı.
const LAYOUT := [
	["dirt", 0, 7, 30, 2],             # ana yol
	["cobble", 9, 9, 13, 3],           # teras
	["house", 12, 3, 6, "cream", 3, ""],  # kafe
	["house", 1, 3, 5, "green", 3, ""],
	["house", 24, 3, 5, "teal", 3, ""],
	["flowers", 340, 200, 8, 22],
	["flowers", 620, 200, 8, 22],
	["rock", 650, 110, 0],
	["bush", 630, 150, 4],
	["flowers", 690, 90, 6, 18],
	["table", 10, 10],
	["table", 14, 10],
	["table", 18, 10],
	["stall", 150, 330],
	["seat", 230, 410],
	["bed", 2, 12, 4, 2],
	["flowers", 820, 380, 10, 34],
	["grove", 830, 440, 4],
	["flowers", 470, 470, 12, 50],
	["animal", 300, 470, "cat", 40.0],
	["animal", 560, 300, "cat", 30.0],
	["lamp", 270, 300],
	["lamp", 690, 300],
	["bin", 250, 400],
	["lamp", 250, 218],
	["lamp", 730, 218],
	["animal", 620, 480, "bird", 16.0],
	["sign", 90, 320, "KAFE"],
]


func _build() -> void:
	build_map(LAYOUT, GAPS)

	add_npc(Vector2(150, 354), "npc_03")    # simit tezgâhı
	add_npc(Vector2(700, 390), "npc_04")    # terasın kenarında
	add_npc(Vector2(420, 300), "npc_07")    # garson, teras girişi

	add_search_spot(Vector2(690, 140), "kafe_arkasi", "Kafe arkası")

	add_exit(Vector2(30, 270), Vector2(52, 150), ENTRANCE, Vector2(864, 270), "←  GİRİŞ", false, true)
	add_exit(Vector2(930, 270), Vector2(52, 150), ANIMALS, Vector2(96, 270), "SÜRÜNGENLER  →")
