class_name ZoneProps
extends RefCounted

## Bölge haritalarını Kenney "Roguelike/RPG" (CC0) karolarıyla kuran yardımcılar.
##
## Her bölge bir `LAYOUT` listesi verir; her satır bir komuttur, ör.
##   ["dirt", cx, cy, w, h]        toprak yol (kenarları çimle yumuşar)
##   ["house", cx, cy, w, "rust", çatı_satırı, "orange"|"green"|""]
## Karolar gerçek boyutunda (16 px, büyütme yok) çizilir; karakterlerle aynı piksel ölçeği.
## LAYOUT koordinatları 32 px'lik "düzen birimi" cinsindendir (harita 30x17 birim);
## her birim 2x2 karoya açılır. Ağaç/çalı gibi nesnelerin konumları piksel cinsindendir.
## Görsel yoksa düz yeşil zemine geri düşer, oyun yine açılır.

const SHEET_PATH := "res://art/tiles/roguelike_sheet.png"
const CELL := 16.0          # karo ızgarası (px)
const PX := 1.0             # karo büyütmesi: 1 = piksel ölçeği karakterlerle aynı
const UNIT := 32.0          # LAYOUT'taki bir birim (px)
const K := 2                # UNIT / CELL
const TILE := 16.0 * PX     # ekrandaki karo boyu
const STRIDE := 17  # 16 px karo + 1 px boşluk

const ROOF := {"tan": 0, "gray": 3, "cream": 6, "green": 9, "rust": 12, "teal": 15}
const BED := {"red": Vector2i(2, 6), "white": Vector2i(2, 9), "blue": Vector2i(2, 12)}
const TALL_TREES := [Vector2i(13, 10), Vector2i(14, 10), Vector2i(15, 10),
		Vector2i(16, 10), Vector2i(17, 10), Vector2i(18, 10)]
const BARRELS := [22, 23, 24, 26]
const ROCKS := [54, 55, 56]

static var _sheet: Texture2D
static var _tried := false
static var _cache := {}


static func _has_sheet() -> bool:
	if not _tried:
		_tried = true
		if ResourceLoader.exists(SHEET_PATH):
			_sheet = load(SHEET_PATH) as Texture2D
		if _sheet == null:
			push_warning("Karo atlası bulunamadı: %s" % SHEET_PATH)
	return _sheet != null


static func _tex(c: int, r: int) -> AtlasTexture:
	var key := c * 1000 + r
	if not _cache.has(key):
		var t := AtlasTexture.new()
		t.atlas = _sheet
		t.region = Rect2(c * STRIDE, r * STRIDE, 16, 16)
		# Telefonda kesirli ölçekte komşu karonun/boşluğun sızmasını (çizgileri) önler.
		t.filter_clip = true
		_cache[key] = t
	return _cache[key]


## Izgara hücresine karo koyar (sol-üst köşe).
static func _cell(parent: Node, c: int, r: int, cell: Vector2i, z: int, rot: bool = false) -> void:
	var s := Sprite2D.new()
	s.texture = _tex(c, r)
	s.scale = Vector2(PX, PX)
	s.z_index = z
	if rot:
		s.position = Vector2(cell) * CELL + Vector2(CELL, CELL) * 0.5
		s.rotation = PI * 0.5
	else:
		s.centered = false
		s.position = Vector2(cell) * CELL
	parent.add_child(s)


## Alt-orta noktası `foot` olan karo (ağaç, tabela gibi nesneler için).
static func _foot(parent: Node, c: int, r: int, foot: Vector2, z: int) -> void:
	var s := Sprite2D.new()
	s.texture = _tex(c, r)
	s.centered = false
	s.offset = Vector2(-8.0, -16.0)
	s.position = foot
	s.scale = Vector2(PX, PX)
	s.z_index = z
	parent.add_child(s)


static func _tree(parent: Node, foot: Vector2, kind: int) -> void:
	var t: Vector2i = TALL_TREES[kind % TALL_TREES.size()]
	var z := int(foot.y)
	_foot(parent, t.x, t.y + 1, foot, z)
	_foot(parent, t.x, t.y, foot - Vector2(0, TILE), z)


static func _cells(cmd: Array) -> Array:
	var out := []
	for x in range(cmd[1], cmd[1] + cmd[3]):
		for y in range(cmd[2], cmd[2] + cmd[4]):
			out.append(Vector2i(x, y))
	return out


## Oyuncunun geçemeyeceği dikdörtgen ekler (piksel koordinatı).
## Tüm engeller bölgedeki tek bir "Solids" StaticBody2D altında toplanır.
static func _block(parent: Node, rect: Rect2) -> void:
	var body := parent.get_node_or_null("Solids") as StaticBody2D
	if body == null:
		body = StaticBody2D.new()
		body.name = "Solids"
		parent.add_child(body)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	col.shape = shape
	col.position = rect.get_center()
	body.add_child(col)


static func _block_cells(parent: Node, cells: Array) -> void:
	for c in cells:
		_block(parent, Rect2(Vector2(c) * CELL, Vector2(CELL, CELL)))


## Ağaç, çalı, kaya gibi nesnelerin yalnızca dibi engeldir; üstünden geçilmiş gibi görünür.
static func _block_foot(parent: Node, foot: Vector2, w := 16.0, h := 10.0) -> void:
	_block(parent, Rect2(foot.x - w * 0.5, foot.y - h, w, h))


static func _solid(cells: Dictionary, c: Vector2i, cols: int, rows: int) -> bool:
	return c.x < 0 or c.y < 0 or c.x >= cols or c.y >= rows or cells.has(c)


## 3x3 kenar setiyle (köşe, kenar, orta) komşuluğa göre döşer.
static func _autotile(parent: Node, cells: Dictionary, base: Vector2i, cols: int,
		rows: int) -> void:
	for cell in cells:
		var c: Vector2i = cell
		var n := _solid(cells, c + Vector2i(0, -1), cols, rows)
		var e := _solid(cells, c + Vector2i(1, 0), cols, rows)
		var s := _solid(cells, c + Vector2i(0, 1), cols, rows)
		var w := _solid(cells, c + Vector2i(-1, 0), cols, rows)
		var dx := 1
		if w != e:
			dx = 0 if not w else 2
		var dy := 1
		if n != s:
			dy = 0 if not n else 2
		_cell(parent, base.x + dx, base.y + dy, c, -999)


## Düzeni kurar. Çağıran önce `parent`ı hazırlamış olmalı.
## Düzen birimindeki (32 px) bir komutu karo ızgarasına (16 px) çevirir.
static func _scale_cmd(cmd: Array) -> Array:
	var c := cmd.duplicate()
	match str(c[0]):
		"dirt", "pond", "pool", "sand", "cobble", "bed":
			for i in [1, 2, 3, 4]:
				c[i] = int(c[i]) * K
		"hedge", "fenceh", "fencev":
			for i in [1, 2, 3]:
				c[i] = int(c[i]) * K
		"house":
			# [house, cx, cy, w, renk, çatı_satırı, tente] -> + [duvar_satırı]
			# Toplam yükseklik aynı kalır; çatı biraz kısalır, duvar uzar (pencere sıraları).
			var total := (int(c[5]) + 1) * K
			c[1] = int(c[1]) * K
			c[2] = int(c[2]) * K
			c[3] = int(c[3]) * K
			c[5] = maxi(2, int(int(c[5]) * 1.4))
			c.append(total - int(c[5]))
		"table", "tent":
			c[1] = int(c[1]) * K
			c[2] = int(c[2]) * K
	return c


static func build(parent: Node2D, layout_units: Array, map_size: Vector2, gaps: Array = []) -> void:
	var layout := []
	for item in layout_units:
		layout.append(_scale_cmd(item))
	var cols := int(ceil(map_size.x / CELL))
	var rows := int(ceil(map_size.y / CELL))
	if not _has_sheet():
		var fb := Polygon2D.new()
		fb.polygon = PackedVector2Array([Vector2.ZERO, Vector2(map_size.x, 0), map_size,
				Vector2(0, map_size.y)])
		fb.color = Color(0.40, 0.58, 0.34)
		fb.z_index = -1000
		parent.add_child(fb)
		return

	for x in cols:
		for y in rows:
			_cell(parent, 5, 0, Vector2i(x, y), -1000)

	var sets := {"dirt": {}, "pond": {}, "pool": {}}
	var occ := {}
	for item in layout:
		var cmd: Array = item
		var kind: String = cmd[0]
		match kind:
			"dirt", "pond", "pool":
				for c in _cells(cmd):
					sets[kind][c] = true
					occ[c] = true
				if kind != "dirt":
					_block_cells(parent, _cells(cmd))
			"sand":
				for c in _cells(cmd):
					_cell(parent, 8, 0, c, -998)
					occ[c] = true
			"cobble":
				for c in _cells(cmd):
					_cell(parent, 6, 2 + (c.x * 7 + c.y * 3) % 2, c, -998)
					occ[c] = true
			"bed":
				_bed(parent, cmd)
				for c in _cells([kind, cmd[1], cmd[2], cmd[3], cmd[4]]):
					occ[c] = true
				_block_cells(parent, _cells([kind, cmd[1], cmd[2], cmd[3], cmd[4]]))
			"hedge":
				for i in range(int(cmd[3])):
					var cell := Vector2i(cmd[1] + i, cmd[2])
					_cell(parent, 19 + i % 3, 11 if cmd[4] == "dark" else 10, cell,
							int((cell.y + 1) * CELL))
					occ[cell] = true
					_block_cells(parent, [cell])
			"fenceh":
				for i in range(int(cmd[3])):
					var cell := Vector2i(cmd[1] + i, cmd[2])
					var col := 47 if i == 0 else (50 if i == cmd[3] - 1 else 48 + i % 2)
					_cell(parent, col, 23, cell, int((cell.y + 1) * CELL))
					occ[cell] = true
					_block_cells(parent, [cell])
			"fencev":
				for j in range(int(cmd[3])):
					var cell := Vector2i(cmd[1], cmd[2] + j)
					_cell(parent, 48, 23, cell, int((cell.y + 1) * CELL), true)
					occ[cell] = true
					_block_cells(parent, [cell])
			"table":
				_table(parent, cmd)
				for c in _cells([kind, cmd[1], cmd[2] - 1, 2, 3]):
					occ[c] = true
				_block_cells(parent, _cells([kind, cmd[1], cmd[2] - 1, 2, 3]))
			"tent":
				var b := Vector2i(46, 10) if cmd[3] == "green" else Vector2i(48, 10)
				for j in 2:
					for i in 2:
						var cell := Vector2i(cmd[1] + i, cmd[2] + j)
						_cell(parent, b.x + i, b.y + j, cell, int((cmd[2] + 2) * CELL))
						occ[cell] = true
						_block_cells(parent, [cell])
			"house":
				_house(parent, cmd)
				for c in _cells([kind, cmd[1], cmd[2], cmd[3], cmd[5] + cmd[7]]):
					occ[c] = true
				_block_cells(parent, _cells([kind, cmd[1], cmd[2], cmd[3], cmd[5] + cmd[7]]))
			"tree":
				_tree(parent, Vector2(cmd[1], cmd[2]), cmd[3])
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 10.0, 6.0)
			"bush":
				_foot(parent, 19 + cmd[3] % 3, 9, Vector2(cmd[1], cmd[2]), int(cmd[2]))
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 14.0, 8.0)
			"barrel":
				var bc: int = BARRELS[cmd[3] % BARRELS.size()]
				_foot(parent, bc, 0, Vector2(cmd[1], cmd[2]), int(cmd[2]))
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 12.0, 6.0)
			"rock":
				_foot(parent, ROCKS[cmd[3] % ROCKS.size()], 22, Vector2(cmd[1], cmd[2]), int(cmd[2]))
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 12.0, 6.0)
			"cactus":
				_foot(parent, 22, 9, Vector2(cmd[1], cmd[2]), int(cmd[2]))
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 12.0, 6.0)
			"sign":
				_sign(parent, Vector2(cmd[1], cmd[2]), cmd[3])
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 12.0, 6.0)

	_autotile(parent, sets["dirt"], Vector2i(7, 9), cols, rows)
	_autotile(parent, sets["pond"], Vector2i(2, 0), cols, rows)
	_autotile(parent, sets["pool"], Vector2i(2, 3), cols, rows)
	_tufts(parent, occ, cols, rows)
	_border_trees(parent, map_size, gaps)
	_border_walls(parent, map_size)


## Haritanın dışına çıkılmasın: üst/alt ağaç sırası ve kenarlar duvardır.
## Sağ/sol kenarda kapı boşluğu kalır; oradaki kapı alanı oyuncuyu zaten taşır.
static func _border_walls(parent: Node, map_size: Vector2) -> void:
	var t := 48.0
	_block(parent, Rect2(-t, -t, map_size.x + t * 2.0, t + 44.0))           # üst ağaçlar
	_block(parent, Rect2(-t, map_size.y - 24.0, map_size.x + t * 2.0, t))  # alt ağaçlar
	_block(parent, Rect2(-t, 0, t + 2.0, map_size.y))                       # sol kenar
	_block(parent, Rect2(map_size.x - 2.0, 0, t, map_size.y))               # sağ kenar


static func _bed(parent: Node, cmd: Array) -> void:
	var base: Vector2i = BED[cmd[5]]
	for j in range(int(cmd[4])):
		for i in range(int(cmd[3])):
			var dx := 0 if i == 0 else (2 if i == cmd[3] - 1 else 1)
			var dy := 0 if j == 0 else (2 if j == cmd[4] - 1 else 1)
			_cell(parent, base.x + dx, base.y + dy, Vector2i(cmd[1] + i, cmd[2] + j), -990)


static func _table(parent: Node, cmd: Array) -> void:
	var x: int = cmd[1]
	var y: int = cmd[2]
	var z := int((y + 1.5) * CELL)
	for i in 2:
		_cell(parent, 19, 3, Vector2i(x + i, y - 1), z)
		_cell(parent, 20, 3, Vector2i(x + i, y + 1), z)
	_cell(parent, 19, 6, Vector2i(x, y), z)
	_cell(parent, 21, 6, Vector2i(x + 1, y), z)


static func _house(parent: Node, cmd: Array) -> void:
	var cx: int = cmd[1]
	var cy: int = cmd[2]
	var w: int = cmd[3]
	var base: int = ROOF[cmd[4]]
	var rr: int = cmd[5]
	var awn: String = cmd[6]
	var walls: int = cmd[7] if cmd.size() > 7 else 2
	var wall0 := cy + rr                 # ilk duvar satırı (tente varsa burada)
	var wall_bot := cy + rr + walls - 1  # en alt satır: kapı
	var z := int((wall_bot + 1) * CELL)
	for j in rr:
		var r := 25 if j == 0 else (27 if j == rr - 1 else 26)
		for i in w:
			var c := base if i == 0 else (base + 2 if i == w - 1 else base + 1)
			_cell(parent, c, r, Vector2i(cx + i, cy + j), z)
	var door := int(w / 2.0)
	for j in walls:
		var row := wall0 + j
		for i in w:
			if j == 0 and awn != "":
				_cell(parent, 10 if awn == "orange" else 11, 0, Vector2i(cx + i, row), z)
			else:
				_cell(parent, 18, 22, Vector2i(cx + i, row), z)
		# pencereler: kapı satırı hariç, tente satırı hariç
		if row != wall_bot and not (j == 0 and awn != ""):
			for i in range(1, w - 1):
				if (i - door) % 3 == 0 and i != door:
					_cell(parent, 40, 0, Vector2i(cx + i, row), z + 2)
	_cell(parent, 32, 0, Vector2i(cx + door, wall_bot), z + 2)
	# kapı satırında da birkaç pencere
	for i in range(2, w - 2):
		if (i - door) % 4 == 2:
			_cell(parent, 40, 0, Vector2i(cx + i, wall_bot), z + 2)


static func _sign(parent: Node, foot: Vector2, text: String) -> void:
	_foot(parent, 19, 0, foot, int(foot.y))
	var l := Label.new()
	l.text = text
	l.position = foot + Vector2(-40, -62)
	l.size = Vector2(80, 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.1, 0.05))
	l.add_theme_constant_override("outline_size", 3)
	l.z_index = int(foot.y) + 1
	parent.add_child(l)


static func _tufts(parent: Node, occ: Dictionary, cols: int, rows: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for x in cols:
		for y in rows:
			var cell := Vector2i(x, y)
			if not occ.has(cell) and rng.randf() < 0.04:
				_cell(parent, 22, 10, cell, -995)


## Kenarlara sık ağaç sırası dizer. `gaps`: [taraf(0 sol, 1 sağ), ilk_satır, satır_sayısı].
static func _border_trees(parent: Node, map_size: Vector2, gaps: Array) -> void:
	# 16 px'lik ağaçlarla sık, iki sıralı orman kenarı.
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var k := 0
	var x := 6.0
	while x < map_size.x + 8.0:
		_tree(parent, Vector2(x, 32.0 + rng.randf_range(-2.0, 2.0)), k)
		_tree(parent, Vector2(x + 7.0, 46.0 + rng.randf_range(-2.0, 3.0)), k + 1)
		_tree(parent, Vector2(x + 3.0, map_size.y - 18.0 + rng.randf_range(-2.0, 2.0)), k + 3)
		_tree(parent, Vector2(x + 10.0, map_size.y + 2.0), k + 4)
		x += 13.0 + rng.randf_range(0.0, 4.0)
		k += 1
	var y := 52.0
	while y < map_size.y - 24.0:
		if _gap_open(gaps, 0, y):
			_tree(parent, Vector2(7.0 + rng.randf_range(-1.0, 2.0), y), k)
			_tree(parent, Vector2(20.0 + rng.randf_range(-1.0, 2.0), y + 7.0), k + 1)
			_block(parent, Rect2(0, y - 12.0, 28.0, 20.0))
		if _gap_open(gaps, 1, y):
			_tree(parent, Vector2(map_size.x - 7.0 + rng.randf_range(-2.0, 1.0), y), k + 2)
			_tree(parent, Vector2(map_size.x - 20.0 + rng.randf_range(-2.0, 1.0), y + 7.0), k + 3)
			_block(parent, Rect2(map_size.x - 28.0, y - 12.0, 28.0, 20.0))
		y += 13.0 + rng.randf_range(0.0, 3.0)
		k += 1


static func _gap_open(gaps: Array, side: int, y: float) -> bool:
	for g in gaps:
		if g[0] == side and y >= g[1] * UNIT and y < (g[1] + g[2]) * UNIT:
			return false
	return true
