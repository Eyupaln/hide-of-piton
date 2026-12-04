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
## Mini oyun kaybedilip/kapatılınca gösterilen mesaj kapanırken mini oyun
## yeniden açılmasın diye. Oyuncu tekrar E'ye basınca yeniden dener.
var _skip_minigame_once := false

@onready var bubble: Label = $Bubble
@onready var anim: AnimatedSprite2D = $Anim

## Başın üstündeki durum işareti: "!" = henüz ipucu alınmadı.
var _status: Label
var _key_icon: Sprite2D
var _t := 0.0


func _ready() -> void:
	add_to_group("npc")
	z_index = int(global_position.y)
	bubble.hide()
	if data_path != "":
		_load_json()
	if data.is_empty():
		data = {"id": name, "name": fallback_name, "dialogue": ["..."], "clue": ""}

	_load_frames()
	_add_body()
	# Bölgeden çıkıp dönünce NPC sahnesi yeniden kurulur; ipucu GameState'te.
	_gave_clue = GameState.collected_clues.has(_id())
	_make_markers()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


## Oyuncu NPC'nin içinden geçmesin diye ayaklarına küçük bir engel.
func _add_body() -> void:
	var body := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 6)
	col.shape = shape
	col.position = Vector2(0, -2)
	body.add_child(col)
	add_child(body)


## Diyalog kutusunda görünen ad: "Müseyip · Simitçi".
func display_name() -> String:
	var n := str(data.get("name", fallback_name))
	var role := str(data.get("role", ""))
	return n if role == "" else "%s · %s" % [n, role]


func _id() -> String:
	return str(data.get("id", name))


func _make_markers() -> void:
	bubble.text = ""
	NameTag.make(self, str(data.get("name", fallback_name)))
	_key_icon = Sprite2D.new()
	_key_icon.texture = Controls.interact_icon()
	_key_icon.position = Vector2(0, -45)
	_key_icon.z_index = 4096
	_key_icon.hide()
	add_child(_key_icon)

	_status = Label.new()
	_status.text = "!"
	_status.position = Vector2(-6, -56)
	_status.size = Vector2(12, 14)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", Color(1, 0.84, 0.3))
	_status.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.02))
	_status.add_theme_constant_override("outline_size", 4)
	_status.z_index = 4096
	add_child(_status)
	_update_markers()


func _update_markers() -> void:
	if _status == null:
		return
	_status.visible = not _gave_clue and not _player_near
	_key_icon.visible = _player_near


func _process(delta: float) -> void:
	if _status and _status.visible:
		_t += delta
		_status.position.y = -56.0 + roundf(sin(_t * 4.0) * 1.5)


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
		_update_markers()
		_face_towards(body)


func _face_towards(body: Node2D) -> void:
	var d := body.global_position - global_position
	var facing := "down"
	if absf(d.x) > absf(d.y):
		facing = "right" if d.x > 0.0 else "left"
	else:
		facing = "down" if d.y > 0.0 else "up"
	_play_dir("idle_", facing)


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = false
		_update_markers()
		_play_dir("idle_", "down")   # oyuncu gidince tekrar öne bak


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
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player:
		_face_towards(player)
	GameState.mark_talked(_id())
	if box == null:
		return
	if _gave_clue:
		# Tekrar konuşma: mini oyun yok, ne dediğini hatırlatır.
		box.start(self, display_name(), [
			str(data.get("after", "Bildiğimi anlattım.")),
			"(Defterde: %s)" % str(data.get("clue", "")),
		])
		return
	box.start(self, display_name(), data.get("dialogue", []))


## DialogueBox, konuşma kapanınca çağırır.
func on_dialogue_finished() -> void:
	# Aynı E basışının diyalogu yeniden açmasını engelle
	_cooldown = 0.25
	if _gave_clue or _busy:
		return
	if _skip_minigame_once:
		_skip_minigame_once = false
		return
	_run_minigame()


## Esc ile kesilen konuşma: mini oyun açılmaz, tekrar E'ye basılabilir.
func on_dialogue_cancelled() -> void:
	_cooldown = 0.25
	_skip_minigame_once = false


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
		_skip_minigame_once = true
		var box := get_tree().get_first_node_in_group("dialogue_box")
		if box:
			box.start(self, display_name(),
				["Görevi tamamlamadan ipucu veremem. Hazır olunca yine gel."])


func _grant_clue() -> void:
	if _gave_clue:
		return
	var clue := str(data.get("clue", ""))
	if clue == "":
		return

	_gave_clue = true
	_update_markers()
	var is_red := bool(data.get("is_red_herring", false))
	GameState.add_clue(str(data.get("id", name)), clue, is_red)

	var box := get_tree().get_first_node_in_group("dialogue_box")
	if box:
		box.start(self, "Defter", ["Deftere yazıldı: " + clue])


## Karakter sayfasının 4. satırı gerçek "sol" değil, arkadan çapraz bir poz;
## o yüzden sola bakış = sağa bakan karelerin yatay çevrilmişi.
func _play_dir(prefix: String, dir: String) -> void:
	anim.flip_h = dir == "left"
	var name_ := prefix + ("right" if dir == "left" else dir)
	if anim.animation != name_ or not anim.is_playing():
		anim.play(name_)


## Diyalog kutusundaki portre: art/portraits/npc_XX.png
func portrait_id() -> String:
	return _id()
