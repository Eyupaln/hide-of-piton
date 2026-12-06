extends Area2D

## Bölge kapısı. Oyuncu alana girince hedef sahneye geçer.
## `requires_unlock` ise arka bahçe kapısı gibi davranır: kilit açılmadan geçirmez.

@export_file("*.tscn") var target_scene := ""
@export var spawn_position := Vector2.ZERO
@export var requires_unlock := false
@export var label_text := "→"
@export var locked_message := "Kapı kilitli. Önce 5 doğru ipucu toplamalısın."
@export_enum("right", "down", "left", "up") var direction := "right"

var _inside := false


func _ready() -> void:
	add_to_group("zone_exit")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	EventBus.backyard_unlocked.connect(_refresh_visual)
	_build_visual()


## Kilit açıldığında ok rengini tazele (bölgeden çıkmadan).
func _refresh_visual() -> void:
	var arrow := get_node_or_null("Visual/Arrow")
	if arrow:
		arrow.color = Color(0.96, 0.90, 0.55, 0.55)


func _build_visual() -> void:
	var locked := requires_unlock and not GameState.backyard_unlocked
	var color := Color(0.85, 0.32, 0.30, 0.55) if locked else Color(0.96, 0.90, 0.55, 0.55)

	var n := Node2D.new()
	n.name = "Visual"
	n.z_index = int(global_position.y)
	n.rotation = -PI * 0.5 if direction == "up" else PI * 0.5 if direction == "down" else 0.0
	n.scale.x = -1.0 if direction == "left" else 1.0
	add_child(n)

	var arrow := Polygon2D.new()
	arrow.name = "Arrow"
	arrow.polygon = PackedVector2Array([
		Vector2(-14, -11), Vector2(6, -11), Vector2(6, -4),
		Vector2(17, 0), Vector2(6, 4), Vector2(6, 11), Vector2(-14, 11),
	])
	arrow.color = color
	n.add_child(arrow)

	var label := Label.new()
	label.text = label_text
	label.position = Vector2(-70, -28)
	label.size = Vector2(140, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(label)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player") or _inside:
		return
	_inside = true

	if requires_unlock and not GameState.backyard_unlocked:
		var box := get_tree().get_first_node_in_group("dialogue_box")
		if box:
			box.start(self, "Kapı", [locked_message])
		return

	ZoneManager.change_zone(target_scene, spawn_position)


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_inside = false
