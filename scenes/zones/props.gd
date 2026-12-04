class_name ZoneProps
extends RefCounted

## Bölge haritalarını Sunnyside World parçalarıyla (art/sunny) kurar.
##
## Her bölge bir `LAYOUT` listesi verir; her satır bir komuttur, ör.
##   ["dirt", cx, cy, w, h]          toprak yol (kenarı çimle yumuşar)
##   ["water", cx, cy, w, h]         gölet (kum kenarlı, geçilemez)
##   ["house", cx, cy, w, renk, çatı, tente]
##   ["fenceh", cx, cy, w]           yatay çit
##   ["bed", cx, cy, w, h, renk]     ekin tarhı (toprak + sebze)
##   ["table", cx, cy]               kafe oturma takımı
##   ["tree"/"bush"/"rock"/"animal"/"sign"/"windmill", x, y, ...]
##
## LAYOUT koordinatları 32 px'lik düzen birimidir (harita 30x17 birim);
## zemin ve nesneler 16 px karo ölçeğinde çizilir (karakterlerle aynı).
## Görsel yoksa düz yeşil zemine geri düşer, oyun yine açılır.

const CELL := 16.0
const UNIT := 32.0
const K := 2

const GRASS_N := 1
const BUSH_N := 7
const DECOR_S := 20
const BLOOM_N := 8
const CROPS := ["cabbage", "carrot", "pumpkin", "radish"]
const FLOWERS := ["daisy", "orange_flower", "pink_flower", "white_flower", "sunflower"]
const PATCHES := ["dirt_patch", "stone_small", "stump", "tuft", "bushlet"]

const HOUSE_OF := {"rust": "rust", "teal": "blue", "gray": "wide", "tan": "wide",
		"cream": "rose", "green": "mint", "purple": "purple"}

static var _cache := {}


static func _sun(name: String) -> Texture2D:
	var key := "sun_" + name
	if not _cache.has(key):
		var path := "res://art/sunny/%s.png" % name
		_cache[key] = load(path) if ResourceLoader.exists(path) else null
	return _cache[key]


static func _sprite(parent: Node, tex: Texture2D, pos: Vector2, z: int,
		centered := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = centered
	s.position = pos.round()
	s.z_index = z
	parent.add_child(s)
	return s


## Hücrenin sol-üst köşesine karo koyar.
static func _sun_cell(parent: Node, name: String, cell: Vector2i, z: int) -> void:
	var tex := _sun(name)
	if tex == null:
		return
	_sprite(parent, tex, Vector2(cell) * CELL, z)


## Alt-orta noktası `foot` olan nesne (ağaç, çalı, tabela...).
static func _sun_foot(parent: Node, name: String, foot: Vector2, z := -1) -> Sprite2D:
	var tex := _sun(name)
	if tex == null:
		return null
	var s := _sprite(parent, tex, foot, z if z >= 0 else int(foot.y))
	s.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
	return s


static func _cells(cmd: Array) -> Array:
	var out := []
	for x in range(cmd[1], cmd[1] + cmd[3]):
		for y in range(cmd[2], cmd[2] + cmd[4]):
			out.append(Vector2i(x, y))
	return out


static func _solid(cells: Dictionary, c: Vector2i, cols: int, rows: int) -> bool:
	return c.x < 0 or c.y < 0 or c.x >= cols or c.y >= rows or cells.has(c)


## Oyuncunun geçemeyeceği dikdörtgen (piksel koordinatı).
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


## Nesnelerin yalnızca dibi engeldir; üstünden geçilmiş gibi görünür.
static func _block_foot(parent: Node, foot: Vector2, w := 16.0, h := 10.0) -> void:
	_block(parent, Rect2(foot.x - w * 0.5, foot.y - h, w, h))


## Toprak yol: toprak karoları + dış kenara ince çim saçağı.
static func _dirt(parent: Node, cells: Dictionary, cols: int, rows: int) -> void:
	for cell in cells:
		var c: Vector2i = cell
		_sun_cell(parent, "dirt_%d" % ((c.x * 7 + c.y * 13) % 5), c, -999)
		for d in [["n", Vector2i(0, -1)], ["s", Vector2i(0, 1)],
				["w", Vector2i(-1, 0)], ["e", Vector2i(1, 0)]]:
			if not _solid(cells, c + d[1], cols, rows):
				_sun_cell(parent, "fringe_" + d[0], c, -998)


## Gölet: su + bir karo kum kenar; su geçilemez.
static func _water(parent: Node, cells: Dictionary, cols: int, rows: int) -> void:
	var edge := {}
	for cell in cells:
		var c: Vector2i = cell
		for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			var n: Vector2i = c + d
			if not _solid(cells, n, cols, rows):
				edge[n] = true
	for cell in edge:
		var c: Vector2i = cell
		if cells.has(c):
			continue
		_sun_cell(parent, "dirt_%d" % ((c.x + c.y) % 3), c, -998)
	for cell in cells:
		var c: Vector2i = cell
		_sun_cell(parent, "water", c, -997)
	_block_cells(parent, cells.keys())


## Düzeni kurar. Çağıran önce `parent`ı hazırlamış olmalı.
## Düzen birimindeki (32 px) bir komutu karo ızgarasına (16 px) çevirir.
static func _scale_cmd(cmd: Array) -> Array:
	var c := cmd.duplicate()
	match str(c[0]):
		"dirt", "water", "sand", "cobble", "bed":
			for i in [1, 2, 3, 4]:
				c[i] = int(c[i]) * K
		"hedge", "fenceh", "fencev":
			for i in [1, 2, 3]:
				c[i] = int(c[i]) * K
		"house":
			var total := (int(c[5]) + 1) * K
			c[1] = int(c[1]) * K
			c[2] = int(c[2]) * K
			c[3] = int(c[3]) * K
			c[5] = maxi(2, int(int(c[5]) * 1.4))
			c.append(total - int(c[5]))
		"table":
			c[1] = int(c[1]) * K
			c[2] = int(c[2]) * K
	return c


static func build(parent: Node2D, layout_units: Array, map_size: Vector2,
		gaps: Array = []) -> void:
	var layout := []
	for item in _expand(layout_units):
		layout.append(_scale_cmd(item))
	var cols := int(ceil(map_size.x / CELL))
	var rows := int(ceil(map_size.y / CELL))

	# 64 px'lik dikişsiz çim dokusu (ot tutamları); düz renkten çok daha canlı.
	var gt := _sun("grass_tex")
	var gx := 0.0
	while gx < map_size.x:
		var gy := 0.0
		while gy < map_size.y:
			_sprite(parent, gt, Vector2(gx, gy), -1000)
			gy += 64.0
		gx += 64.0

	var dirt := {}
	var water := {}
	var occ := {}
	for item in layout:
		var cmd: Array = item
		var kind: String = cmd[0]
		match kind:
			"dirt", "cobble":
				for c in _cells(cmd):
					dirt[c] = true
					occ[c] = true
			"sand":
				for c in _cells(cmd):
					dirt[c] = true
					occ[c] = true
			"water":
				for c in _cells(cmd):
					water[c] = true
					occ[c] = true
			"bed":
				_bed(parent, cmd)
				for c in _cells([kind, cmd[1], cmd[2], cmd[3], cmd[4]]):
					occ[c] = true
			"hedge":
				for i in range(int(cmd[3])):
					var cell := Vector2i(cmd[1] + i, cmd[2])
					var foot := Vector2(cell) * CELL + Vector2(8, 15)
					_sun_foot(parent, "bush_%d" % (i % BUSH_N), foot)
					occ[cell] = true
					_block_foot(parent, foot, 14.0, 8.0)
			"fenceh":
				_fence(parent, cmd, false)
				for i in range(int(cmd[3])):
					occ[Vector2i(cmd[1] + i, cmd[2])] = true
			"fencev":
				_fence(parent, cmd, true)
				for j in range(int(cmd[3])):
					occ[Vector2i(cmd[1], cmd[2] + j)] = true
			"table":
				_table(parent, cmd)
				for c in _cells([kind, cmd[1], cmd[2] - 1, 2, 3]):
					occ[c] = true
			"house":
				var hr := _house(parent, cmd)
				for x in range(int(hr.position.x / CELL), int(hr.end.x / CELL) + 1):
					for y in range(int(hr.position.y / CELL), int(hr.end.y / CELL) + 1):
						occ[Vector2i(x, y)] = true
				# Yalnızca evin alt (duvar) kısmı engel; çatının arkasından geçilebilir.
				_block(parent, Rect2(hr.position.x + 6.0, hr.end.y - hr.size.y * 0.45,
						hr.size.x - 12.0, hr.size.y * 0.45 - 4.0))
			"tree":
				_tree(parent, Vector2(cmd[1], cmd[2]), cmd[3])
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 10.0, 6.0)
			"bush":
				_sun_foot(parent, "bush_%d" % (int(cmd[3]) % BUSH_N), Vector2(cmd[1], cmd[2]))
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 14.0, 8.0)
			"rock":
				_sun_foot(parent, "rock", Vector2(cmd[1], cmd[2]))
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 10.0, 6.0)
			"cactus":
				_sun_foot(parent, "bush_%d" % (int(cmd[3]) % BUSH_N), Vector2(cmd[1], cmd[2]))
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 12.0, 6.0)
			"windmill":
				_windmill(parent, Vector2(cmd[1], cmd[2]))
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 40.0, 14.0)
			"animal":
				var an: Node2D = load("res://scenes/zones/animal.gd").new()
				an.kind = cmd[3]
				an.radius = cmd[4] if cmd.size() > 4 else 40.0
				an.position = Vector2(cmd[1], cmd[2])
				parent.add_child(an)
			"flowers":
				# ["flowers", x, y, adet, yarıçap]: doğal görünen çiçek öbeği
				_flowers(parent, Vector2(cmd[1], cmd[2]), int(cmd[3]) * 2, float(cmd[4]))
			"grove":
				# ["grove", x, y, adet]: birbirine yakın birkaç ağaç (koru)
				var grng := RandomNumberGenerator.new()
				grng.seed = int(cmd[1]) * 7 + int(cmd[2])
				for i in int(cmd[3]):
					var f := Vector2(cmd[1], cmd[2]) + Vector2(
							(i % 3) * 22.0 - 22.0 + grng.randf_range(-4, 4),
							(i / 3) * 16.0 + (i % 2) * 8.0 + grng.randf_range(-3, 3))
					_tree(parent, f.round(), i + int(cmd[1]))
					_block_foot(parent, f, 10.0, 6.0)
			"stall":
				# ["stall", x, y]: ürünlü tezgâh (dondurma, hediyelik)
				_sun_foot(parent, "counter", Vector2(cmd[1], cmd[2]))
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 74.0, 12.0)
			"bench":
				if cmd.size() > 3 and str(cmd[3]) == "bench":
					var b: Sprite2D = _sun_foot(parent, "bench", Vector2(cmd[1], cmd[2]))
					if b and cmd.size() > 4 and cmd[4]:
						b.flip_h = true
					_block_foot(parent, Vector2(cmd[1], cmd[2]), 18.0, 8.0)
				else:
					_sun_foot(parent, "bush_%d" % (int(cmd[3]) % BUSH_N), Vector2(cmd[1], cmd[2]))
					_block_foot(parent, Vector2(cmd[1], cmd[2]), 14.0, 8.0)
			"lamp":
				_sun_foot(parent, "prop_lamp", Vector2(cmd[1], cmd[2]))
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 6.0, 4.0)
			"bin":
				_sun_foot(parent, "prop_bin", Vector2(cmd[1], cmd[2]))
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 10.0, 5.0)
			"fountain":
				_strip(parent, "prop_fountain", Vector2(cmd[1], cmd[2]), 6.0)
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 44.0, 14.0)
			"arch":
				# ["arch", x, y, yazı]: ayaklar arası yürünebilir, yalnız direkler engel
				var foot := Vector2(cmd[1], cmd[2])
				_sun_foot(parent, "prop_arch", foot)
				_block(parent, Rect2(foot.x - 68.0, foot.y - 8.0, 18.0, 8.0))
				_block(parent, Rect2(foot.x + 50.0, foot.y - 8.0, 18.0, 8.0))
				var l := Label.new()
				l.text = cmd[3]
				l.position = foot + Vector2(-42, -64)
				l.size = Vector2(84, 18)
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				l.add_theme_font_size_override("font_size", 7)
				l.add_theme_color_override("font_color", Color(0.36, 0.2, 0.1))
				l.z_index = int(foot.y) + 1
				parent.add_child(l)
			"sign":
				_sign(parent, Vector2(cmd[1], cmd[2]), cmd[3])
				_block_foot(parent, Vector2(cmd[1], cmd[2]), 12.0, 6.0)

	_dirt(parent, dirt, cols, rows)
	_water(parent, water, cols, rows)
	_tufts(parent, occ, cols, rows)
	_border_trees(parent, map_size, gaps)
	_border_walls(parent, map_size)


## Yan yana 4 karelik şeritten animasyonlu süs (fıskiye gibi).
static func _strip(parent: Node, name: String, foot: Vector2, fps: float) -> void:
	var tex := _sun(name)
	if tex == null:
		return
	var fw := tex.get_width() / 4.0
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", fps)
	for i in 4:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fw, 0, fw, tex.get_height())
		at.filter_clip = true
		sf.add_frame("default", at)
	var a := AnimatedSprite2D.new()
	a.sprite_frames = sf
	a.centered = false
	a.offset = Vector2(-fw * 0.5, -tex.get_height())
	a.position = foot
	a.z_index = int(foot.y)
	parent.add_child(a)
	a.play()


## Kısa yazımlı komutları temel komutlara açar.
##   ["pen", cx, cy, w, h]  çitle çevrili hayvan ağılı (birim)
##   ["seat", x, y, flip]   tek park bankı (piksel)
static func _expand(items: Array) -> Array:
	var out := []
	for item in items:
		var c: Array = item
		match str(c[0]):
			"pen":
				var cx: int = c[1]
				var cy: int = c[2]
				var w: int = c[3]
				var h: int = c[4]
				out.append(["fenceh", cx, cy, w, true])
				out.append(["fenceh", cx, cy + h, w, true])
				out.append(["fencev", cx, cy, h])
				out.append(["fencev", cx + w, cy, h])
			"seat":
				out.append(["bench", c[1], c[2], "bench", c[3] if c.size() > 3 else false])
			_:
				out.append(c)
	return out


static func _flowers(parent: Node, center: Vector2, n: int, radius: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(center.x) * 13 + int(center.y)
	var main: String = FLOWERS[rng.randi_range(0, FLOWERS.size() - 1)]
	for i in n:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * radius
		var p := center + Vector2(cos(a) * d, sin(a) * d * 0.6)
		# Öbeğin çoğu tek tür çiçek; arada başka renk ve ot (gerçek çiçeklik gibi)
		var r := rng.randf()
		var name := "deco_" + main
		if r > 0.7:
			name = "deco_" + FLOWERS[rng.randi_range(0, FLOWERS.size() - 1)]
		elif r > 0.55:
			name = "deco_tuft"
		_sun_foot(parent, name, p.round(), -994)


## Haritanın dışına çıkılmasın: üst/alt ağaç sırası ve kenarlar duvardır.
## Sağ/sol kenarda kapı boşluğu kalır; oradaki kapı alanı oyuncuyu zaten taşır.
static func _border_walls(parent: Node, map_size: Vector2) -> void:
	var t := 48.0
	_block(parent, Rect2(-t, -t, map_size.x + t * 2.0, t + 44.0))
	_block(parent, Rect2(-t, map_size.y - 24.0, map_size.x + t * 2.0, t))
	_block(parent, Rect2(-t, 0, t + 2.0, map_size.y))
	_block(parent, Rect2(map_size.x - 2.0, 0, t, map_size.y))


## Ekin tarhı: her hücrede toprak + olgun sebze. Kenar çiti yok, yürünebilir.
static func _bed(parent: Node, cmd: Array) -> void:
	var w: int = cmd[3]
	var h: int = cmd[4]
	for j in h:
		for i in w:
			var cell := Vector2i(cmd[1] + i, cmd[2] + j)
			var foot := Vector2(cell) * CELL + Vector2(8, 15)
			_sun_foot(parent, "soil", foot, int(foot.y) - 1)
			var crop: String = CROPS[(cell.x + cell.y * 3) % CROPS.size()]
			_sun_foot(parent, "crop_" + crop, foot, int(foot.y))


## Kafe/piknik masası: ortada alçak ahşap masa, iki yanında bank.
static func _table(parent: Node, cmd: Array) -> void:
	var foot := Vector2(int(cmd[1]) * CELL + 16, int(cmd[2]) * CELL + 18)
	_sun_foot(parent, "stool", foot)
	var left: Sprite2D = _sun_foot(parent, "bench", foot + Vector2(-30, 16))
	if left:
		left.flip_h = true
	_sun_foot(parent, "bench", foot + Vector2(30, 16))
	_block(parent, Rect2(foot.x - 40.0, foot.y - 4.0, 80.0, 26.0))


## Sunnyside evi: alt-ortası, düzen alanının alt-ortasına oturur.
## Çatı ekranın üstünden taşmasın diye üst kenar en az 36 px'e çekilir.
static func _house(parent: Node, cmd: Array) -> Rect2:
	var walls: int = cmd[7] if cmd.size() > 7 else 2
	var name: String = HOUSE_OF.get(cmd[4], "blue")
	var tex := _sun("house_" + name)
	if tex == null:
		return Rect2()
	# Evler karakterlere göre 4 kat boyunda kalsın: hepsi ~132 px yüksekliğe
	# normalize edilir (kırmızı ev doğal olarak daha uzun).
	# Piksel sanatı: kesirli ölçek pikselleri bulanıklaştırır, evler 1:1 çizilir.
	var scale := 1.0
	var size := tex.get_size() * scale
	var bottom := Vector2((cmd[1] + cmd[3] * 0.5) * CELL, (cmd[2] + cmd[5] + walls) * CELL)
	var top := maxf(bottom.y - size.y, 40.0)
	var s := _sprite(parent, tex, Vector2(bottom.x - size.x * 0.5, top), int(bottom.y))
	s.scale = Vector2(scale, scale)
	return Rect2(s.position, size)


## Ahşap çit: Sunnyside'ın uç/orta parçalarıyla karo karo döşenir.
## Yatay: [fenceh, x, y, uzunluk, köşe_dahil]; dikey: [fencev, x, y, uzunluk]
## (dikey çit üst köşeyi yatay çite bırakır, alt ucu yatay çite oturur).
static func _fence(parent: Node, cmd: Array, vertical: bool) -> void:
	var x0: int = cmd[1]
	var y0: int = cmd[2]
	var n: int = cmd[3]
	if vertical:
		for j in range(1, n):
			var cell := Vector2i(x0, y0 + j)
			_sun_cell(parent, "fence_vm", cell, int((cell.y + 1) * CELL))
		_block(parent, Rect2(x0 * CELL + 5, y0 * CELL, 6, n * CELL))
	else:
		if cmd.size() > 4 and cmd[4]:
			n += 1          # ağıl: sağ köşe direği de çizilsin
		for i in n:
			var part := "fence_hm"
			if i == 0:
				part = "fence_hl"
			elif i == n - 1:
				part = "fence_hr"
			var cell := Vector2i(x0 + i, y0)
			_sun_cell(parent, part, cell, int((cell.y + 1) * CELL))
		_block(parent, Rect2(x0 * CELL, y0 * CELL + 8, n * CELL, 6))


static func _windmill(parent: Node, foot: Vector2) -> void:
	var tex := _sun("windmill")
	if tex == null:
		return
	var fw := tex.get_width() / 9.0
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", 8.0)
	for i in 9:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fw, 0, fw, tex.get_height())
		at.filter_clip = true
		sf.add_frame("default", at)
	var a := AnimatedSprite2D.new()
	a.sprite_frames = sf
	a.centered = false
	a.offset = Vector2(-fw * 0.5, -tex.get_height())
	a.position = foot
	a.z_index = int(foot.y)
	parent.add_child(a)
	a.play()


static func _tree(parent: Node, foot: Vector2, kind: int) -> void:
	var name := "tree_a" if kind % 3 != 1 else "tree_b"
	var tex := _sun(name)
	if tex == null:
		return
	var fw := tex.get_width() / 4.0
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", 3.0 + float(kind % 3))
	for i in 4:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fw, 0, fw, tex.get_height())
		at.filter_clip = true
		sf.add_frame("default", at)
	var a := AnimatedSprite2D.new()
	a.sprite_frames = sf
	a.centered = false
	a.offset = Vector2(-fw * 0.5, -tex.get_height())
	a.position = foot
	a.z_index = int(foot.y)
	a.frame = kind % 4
	parent.add_child(a)
	a.play()


static func _sign(parent: Node, foot: Vector2, text: String) -> void:
	# Direkler + ahşap tabela. Yazı tabelanın üstünde durur; havada yüzmez.
	for dx in [-21.0, 18.0]:
		var post := ColorRect.new()
		post.color = Color(0.36, 0.22, 0.12)
		post.position = foot + Vector2(dx, -13)
		post.size = Vector2(3, 13)
		post.mouse_filter = Control.MOUSE_FILTER_IGNORE
		post.z_index = int(foot.y)
		parent.add_child(post)

	var w := 64.0
	var panel := Panel.new()
	panel.position = foot + Vector2(-w * 0.5, -32)
	panel.size = Vector2(w, 20)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = int(foot.y) + 1
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.42, 0.26, 0.13)
	sb.border_color = Color(0.22, 0.13, 0.06)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(2)
	panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(panel)

	var l := Label.new()
	l.text = text
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(1, 0.94, 0.78))
	l.add_theme_color_override("font_outline_color", Color(0.16, 0.09, 0.03))
	l.add_theme_constant_override("outline_size", 2)
	panel.add_child(l)


## Boş çime çiçek, ot, taş serpiştirir. Hepsi saydam sprite; zeminle dikişsiz.
static func _tufts(parent: Node, occ: Dictionary, cols: int, rows: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for x in cols:
		for y in range(4, rows - 2):
			var cell := Vector2i(x, y)
			if occ.has(cell):
				continue
			var r := rng.randf()
			if r < 0.035:
				var tuft := "deco_tuft" if rng.randf() < 0.6 else "deco_bushlet"
				_sun_cell(parent, tuft, cell, -995)
			elif r < 0.05:
				_sun_cell(parent, "deco_" + FLOWERS[rng.randi_range(0, FLOWERS.size() - 1)], cell, -995)
			elif r < 0.058:
				_sun_cell(parent, "deco_" + PATCHES[rng.randi_range(0, PATCHES.size() - 1)], cell, -995)


## Kenarlara sık ağaç sırası dizer. Üst/alt sıra büyük ağaç kümeleriyle,
## sağ/sol sıra tek tek ağaçlarla örülür; kapı boşlukları açık kalır.
static func _border_trees(parent: Node, map_size: Vector2, gaps: Array) -> void:
	var cluster := _sun("tree_cluster")
	if cluster != null:
		var cw := float(cluster.get_width())
		var x := -cw * 0.5
		while x < map_size.x + cw:
			_sun_foot(parent, "tree_cluster", Vector2(x, 62))
			_sun_foot(parent, "tree_cluster", Vector2(x, map_size.y + 62))
			x += cw - 10.0

	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var k := 0
	var y := 52.0
	while y < map_size.y - 24.0:
		if _gap_open(gaps, 0, y):
			_tree(parent, Vector2(9.0 + rng.randf_range(-1.0, 2.0), y), k)
			_tree(parent, Vector2(22.0 + rng.randf_range(-1.0, 2.0), y + 9.0), k + 1)
			_block(parent, Rect2(0, y - 12.0, 28.0, 20.0))
		if _gap_open(gaps, 1, y):
			_tree(parent, Vector2(map_size.x - 9.0 + rng.randf_range(-2.0, 1.0), y), k + 2)
			_tree(parent, Vector2(map_size.x - 22.0 + rng.randf_range(-2.0, 1.0), y + 9.0), k + 3)
			_block(parent, Rect2(map_size.x - 28.0, y - 12.0, 28.0, 20.0))
		y += 18.0 + rng.randf_range(0.0, 4.0)
		k += 1


static func _gap_open(gaps: Array, side: int, y: float) -> bool:
	for g in gaps:
		if g[0] == side and y >= g[1] * UNIT and y < (g[1] + g[2]) * UNIT:
			return false
	return true
