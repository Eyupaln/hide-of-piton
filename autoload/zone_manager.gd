extends Node

## Bölgeler arası geçişi yönetir: kararma, sahne değişimi, doğuş noktası.
## Bir kapı `ZoneManager.change_zone(hedef, konum)` çağırır; yeni sahne
## `ZoneManager.consume_spawn(varsayilan)` ile nerede doğacağını öğrenir.

var spawn_point := Vector2.ZERO

var _has_spawn := false
var _busy := false
var _fade: ColorRect


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)


func change_zone(scene_path: String, spawn: Vector2) -> void:
	if _busy or scene_path == "":
		return
	_busy = true
	spawn_point = spawn
	_has_spawn = true
	GameState.ui_blocking = true

	var fade_in := create_tween()
	fade_in.tween_property(_fade, "modulate:a", 1.0, 0.22)
	await fade_in.finished

	var err := get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("Bölge açılamadı: %s" % scene_path)
		_has_spawn = false
		_busy = false
		GameState.ui_blocking = false
		return

	await get_tree().process_frame

	var fade_out := create_tween()
	fade_out.tween_property(_fade, "modulate:a", 0.0, 0.22)
	await fade_out.finished

	GameState.ui_blocking = false
	_busy = false


## Yeni sahne doğuş noktasını bir kez alır.
func consume_spawn(default: Vector2) -> Vector2:
	if _has_spawn:
		_has_spawn = false
		return spawn_point
	return default


## Testler için.
func is_busy() -> bool:
	return _busy


func reset() -> void:
	_has_spawn = false
	spawn_point = Vector2.ZERO
