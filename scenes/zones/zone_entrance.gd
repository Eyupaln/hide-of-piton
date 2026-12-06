extends "res://scenes/zones/zone.gd"

## Bölge 1 — Giriş: bilet gişesi, hediyelik eşya, gölet.
## Kafe doğuda, sürüngenler kısa yolu güneyde.

const CAFE := "res://scenes/zones/zone_cafe.tscn"
const ANIMALS := "res://scenes/zones/zone_animals.tscn"

const GAPS := [[0, 6, 5], [1, 6, 5]]
## Tasarım: kavşak düzeni. Yolun kuzeyinde iki dükkân (gişe, hediyelik) ve
## ortada fıskiyeli meydan; güneyde dondurma meydanından kemer kapıya inen
## yol. Solda ördek göleti, sağda zürafa ağılı. Lambalar kavşağın dört
## köşesinde ve kapının iki yanında; her bankın yanında bir çöp kutusu.
const LAYOUT := [
	["dirt", 0, 7, 30, 2],             # ana yol
	["dirt", 11, 9, 8, 3],             # dondurma meydanı
	["dirt", 11, 4, 8, 3],             # fıskiyeli meydan
	["dirt", 14, 12, 2, 5],            # kemer kapıya inen yol
	["house", 2, 3, 5, "rust", 3, ""],  # bilet gişesi
	["house", 22, 3, 5, "purple", 3, ""],  # hediyelik eşya

	# --- fıskiyeli meydan: ortada fıskiye, iki yanda bank + çöp kutusu
	["fountain", 480, 180],
	["seat", 418, 200],
	["bin", 398, 202],
	["seat", 542, 200, true],
	["bin", 562, 202],
	["lamp", 366, 146],
	["lamp", 594, 146],
	["grove", 300, 104, 3],            # meydanı çerçeveleyen korular
	["grove", 662, 104, 3],
	["flowers", 300, 176, 7, 18],      # dükkânlarla meydan arası çiçeklik
	["flowers", 660, 176, 7, 18],
	["bush", 262, 206, 1],             # gişenin yanında çalı
	["bush", 696, 206, 2],             # hediyelikçinin yanında çalı

	# --- kavşağın köşelerindeki lambalar
	["lamp", 340, 220],
	["lamp", 620, 220],
	["lamp", 312, 302],
	["lamp", 648, 302],

	# --- dondurma meydanı ve kemer kapı
	["stall", 480, 330],
	["seat", 380, 404],
	["bin", 360, 406],
	["seat", 580, 404, true],
	["bin", 600, 406],
	["flowers", 392, 446, 7, 16],
	["flowers", 568, 446, 7, 16],
	["lamp", 394, 490],
	["lamp", 566, 490],
	["arch", 480, 500, "HAYVANAT BAHÇESİ"],

	# --- ördek göleti (güneybatı)
	["water", 2, 11, 6, 3],
	["animal", 120, 395, "duck", 18.0],
	["animal", 200, 420, "duck", 18.0],
	["sign", 64, 318, "GİRİŞ"],
	["seat", 288, 380, true],          # gölete bakan bank
	["bin", 290, 404],
	["bush", 44, 360, 2],
	["bush", 276, 460, 3],
	["flowers", 160, 474, 9, 36],
	["tree", 316, 476, 1],

	# --- zürafa ağılı (güneydoğu), tabelası yol tarafında
	["pen", 21, 10, 6, 4],
	["animal", 730, 400, "giraffe", 20.0],
	["animal", 812, 416, "giraffe", 16.0],
	["sign", 768, 314, "ZÜRAFALAR"],
	["tree", 840, 370, 0],             # ağılın içinde gölge ağacı
	["grove", 912, 372, 2],
	["flowers", 900, 460, 6, 18],
	["bush", 640, 470, 4],
	["flowers", 650, 330, 4, 10],
]


func _build() -> void:
	build_map(LAYOUT, GAPS)

	add_npc(Vector2(150, 246), "npc_01")    # gişenin önünde
	add_npc(Vector2(480, 356), "npc_02")    # dondurma tezgâhı
	add_npc(Vector2(790, 246), "npc_10")    # hediyelik dükkânının önünde

	add_exit(Vector2(930, 270), Vector2(52, 150), CAFE, Vector2(96, 270), "KAFE  →")
	add_exit(Vector2(480, 506), Vector2(180, 56), ANIMALS, Vector2(240, 100), "SÜRÜNGENLER  ↓", false, "down")
