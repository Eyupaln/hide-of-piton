extends Area2D

## JSON'dan beslenen NPC. Oyuncu yaklaşınca "E" balonu çıkar,
## E'ye basınca DialogueBox açılır. Diyalog bitince ipucu deftere yazılır.
##
## Mini oyun henüz bağlı değil; GDD'deki yedek davranış uygulanıyor:
## hata/mini oyun yoksa NPC ipucunu doğrudan verir.

@export_file("*.json") var data_path: String = ""
@export var fallback_name: String = "NPC"

var data: Dictionary = {}
var _player_near := false
var _gave_clue := false
var _cooldown := 0.0

@onready var bubble: Label = $Bubble


func _ready() -> void:
	add_to_group("npc")
	bubble.hide()
	if data_path != "":
		_load_json()
	if data.is_empty():
		data = {"id": name, "name": fallback_name, "dialogue": ["..."], "clue": ""}

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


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


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = false
		bubble.hide()


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if not _player_near:
		return
	if GameState.ui_blocking or _cooldown > 0.0:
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
	if _gave_clue:
		return
	var clue := str(data.get("clue", ""))
	if clue == "":
		return

	_gave_clue = true
	GameState.add_clue(
		str(data.get("id", name)),
		clue,
		bool(data.get("is_red_herring", false))
	)

	var box := get_tree().get_first_node_in_group("dialogue_box")
	if box:
		var suffix := " (şüpheli...)" if bool(data.get("is_red_herring", false)) else ""
		box.start(self, "Defter", ["Deftere yazıldı: " + clue + suffix])
