extends Area2D

const GENERATED_PYTHON := "res://art/ai_in/python_sleep.png"
const WALK_SHEET := "res://art/sunny/animal_python.png"

var _near := false
var _found := false
var _completed := false
var _sprite: Sprite2D
var _prompt: Label


func _ready() -> void:
	add_to_group("python_discovery")

	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 38.0
	collision.shape = shape
	add_child(collision)

	_sprite = Sprite2D.new()
	_sprite.position = Vector2(0, -12)
	_sprite.z_index = 3
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.texture = _load_python_texture()
	if _sprite.texture != null:
		var texture_size := _sprite.texture.get_size()
		var max_dimension := maxf(texture_size.x, texture_size.y)
		if max_dimension > 0.0:
			# En büyük kenar 48 px: sera odası fotoğrafı küçültüldüğü için piton da küçük kalsın.
			_sprite.scale = Vector2.ONE * clampf(48.0 / max_dimension, 0.1, 4.0)
	add_child(_sprite)

	_prompt = Label.new()
	_prompt.position = Vector2(-72, -70)
	_prompt.size = Vector2(144, 18)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 11)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.91, 0.55))
	_prompt.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.05))
	_prompt.add_theme_constant_override("outline_size", 4)
	_prompt.z_index = 4
	add_child(_prompt)
	_update_prompt()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _load_python_texture() -> Texture2D:
	if ResourceLoader.exists(GENERATED_PYTHON):
		var generated := load(GENERATED_PYTHON) as Texture2D
		if generated != null:
			return generated
		push_error("Piton görseli doku olarak yüklenemedi: %s" % GENERATED_PYTHON)

	if ResourceLoader.exists(WALK_SHEET):
		var sheet := load(WALK_SHEET) as Texture2D
		if sheet != null:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(0, 0, sheet.get_width() / 4.0, sheet.get_height())
			return atlas

	push_error("Piton görseli bulunamadı: %s veya %s" % [GENERATED_PYTHON, WALK_SHEET])
	return null


func _process(_delta: float) -> void:
	_update_prompt()


func _physics_process(_delta: float) -> void:
	if _near and not _found and not GameState.ui_blocking \
			and Input.is_action_just_pressed("interact"):
		interact()


func _update_prompt() -> void:
	if _prompt == null:
		return
	_prompt.text = Controls.hint("E", "!") if _near else "Zeytin"


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_near = true


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_near = false


func interact() -> void:
	if _found or GameState.ui_blocking:
		return
	var box := get_tree().get_first_node_in_group("dialogue_box")
	if box == null:
		push_error("Piton bulundu ancak diyalog kutusu sahnede yok.")
		return

	_found = true
	box.start(self, "Dedektif", [
		"Koridorun sonunda kıvrılıp uyuyan bir piton var...",
		"Zeytin'i buldun! Dava çözüldü.",
	])


func on_dialogue_cancelled() -> void:
	_found = false


func on_dialogue_finished() -> void:
	if _found and not _completed:
		_completed = true
		EventBus.game_won.emit()


func portrait_id() -> String:
	return "player"
