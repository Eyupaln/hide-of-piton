extends "res://minigames/minigame_base.gd"

## JSON: { "prompt": "...", "target": [0.72, 0.41] }
## Sahnedeki doğru noktayı tıkla. Görsel asset gelene kadar sahne kodla çizilir.

const HIT_RADIUS := 24.0

var _play: Control
var _target := Vector2(0.5, 0.5)
var _misses := 0


func _build() -> void:
	var t: Array = data.get("target", [0.5, 0.5])
	if t.size() >= 2:
		_target = Vector2(float(t[0]), float(t[1]))

	var v := _panel("Mini Oyun · Gözlem", str(data.get("prompt", "Doğru noktayı bul.")))
	var hint := str(data.get("image_hint", ""))
	if hint != "":
		_label(v, hint, 10, Color(0.72, 0.78, 0.7))

	_play = Control.new()
	_play.custom_minimum_size = Vector2(340, 170)
	_play.clip_contents = true
	_play.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(_play)

	_play.draw.connect(_draw_scene)
	_play.gui_input.connect(_on_click)
	_play.queue_redraw()

	feedback = _footer(v)


func _draw_scene() -> void:
	var w := _play.size.x
	var h := _play.size.y

	_play.draw_rect(Rect2(0, 0, w, h), Color(0.45, 0.65, 0.4))
	_play.draw_rect(Rect2(0, h * 0.6, w, h * 0.4), Color(0.56, 0.46, 0.33))

	for i in 5:
		var x := w * (0.08 + i * 0.17)
		_play.draw_circle(Vector2(x, h * 0.56), 13.0, Color(0.25, 0.47, 0.26))
		_play.draw_circle(Vector2(x + 4, h * 0.52), 9.0, Color(0.3, 0.55, 0.3))

	# Sera
	_play.draw_rect(Rect2(w * 0.72, h * 0.14, w * 0.2, h * 0.3), Color(0.6, 0.85, 0.92, 0.85))
	_play.draw_line(Vector2(w * 0.72, h * 0.14), Vector2(w * 0.82, h * 0.06), Color(0.9, 0.95, 1, 0.8), 2.0)

	# Kafes
	_play.draw_rect(Rect2(w * 0.09, h * 0.18, w * 0.17, h * 0.22), Color(0.72, 0.72, 0.78))
	for i in 4:
		var gx := w * (0.1 + i * 0.04)
		_play.draw_line(Vector2(gx, h * 0.18), Vector2(gx, h * 0.4), Color(0.45, 0.45, 0.5), 1.0)


func _on_click(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null:
		return
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return

	var p: Vector2 = mb.position
	var hit := _target * _play.size
	if p.distance_to(hit) <= HIT_RADIUS:
		_ok("Buldun!")
		await get_tree().create_timer(0.3).timeout
		_close(true)
	else:
		_misses += 1
		_fail("Burada değil. Deneme: %d" % _misses)
