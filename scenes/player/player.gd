extends CharacterBody2D

## WASD hareket. Diyalog açıkken (GameState.ui_blocking) oyuncu durur.
## Yön animasyonları art.tools/build_character_sheets.py tarafından üretilen
## res://art/characters/player_frames.tres içinden gelir.

const SPEED := 60.0

@onready var anim: AnimatedSprite2D = $Anim

var _facing := "down"


func _physics_process(_delta: float) -> void:
	if GameState.ui_blocking:
		velocity = Vector2.ZERO
		move_and_slide()
		anim.play("idle_" + _facing)
		return

	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * SPEED
	move_and_slide()

	if dir.length_squared() > 0.01:
		_facing = _direction_name(dir)
		anim.play("walk_" + _facing)
	else:
		anim.play("idle_" + _facing)


func _direction_name(v: Vector2) -> String:
	if absf(v.x) > absf(v.y):
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y > 0.0 else "up"
