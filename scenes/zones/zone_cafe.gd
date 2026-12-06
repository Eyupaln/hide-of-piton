extends "res://scenes/zones/zone.gd"

## Bölge 2 — Kafe: simitçi, çocuk, garson.
## Batı giriş, kuzey kısa yoluyla sürüngenler.

const ENTRANCE := "res://scenes/zones/zone_entrance.tscn"
const ANIMALS := "res://scenes/zones/zone_animals.tscn"

const GAPS := [[0, 6, 5], [1, 6, 5], [2, 5, 5]]
## Tasarım: kuzeyde ortada kafe binası, iki yanında küçük evler; kafenin
## doğusunda çöp kutulu "kafe arkası" köşesi. Güneyde çitle (çalı) çevrili
## masalı teras; terasın altında küçük süs havuzu. Solda simit tezgâhı ve
## önünde banklı dinlenme köşesi, sağda ağaçlık.
const LAYOUT := [
	["dirt", 0, 7, 30, 2],             # ana yol
	["dirt", 7, 0, 2, 8],              # kuzey kapısına çıkan kestirme
	["cobble", 9, 9, 13, 3],           # teras
	["house", 12, 3, 6, "cream", 3, ""],  # kafe
	["house", 1, 3, 5, "green", 3, ""],
	["house", 24, 3, 5, "teal", 3, ""],

	# --- kafe önü: tabela, çiçekler, lambalar
	["sign", 330, 216, "KAFE"],
	["flowers", 340, 176, 7, 18],
	["flowers", 620, 190, 6, 16],
	["lamp", 316, 218],
	["lamp", 730, 218],
	["flowers", 312, 196, 4, 10],

	# --- kafe arkası (arama noktası): çöp kutuları, kaya, çalı
	["bin", 636, 150],
	["bin", 652, 154],
	["rock", 740, 120, 0],
	["flowers", 700, 96, 5, 16],

	# --- teras: masalar, köşelerde lamba, güneyinde çalı çit
	["table", 12, 10, 0.7],
	["table", 19, 10, 0.7],
	["lamp", 278, 300],
	["lamp", 714, 300],
	["animal", 560, 300, "cat", 30.0],

	# --- simit tezgâhı ve sandalyeli dinlenme köşesi (güneybatı)
	["stall", 150, 330],
	["sign", 66, 330, "SİMİT"],
	["bin", 90, 422],
	["flowers", 152, 470, 8, 34],
	["animal", 160, 452, "cat", 30.0],

	# --- terasın altında çiçek bahçesi: bank, çöp kutusu, iki ağaç
	["flowers", 400, 452, 8, 30],
	["flowers", 560, 452, 8, 30],
	["seat", 470, 432, false, 0.7],
	["bin", 492, 434],

	# --- güneydoğu: süs havuzu ve ağaçlık
	["water", 24, 11, 4, 3],
	["animal", 800, 390, "duck", 14.0],
	["animal", 860, 410, "duck", 14.0],
	["seat", 740, 420, false, 0.7],
	["bin", 720, 422],
	["flowers", 820, 476, 8, 30],
	["animal", 700, 470, "bird", 16.0],
]


func _build() -> void:
	build_map(LAYOUT, GAPS)

	add_npc(Vector2(150, 354), "npc_03")    # simit tezgâhı
	add_npc(Vector2(700, 390), "npc_04")    # terasın kenarında
	add_npc(Vector2(420, 300), "npc_07")    # garson, teras girişi

	add_search_spot(Vector2(690, 140), "kafe_arkasi", "Kafe arkası")

	add_exit(Vector2(30, 270), Vector2(52, 150), ENTRANCE, Vector2(864, 270), "←  GİRİŞ", false, "left")
	add_exit(Vector2(240, 42), Vector2(180, 52), ANIMALS, Vector2(480, 450), "SÜRÜNGENLER  ↑", false, "up")
