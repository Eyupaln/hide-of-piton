extends CharacterBody2D

## Telsiz ekibinden biri (Musa, Mehemmed, Aysel, Kenan, Halit, Bilal), sahada.
## Evinin çevresinde gezinir. Oyuncu yaklaşınca durur, ona döner, E ile konuşulur.
## Mini oyun ya da ipucu yok: telsizde söylediğini yüz yüze anlatır.
##
## Veri, telsiz kaydıyla aynı dosyada (data/radio_TX.json):
##   "field": {
##     "zone": "entrance",              (zone_entrance.tscn)
##     "pos": [x, y],
##     "before": ["..."],               (telsiz mesajı henüz gelmediyse)
##     "after":  ["..."]                (geldiyse: ne dediğini hatırlatır)
##   }
## Satırlarda {ipucu} = sağlam ipucu sayısı, {kalan} = kapıya kalan ipucu,
## {kapi} = kapının durumu (tam cümle), {musa} = oyuncunun adı.

const SPEED := 22.0
const WANDER_RADIUS := 34.0

var data: Dictionary = {}
var home := Vector2.ZERO

var _anim: AnimatedSprite2D
var _key_icon: Sprite2D
var _player_near := false
var _cooldown := 0.0
var _target := Vector2.ZERO
var _pause := 0.0
var _walk_time := 0.0
var _facing := "down"


## Bölge kurulurken çağrılır (zone.gd).
func setup(radio_data: Dictionary, pos: Vector2) -> void:
	data = radio_data
	home = pos
	position = pos
	name = "Team_%s" % str(data.get("speaker", "Ekip"))


func _ready() -> void:
	add_to_group("team")
	# Duvarlara çarpar ama oyuncunun yolunu kesmez (kimse onu itemez, o da kimseyi).
	collision_layer = 0
	collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 6)
	col.shape = shape
	col.position = Vector2(0, -2)
	add_child(col)

	_anim = AnimatedSprite2D.new()
	_anim.offset = Vector2(0, -12)
	var frames := "res://art/characters/team_%s_frames.tres" % _team_id()
	if ResourceLoader.exists(frames):
		_anim.sprite_frames = load(frames)
	add_child(_anim)
	_play_dir("idle_", "down")

	var detect := Area2D.new()
	var dcol := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 22.0
	dcol.shape = circle
	detect.add_child(dcol)
	add_child(detect)
	detect.body_entered.connect(_on_body_entered)
	detect.body_exited.connect(_on_body_exited)

	_key_icon = Sprite2D.new()
	_key_icon.texture = Controls.interact_icon()
	_key_icon.position = Vector2(0, -45)
	_key_icon.z_index = 4096
	_key_icon.hide()
	add_child(_key_icon)

	NameTag.make(self, str(data.get("speaker", "Ekip")), NameTag.TEAM_COLOR)
	_pause = randf_range(0.5, 2.0)
	_target = home


## "radio_T3" -> "T3"
func _team_id() -> String:
	return str(data.get("id", "")).trim_prefix("radio_")


## Diyalog kutusundaki ad: "Aysel · Veteriner".
func display_name() -> String:
	var n := str(data.get("speaker", "Ekip"))
	var role := str(data.get("role", ""))
	return n if role == "" else "%s · %s" % [n, role]


func _physics_process(delta: float) -> void:
	z_index = int(position.y)
	_cooldown = maxf(0.0, _cooldown - delta)

	if _player_near or GameState.ui_blocking:
		velocity = Vector2.ZERO
		if _player_near and not GameState.ui_blocking and _cooldown <= 0.0 \
				and Input.is_action_just_pressed("interact"):
			speak()
		if not _player_near:
			_play_dir("idle_", _facing)
		return
	_wander(delta)


func _wander(delta: float) -> void:
	if _pause > 0.0:
		_pause -= delta
		_play_dir("idle_", _facing)
		if _pause <= 0.0:
			var a := randf() * TAU
			_target = home + Vector2(cos(a), sin(a)) * randf_range(10.0, WANDER_RADIUS)
			_walk_time = 0.0
		return

	var to := _target - position
	_walk_time += delta
	if to.length() < 2.0 or _walk_time > 4.0:
		_pause = randf_range(1.0, 3.0)
		return
	velocity = to.normalized() * SPEED
	move_and_slide()
	if get_slide_collision_count() > 0:
		_pause = randf_range(0.6, 1.5)   # bir şeye çarptı: dur, sonra başka yöne
		_target = home
	_facing = _dir_of(velocity)
	_play_dir("walk_", _facing)


func _dir_of(v: Vector2) -> String:
	if absf(v.x) > absf(v.y):
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y > 0.0 else "up"


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = true
		_key_icon.show()
		_face(body)


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = false
		_key_icon.hide()
		_pause = randf_range(1.0, 2.0)   # oyuncu gidince hemen kaçmasın


func _face(body: Node2D) -> void:
	_facing = _dir_of(body.global_position - global_position)
	_play_dir("idle_", _facing)


## Telsiz mesajı geldiyse onu hatırlatır, gelmediyse kendi işinden bahseder.
func lines() -> Array:
	var field: Dictionary = data.get("field", {})
	var key := "after" if Radio.has_played(str(data.get("id", ""))) else "before"
	var out: Array = []
	for l in field.get(key, ["..."]):
		out.append(_fill(str(l)))
	return out


func _fill(s: String) -> String:
	var n := GameState.true_clue_count()
	var kalan := maxi(0, GameState.REQUIRED_CLUES - n)
	var kapi := "Arka bahçe kapısı açık; gerisi sende." if GameState.backyard_unlocked \
		else "Arka bahçe kapısı için %d ipucu daha lazım." % kalan
	return s.replace("{ipucu}", str(n)) \
		.replace("{kalan}", str(kalan)) \
		.replace("{kapi}", kapi) \
		.replace("{musa}", GameState.PLAYER_NAME)


func speak() -> void:
	var box := get_tree().get_first_node_in_group("dialogue_box")
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player:
		_face(player)
	if box:
		box.start(self, display_name(), lines())


func on_dialogue_finished() -> void:
	_cooldown = 0.25


func on_dialogue_cancelled() -> void:
	_cooldown = 0.25


## Karakter sayfasının 4. satırı gerçek "sol" değil; sola bakış = sağın aynası.
func _play_dir(prefix: String, dir: String) -> void:
	if _anim == null or _anim.sprite_frames == null:
		return
	_anim.flip_h = dir == "left"
	var name_ := prefix + ("right" if dir == "left" else dir)
	if _anim.animation != name_ or not _anim.is_playing():
		_anim.play(name_)


## Diyalog kutusundaki portre: art/portraits/team_TX.png
func portrait_id() -> String:
	return "team_" + _team_id()
