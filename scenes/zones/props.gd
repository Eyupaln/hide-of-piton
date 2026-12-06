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

## z_index'i bu değerin altında kalan düz zemin parçaları (çim, toprak, saçak,
## gölet, serpiştirilmiş süs) ayrı düğüm olmaz: bölge kurulurken tek bir dokuya
## pişirilir (bkz. _bake). Karakterlerle sıralanması gereken her şey ayrı kalır.
const GROUND_Z := -990

static var _cache := {}
## Pişirilecek zemin çizimleri: [z, sıra, "tex"/"pond", doku/dikdörtgen, konum]
static var _layer: Array = []
## Son kurulan bölgenin toprak/kum/taş hücreleri (Vector2i). Yürüme sesi için.
static var _hard_cells: Dictionary = {}


## Dünya konumundaki zemin: "dirt" (yol, kum, taş) ya da "grass" (çim).
static func surface_at(world_pos: Vector2) -> String:
	var cell := Vector2i(floori(world_pos.x / CELL), floori(world_pos.y / CELL))
	return "dirt" if _hard_cells.has(cell) else "grass"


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
	if z <= GROUND_Z:
		_ground(tex, Vector2(cell) * CELL, z)
		return
	_sprite(parent, tex, Vector2(cell) * CELL, z)


## Zemin katmanına çizim ekler (sol-üst köşe, tam piksel).
static func _ground(tex: Texture2D, pos: Vector2, z: int) -> void:
	_layer.append([z, _layer.size(), "tex", tex, pos.round()])


## Alt-orta noktası `foot` olan nesne (ağaç, çalı, tabela...).
static func _sun_foot(parent: Node, name: String, foot: Vector2, z := -1) -> Sprite2D:
	var tex := _sun(name)
	if tex == null:
		return null
	if z <= GROUND_Z:
		# Eski kod bunları (z < 0 -> "otomatik") ayak y'sine göre sıralıyordu;
		# pişirmede de aynı sıra korunur: diğer zeminin üstünde, y'ye göre.
		var f := foot.round()
		_ground(tex, f + Vector2(-tex.get_width() * 0.5, -tex.get_height()), int(f.y))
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


## Gölet: köşeleri yuvarlak, kıyısı dalgalı su + kum kenar; su geçilemez.
## `rect` eski su dikdörtgenidir (piksel); kum kenarı en fazla 16 px dışa taşar,
## yani gölet eski kapladığı alanın (su + bir karo kum) içinde kalır.
static func _pond(parent: Node, rect: Rect2) -> void:
	_layer.append([-997, _layer.size(), "pond", rect, Vector2.ZERO])
	# Engel: 4 px'lik yatay şeritler, her şeridin su piksellerini tam örter;
	# aynı genişlikteki ardışık şeritler tek dikdörtgende birleşir.
	var rows := _pond_rows(rect)
	var band := 4
	var prev := Rect2()
	var y0 := int(rect.position.y) - 16
	for y in range(y0, int(rect.end.y) + 16, band):
		var x0 := 1 << 20
		var x1 := -1
		for yy in range(y, y + band):
			var r: Array = rows.get(yy, [])
			if r.size() > 0 and r[1] >= r[0]:
				x0 = mini(x0, r[0])
				x1 = maxi(x1, r[1])
		var cur := Rect2(x0, y, x1 - x0 + 1, band) if x1 >= x0 else Rect2()
		if prev.has_area() and cur.has_area() and prev.position.x == cur.position.x \
				and prev.size.x == cur.size.x:
			prev.size.y += band
			continue
		if prev.has_area():
			_block(parent, prev)
		prev = cur
	if prev.has_area():
		_block(parent, prev)


## Göletin her satırı: y -> [su_sol, su_sağ, kum_sol, kum_sağ] (dahil; su yoksa
## su_sağ < su_sol). Şekil her satırda tek aralık sayılır; sınırlar ikili
## aramayla bulunur (piksel piksel hesaplamaktan ~10 kat hızlı). Önbellekli.
static func _pond_rows(rect: Rect2) -> Dictionary:
	var key := "pond_%s" % rect
	if _cache.has(key):
		return _cache[key]
	var rows := {}
	var lo := int(rect.position.x) - 16
	var hi := int(rect.end.x) + 15
	for y in range(int(rect.position.y) - 16, int(rect.end.y) + 16):
		# Satırı 6 px arayla yokla; içeride kalan ilk/son örnekten dışa doğru ara.
		var s0 := -1
		var s1 := -1
		var w0 := -1
		var w1 := -1
		for x in range(lo + 3, hi, 6):
			var c := _pond_d(Vector2(x + 0.5, y + 0.5), rect)
			if c.x < c.y:
				s1 = x
				if s0 < 0:
					s0 = x
			if c.x < 0.0:
				w1 = x
				if w0 < 0:
					w0 = x
		if s0 < 0:
			continue
		var wl := 0
		var wr := -1
		if w0 >= 0:
			wl = _pond_edge(rect, y, lo, w0, false)
			wr = _pond_edge(rect, y, hi, w1, false)
		rows[y] = [wl, wr, _pond_edge(rect, y, lo, s0, true),
				_pond_edge(rect, y, hi, s1, true)]
	_cache[key] = rows
	return rows


## İçeride bilinen `inside` noktasından `outer`a doğru, şekil içinde kalan
## en uç x (sand: kum dahil, değilse yalnız su).
static func _pond_edge(rect: Rect2, y: int, outer: int, inside: int, sand: bool) -> int:
	var a := inside   # içeride olduğu bilinen
	var b := outer    # dışarıda sayılan
	var d := _pond_d(Vector2(b + 0.5, y + 0.5), rect)
	if (d.x < d.y) if sand else (d.x < 0.0):
		return b
	while absi(b - a) > 1:
		var m := (a + b) / 2
		d = _pond_d(Vector2(m + 0.5, y + 0.5), rect)
		if (d.x < d.y) if sand else (d.x < 0.0):
			a = m
		else:
			b = m
	return a


## Göletin şekli: x = suya uzaklık (içeride eksi), y = o yöndeki kum genişliği.
## Yuvarlatılmış dikdörtgen + birkaç sinüsle dalgalanan kıyı; tohum göletin yeri.
static func _pond_d(p: Vector2, rect: Rect2) -> Vector2:
	var hs := rect.size * 0.5 - Vector2(2, 2)
	var q := p - rect.get_center()
	var r := minf(hs.x, hs.y) * 0.9
	var d := q.abs() - hs + Vector2(r, r)
	var sd := Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0) - r
	var t := atan2(q.y / hs.y, q.x / hs.x)
	var ph := rect.position.x * 0.37 + rect.position.y * 0.61
	var wob := 3.0 * sin(3.0 * t + ph) + 1.8 * sin(5.0 * t + ph * 1.7) \
			+ 0.9 * sin(9.0 * t + ph * 2.3)
	var rim := 9.0 + 2.5 * sin(4.0 * t + ph * 0.5)
	return Vector2(sd + wob, rim)


## Göleti zemin görüntüsüne satır satır boyar: su dokusu ve kum dokusu
## aralık olarak kopyalanır; kıyıda 1 px köpük (su içi), 1 px ıslak kum ve
## kumun dışında 1 px koyu çim çizgisi (yol saçağı gibi). Sunnyside paleti.
static func _paint_pond(img: Image, rect: Rect2, water: Image, sands: Array) -> void:
	var foam := Color8(108, 205, 232)
	var wet := Color8(204, 146, 98)
	var edge := Color8(70, 130, 78)
	var rows := _pond_rows(rect)
	# Dünya ızgarasına hizalı su ve kum dokusu (gölet alanı kadar).
	var area := Rect2i(rect.grow(16.0))
	area.position = area.position / 16 * 16
	area.size = (area.size / 16 + Vector2i(2, 2)) * 16
	var wimg := Image.create_empty(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	var simg := Image.create_empty(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	for ty in range(0, area.size.y, 16):
		for tx in range(0, area.size.x, 16):
			var cell := (area.position + Vector2i(tx, ty)) / 16
			wimg.blit_rect(water, Rect2i(0, 0, 16, 16), Vector2i(tx, ty))
			var si: Image = sands[(cell.x + cell.y) % sands.size()]
			simg.blit_rect(si, Rect2i(0, 0, 16, 16), Vector2i(tx, ty))
	var none := [0, -1, 0, -1]
	for yv in rows:
		var y: int = yv
		var r: Array = rows[y]
		var up: Array = rows.get(y - 1, none)
		var dn: Array = rows.get(y + 1, none)
		var sl: int = r[2]
		var sr: int = r[3]
		img.blit_rect(simg, Rect2i(sl - area.position.x, y - area.position.y, sr - sl + 1, 1),
				Vector2i(sl, y))
		# Kumun dış çizgisi: yanlarda 1 px, üst/alt komşu satırın taşan kısmı.
		_span(img, y, sl - 1, sl - 1, edge)
		_span(img, y, sr + 1, sr + 1, edge)
		var wl: int = r[0]
		var wr: int = r[1]
		if wr >= wl:
			img.blit_rect(wimg, Rect2i(wl - area.position.x, y - area.position.y, wr - wl + 1, 1),
					Vector2i(wl, y))
			# Islak kum: suyun hemen yanı; köpük: suyun kıyıya değen pikselleri.
			_span(img, y, wl - 1, wl - 1, wet)
			_span(img, y, wr + 1, wr + 1, wet)
			_span(img, y, wl, wl, foam)
			_span(img, y, wr, wr, foam)
			for nb in [up, dn]:
				# Bu satırda su, komşuda değil -> köpük.
				_span_diff(img, y, wl + 1, wr - 1, nb[0], nb[1], foam)
		for nb in [up, dn]:
			# Bu satırda kum (su değil), komşuda su -> ıslak kum.
			if nb[1] >= nb[0]:
				var a := maxi(nb[0], sl)
				var b := mini(nb[1], sr)
				_span_diff(img, y, a, b, wl, wr, wet)
	# Kumun üst/alt dış çizgisi: kum satırının hemen üstü/altı, komşuda kum yoksa.
	for yv in rows:
		var y: int = yv
		var r: Array = rows[y]
		for dy in [-1, 1]:
			var nb: Array = rows.get(y + dy, none)
			_span_diff(img, y + dy, r[2], r[3], nb[2], nb[3], edge)


## y satırında [a, b] aralığını boyar.
static func _span(img: Image, y: int, a: int, b: int, col: Color) -> void:
	if b < a or y < 0 or y >= img.get_height():
		return
	a = maxi(a, 0)
	b = mini(b, img.get_width() - 1)
	if b >= a:
		img.fill_rect(Rect2i(a, y, b - a + 1, 1), col)


## [a, b] aralığının [c, d] dışında kalan kısmını boyar (c > d ise hepsini).
static func _span_diff(img: Image, y: int, a: int, b: int, c: int, d: int, col: Color) -> void:
	if b < a:
		return
	if d < c:
		_span(img, y, a, b, col)
		return
	_span(img, y, a, mini(b, c - 1), col)
	_span(img, y, maxi(a, d + 1), b, col)


## Dokunun piksel kopyası (RGBA8, önbellekli); alınamazsa null.
static func _img(tex: Texture2D) -> Image:
	if tex == null:
		return null
	var key := "img_" + tex.resource_path
	if not _cache.has(key):
		var im := tex.get_image()
		if im != null and not im.is_empty():
			im = im.duplicate()
			if im.is_compressed():
				im.decompress()
			im.convert(Image.FORMAT_RGBA8)
		else:
			im = null
		_cache[key] = im
	return _cache[key]


## Zemin çizimlerini (z sırasıyla, eşitlikte ekleme sırasıyla) tek dokuya pişirir
## ve tek Sprite2D olarak ekler. Doku pikselleri okunamazsa (ör. bazı sürücüler)
## eski yola düşer: her parça ayrı Sprite2D olur, görüntü aynı kalır.
static func _bake(parent: Node, map_size: Vector2) -> void:
	var items := _layer
	_layer = []
	items.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var water := _img(_sun("water"))
	var sands := []
	for i in 3:
		var si := _img(_sun("dirt_%d" % i))
		if si != null:
			sands.append(si)
	var ok := water != null and sands.size() == 3
	for it in items:
		if ok and it[2] == "tex" and _img(it[3]) == null:
			ok = false
	if not ok:
		for it in items:
			if it[2] == "tex":
				_sprite(parent, it[3], it[4], it[0])
		return
	var img := Image.create_empty(int(ceil(map_size.x)), int(ceil(map_size.y)), false,
			Image.FORMAT_RGBA8)
	for it in items:
		if it[2] == "tex":
			var src := _img(it[3])
			img.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(it[4]))
		else:
			_paint_pond(img, it[3], water, sands)
	var s := _sprite(parent, ImageTexture.create_from_image(img), Vector2.ZERO, -1000)
	s.name = "Ground"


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
	_layer = []
	var gt := _sun("grass_tex")
	var gx := 0.0
	while gx < map_size.x and gt != null:
		var gy := 0.0
		while gy < map_size.y:
			_ground(gt, Vector2(gx, gy), -1000)
			gy += 64.0
		gx += 64.0

	var dirt := {}
	var ponds := []
	var occ := {}
	_hard_cells = dirt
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
				ponds.append(Rect2(cmd[1] * CELL, cmd[2] * CELL, cmd[3] * CELL, cmd[4] * CELL))
				for c in _cells(cmd):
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
					if b and cmd.size() > 5:
						b.scale = Vector2.ONE * float(cmd[5])
					_block_foot(parent, Vector2(cmd[1], cmd[2]), 18.0, 8.0)
				else:
					_sun_foot(parent, "bush_%d" % (int(cmd[3]) % BUSH_N), Vector2(cmd[1], cmd[2]))
					_block_foot(parent, Vector2(cmd[1], cmd[2]), 14.0, 8.0)
			"chair":
				var chair: Sprite2D = _sun_foot(parent, "chair", Vector2(cmd[1], cmd[2]))
				if chair and cmd.size() > 3 and cmd[3]:
					chair.flip_h = true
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
	for pr in ponds:
		_pond(parent, pr)
	_tufts(parent, occ, cols, rows)
	_border_trees(parent, map_size, gaps)
	_border_walls(parent, map_size)
	_bake(parent, map_size)


## Yan yana `n` karelik şeritten SpriteFrames; aynı doku + hız için tek kopya
## paylaşılır (her ağaç kendi kopyasını kurmasın).
static func _frames(name: String, n: int, fps: float) -> SpriteFrames:
	var key := "sf_%s_%d_%s" % [name, n, fps]
	if _cache.has(key):
		return _cache[key]
	var tex := _sun(name)
	var sf: SpriteFrames = null
	if tex != null:
		var fw := tex.get_width() / float(n)
		sf = SpriteFrames.new()
		sf.set_animation_speed("default", fps)
		for i in n:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * fw, 0, fw, tex.get_height())
			at.filter_clip = true
			sf.add_frame("default", at)
	_cache[key] = sf
	return sf


## Yan yana 4 karelik şeritten animasyonlu süs (fıskiye gibi).
static func _strip(parent: Node, name: String, foot: Vector2, fps: float) -> void:
	var tex := _sun(name)
	if tex == null:
		return
	var fw := tex.get_width() / 4.0
	var sf := _frames(name, 4, fps)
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
				out.append(["bench", c[1], c[2], "bench", c[3] if c.size() > 3 else false,
					c[4] if c.size() > 4 else 1.0])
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
## Opsiyonel 4. değer (["table", cx, cy, ölçek]) bankların boyunu küçültür.
static func _table(parent: Node, cmd: Array) -> void:
	var foot := Vector2(int(cmd[1]) * CELL + 16, int(cmd[2]) * CELL + 18)
	var k := float(cmd[3]) if cmd.size() > 3 else 1.0
	_sun_foot(parent, "stool", foot)
	var left: Sprite2D = _sun_foot(parent, "bench", foot + Vector2(-30 * k, 16 * k))
	if left:
		left.flip_h = true
		left.scale = Vector2.ONE * k
	var right: Sprite2D = _sun_foot(parent, "bench", foot + Vector2(30 * k, 16 * k))
	if right:
		right.scale = Vector2.ONE * k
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
	var sf := _frames("windmill", 9, 8.0)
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
	var sf := _frames(name, 4, 3.0 + float(kind % 3))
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


## Kenarlara sık ağaç sırası dizer. Üst sıra, kuzey kapısı boşluğu bırakır.
static func _border_trees(parent: Node, map_size: Vector2, gaps: Array) -> void:
	var cluster := _sun("tree_cluster")
	if cluster != null:
		var cw := float(cluster.get_width())
		var x := -cw * 0.5
		while x < map_size.x + cw:
			if not _overlaps_gap(gaps, 2, x - cw * 0.5, x + cw * 0.5):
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


static func _overlaps_gap(gaps: Array, side: int, start: float, end: float) -> bool:
	for g in gaps:
		if g[0] == side and end > g[1] * UNIT and start < (g[1] + g[2]) * UNIT:
			return true
	return false
