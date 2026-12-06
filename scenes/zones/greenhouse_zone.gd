extends "res://scenes/zones/zone.gd"

## Ortak yardımcılar sera içi ve koridor sahneleri için.

var _using_generated_art := false
var _solids: Node2D

## Sera fotoğrafları %50 küçültülerek gösterilir; karakter odaya göre daha büyük görünür.
## Fotoğraf haritanın ortasında kalır; duvar, kapı ve başlangıç noktaları da aynı
## oranda merkeze doğru çekilir (_s / _sz). Bahçe kapısının hedefi bu oranı kullanmaz.
const BACKGROUND_SCALE := 0.5
const ROOM_CENTER := Vector2(480, 270)


func _s(p: Vector2) -> Vector2:
	return ROOM_CENTER + (p - ROOM_CENTER) * BACKGROUND_SCALE


func _sz(sz: Vector2) -> Vector2:
	return sz * BACKGROUND_SCALE


## Sera içi hedefler (sera odası / koridor) küçültülmüş koordinatlarda; diğer bölgeler değil.
func add_exit(center: Vector2, size: Vector2, target: String, spawn: Vector2, label: String, locked := false, direction := "right") -> Area2D:
	var inside := target.contains("greenhouse")
	var sp := _s(spawn) if inside else spawn
	return super.add_exit(_s(center), _sz(size), target, sp, label, locked, direction)


func _add_background(asset_path: String, fallback_color: Color) -> void:
	_using_generated_art = false
	if ResourceLoader.exists(asset_path):
		var texture := load(asset_path) as Texture2D
		if texture != null:
			var texture_background := Sprite2D.new()
			texture_background.texture = texture
			texture_background.position = map_size * 0.5
			texture_background.scale = Vector2.ONE * BACKGROUND_SCALE
			texture_background.z_index = -100
			texture_background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(texture_background)
			_using_generated_art = true
		else:
			push_error("Sera görseli doku olarak yüklenemedi: %s" % asset_path)

	if not _using_generated_art:
		var color_background := ColorRect.new()
		color_background.position = Vector2.ZERO
		color_background.size = map_size
		color_background.color = fallback_color
		color_background.z_index = -100
		color_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(color_background)


func _add_rect(pos: Vector2, size: Vector2, color: Color, depth := 0) -> ColorRect:
	var rect := ColorRect.new()
	rect.position = pos
	rect.size = size
	rect.color = color
	rect.z_index = depth
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect


func _add_boundary(center: Vector2, size: Vector2, color: Color) -> void:
	center = _s(center)
	size = _sz(size)
	if _solids == null:
		_solids = Node2D.new()
		_solids.name = "Solids"
		add_child(_solids)

	var wall := StaticBody2D.new()
	wall.position = center
	wall.add_to_group("solid")

	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collision.shape = shape
	wall.add_child(collision)

	if not _using_generated_art:
		var half := size * 0.5
		var visual := Polygon2D.new()
		visual.polygon = PackedVector2Array([
			Vector2(-half.x, -half.y),
			Vector2(half.x, -half.y),
			Vector2(half.x, half.y),
			Vector2(-half.x, half.y),
		])
		visual.color = color
		visual.z_index = 10
		wall.add_child(visual)

	_solids.add_child(wall)


func _add_python_discovery(pos: Vector2) -> void:
	var discovery := Area2D.new()
	discovery.set_script(load("res://scenes/zones/python_discovery.gd"))
	discovery.position = _s(pos)
	add_child(discovery)
