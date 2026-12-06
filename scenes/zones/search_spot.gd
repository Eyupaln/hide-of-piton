extends Area2D

## Final tahmin noktası: sera, kafe arkası, kaya havuzu.
## Arka bahçe kapısı açılınca belirir. Oyuncu yaklaşıp E'ye basar, onaylamak için
## bir kez daha basar; doğru sera tahmini iç mekâna geçirir.
## Yanlışsa bir hak gider ve bu nokta kapanır (aynı yer iki kez denenmez).

const GREENHOUSE_INTERIOR := "res://scenes/zones/greenhouse_interior.tscn"
const GREENHOUSE_ENTRY := Vector2(480, 450)

@export var location := "sera"
@export var title := "Sera"

var _near := false
var _armed := false
var _done := false
var _cooldown := 0.0
var _marker: Label
var _t := 0.0


func _ready() -> void:
	add_to_group("search_spot")
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 26.0
	col.shape = shape
	add_child(col)

	_marker = Label.new()
	_marker.text = "?"
	_marker.position = Vector2(-8, -40)
	_marker.size = Vector2(16, 16)
	_marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marker.add_theme_font_size_override("font_size", 14)
	_marker.add_theme_color_override("font_color", Color(1, 0.86, 0.35))
	_marker.add_theme_color_override("font_outline_color", Color(0.2, 0.12, 0.02))
	_marker.add_theme_constant_override("outline_size", 4)
	_marker.z_index = 4096
	add_child(_marker)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	EventBus.backyard_unlocked.connect(_update_visible)
	_update_visible()


func _active() -> bool:
	return GameState.backyard_unlocked and not _done


func _update_visible() -> void:
	_marker.visible = _active()


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if _marker.visible:
		_t += delta
		_marker.position.y = -40.0 + sin(_t * 3.0) * 2.0
		_marker.text = Controls.hint("E", "!") if _near else "?"


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_near = true


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_near = false
		_armed = false


func _physics_process(_delta: float) -> void:
	if not _near or not _active() or GameState.ui_blocking or _cooldown > 0.0:
		return
	if Input.is_action_just_pressed("interact"):
		interact()


## E basışı. İlk basış onay ister, ikincisi tahmini yapar.
func interact() -> void:
	if not _active():
		return
	var box := get_tree().get_first_node_in_group("dialogue_box")
	if not _armed:
		_armed = true
		if box:
			box.start(self, title, [
				Controls.hint("Zeytin burada mı? Emin değilsen önce defterine bak (Tab).",
					"Zeytin burada mı? Emin değilsen önce defterine bak."),
				Controls.hint("Aramak için tekrar E'ye bas.", "Aramak için büyütece tekrar dokun.")
					+ " Yanlışsa 1 tahmin hakkın gider (kalan: %d)." % GameState.guesses_left,
			])
		return

	_armed = false
	var found := GameState.try_guess(location)
	if found:
		ZoneManager.change_zone(GREENHOUSE_INTERIOR, GREENHOUSE_ENTRY)
		return
	_done = true
	_update_visible()
	if box and GameState.guesses_left > 0:
		box.start(self, title, [
			"Her yeri aradın... burada piton yok.",
			"Kalan tahmin hakkı: %d. İpuçlarını yeniden düşün." % GameState.guesses_left,
		])


## Esc ile kesilirse onay sıfırlanır.
func on_dialogue_cancelled() -> void:
	_armed = false
	_cooldown = 0.25


## DialogueBox kapanınca çağırır; aynı E basışı tekrar tetiklemesin.
func on_dialogue_finished() -> void:
	_cooldown = 0.25


## Arama noktasında konuşan dedektifin kendisi.
func portrait_id() -> String:
	return "player"
