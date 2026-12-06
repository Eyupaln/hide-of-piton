class_name TitleBackdrop
extends RefCounted

## Ana menünün arkasındaki sakin bir bahçe köşesi (960x540).
## Harita ZoneProps ile kurulur; oyun bölgeleriyle aynı komut dilini kullanır
## (birim komutlar 32 px, piksel komutlar doğrudan piksel).
## Canlı varlık yok: hayvan, çit, ağıl ve tabela yerleştirilmez. Yalnızca çim,
## ağaç, çalı, çiçek, gölet, yol ve aydınlatma kalır; menü yazıları okunsun diye
## orta bölge boş bırakıldı.

const MAP_SIZE := Vector2(960, 540)

const LAYOUT := [
	# --- ana yol: alt kenar boyunca (birim, 448-512 px)
	["dirt", 0, 14, 30, 2],

	# --- gölet (sağ üst): çevresinde çiçekler
	["water", 22, 3, 6, 4],
	["flowers", 650, 160, 5, 16],

	# --- ağaç grupları: köşelere ve kenarlara dağılmış
	["grove", 860, 60, 3],
	["tree", 185, 140, 2],
	["tree", 150, 400, 1],
	["tree", 300, 330, 0],
	["tree", 700, 330, 1],
	["tree", 800, 318, 0],
	["tree", 290, 470, 1],

	# --- çalılar ve kaya
	["bush", 60, 226, 3],
	["bush", 262, 226, 4],
	["bush", 660, 250, 5],
	["rock", 716, 400, 0],

	# --- köşelerde çiçek öbekleri
	["flowers", 60, 470, 6, 22],
	["flowers", 880, 470, 6, 22],

	# --- aydınlatma ve bank (cansız)
	["lamp", 300, 430],
	["lamp", 660, 430],
	["seat", 520, 430],
]


## Verilen üst düğüme (SubViewport içindeki Node2D) haritayı kurar.
static func build_into(parent: Node2D) -> void:
	ZoneProps.build(parent, LAYOUT, MAP_SIZE, [])
