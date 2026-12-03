extends Area2D

## JSON'dan beslenen NPC. Oyuncu yaklaşınca "E" balonu çıkar,
## E'ye basınca DialogueBox açılır. Diyalog bitince mini oyun açılır,
## kazanılırsa ipucu deftere yazılır.

@export_file("*.json") var data_path: String = ""
@export var fallback_name: String = "NPC"

var data: Dictionary = {}
var _player_near := false
var _gave_clue := false
var _cooldown := 0.0
var _busy := false

@onready var bubble: Label = $Bubble
@onready var anim: AnimatedSprite2D = $Anim


func _ready() -> void:
	add_to_group("npc")
	bubble.hide()
	if data_path != "":
		_load_json()
	if data.is_empty():
		data = {"id": name, "name": fallback_name, "dialogue": ["..."], "clue": ""}

	_load_frames()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _load_frames() -> void:
	var id := str(data.get("id", ""))
	var path := "res://art/characters/%s_frames.tres" % id
	if ResourceLoader.exists(path):
		anim.sprite_frames = load(path)
		anim.play("idle_down")


func _load_json() -> void:
	var f := FileAccess.open(data_path, FileAccess.READ)
	if f == null:
		push_error("NPC JSON açılamadı: %s" % data_path)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		data = parsed
	else:
		push_error("NPC JSON geçersiz: %s" % data_path)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = true
		bubble.text = "E"
		bubble.show()
		_face_towards(body)


func _face_towards(body: Node2D) -> void:
	var d := body.global_position - global_position
	var facing := "down"
	if absf(d.x) > absf(d.y):
		facing = "right" if d.x > 0.0 else "left"
	else:
		facing = "down" if d.y > 0.0 else "up"
	anim.play("idle_" + facing)


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = false
		bubble.hide()


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if not _player_near:
		return
	if GameState.ui_blocking or _cooldown > 0.0 or _busy:
		return
	if Input.is_action_just_pressed("interact"):
		speak()


func speak() -> void:
	var box := get_tree().get_first_node_in_group("dialogue_box")
	GameState.mark_talked(str(data.get("id", name)))
	if box:
		box.start(self, str(data.get("name", fallback_name)), data.get("dialogue", []))


## DialogueBox, konuşma kapanınca çağırır.
func on_dialogue_finished() -> void:
	# Aynı E basışının diyalogu yeniden açmasını engelle
	_cooldown = 0.25
	if _gave_clue or _busy:
		return
	_run_minigame()


## JSON'daki mini oyunu açar, kazanılırsa ipucunu verir.
## Mini oyun yoksa ya da açılamazsa GDD'deki yedek davranış: ipucu doğrudan verilir.
func _run_minigame() -> void:
	_busy = true
	var path := str(data.get("minigame", ""))
	var success := true

	if path != "" and ResourceLoader.exists(path):
		var mg_data: Dictionary = data.get("minigame_data", {})
		var mg = MiniGames.spawn(path, mg_data)
		if mg != null:
			success = await mg.finished

	_busy = false
	if success:
		_grant_clue()
	else:
		_cooldown = 0.5
		var box := get_tree().get_first_node_in_group("dialogue_box")
		if box:
			box.start(self, str(data.get("name", fallback_name)),
				["Görevi tamamlamadan ipucu veremem."])


func _grant_clue() -> void:
	if _gave_clue:
		return
	var clue := str(data.get("clue", ""))
	if clue == "":
		return

	_gave_clue = true
	var is_red := bool(data.get("is_red_herring", false))
	GameState.add_clue(str(data.get("id", name)), clue, is_red)

	var box := get_tree().get_first_node_in_group("dialogue_box")
	if box:
		var suffix := " (şüpheli...)" if is_red else ""
		box.start(self, "Defter", ["Deftere yazıldı: " + clue + suffix])
