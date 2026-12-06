extends CharacterBody2D

## WASD hareket. Diyalog açıkken (GameState.ui_blocking) oyuncu durur.
## Yön animasyonları art.tools/build_character_sheets.py tarafından üretilen
## res://art/characters/player_frames.tres içinden gelir.

const SPEED := 60.0

@onready var anim: AnimatedSprite2D = $Anim

var _facing := "down"


func _ready() -> void:
	# .tscn'deki groups alanı bazı sürümlerde/örneklemelerde düşebiliyor;
	# NPC ve kapıların oyuncuyu tanıması için grubu kodla da garanti et.
	add_to_group("player")


const STEP_INTERVAL := 0.34
var _step_t := 0.0


func _physics_process(delta: float) -> void:
	z_index = int(position.y)

	if GameState.ui_blocking:
		velocity = Vector2.ZERO
		move_and_slide()
		_play_dir("idle_", _facing)
		return

	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * SPEED
	move_and_slide()

	if dir.length_squared() > 0.01:
		_facing = _direction_name(dir)
		_play_dir("walk_", _facing)
		_update_footsteps(delta)
	else:
		_play_dir("idle_", _facing)
		_step_t = 0.0


## Yürürken, altındaki zemine göre (toprak ya da çim) adım sesi.
func _update_footsteps(delta: float) -> void:
	_step_t -= delta
	if _step_t > 0.0:
		return
	_step_t = STEP_INTERVAL
	Sfx.play("step_" + ZoneProps.surface_at(global_position))


func _direction_name(v: Vector2) -> String:
	if absf(v.x) > absf(v.y):
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y > 0.0 else "up"


## Karakter sayfasının 4. satırı gerçek "sol" değil, arkadan çapraz bir poz;
## o yüzden sola bakış = sağa bakan karelerin yatay çevrilmişi.
func _play_dir(prefix: String, dir: String) -> void:
	anim.flip_h = dir == "left"
	var name_ := prefix + ("right" if dir == "left" else dir)
	if anim.animation != name_ or not anim.is_playing():
		anim.play(name_)
