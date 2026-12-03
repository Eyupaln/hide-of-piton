extends CharacterBody2D

## WASD hareket. Diyalog açıkken (GameState.ui_blocking) oyuncu durur.

const SPEED := 60.0

@onready var sprite: Node2D = $Body


func _physics_process(_delta: float) -> void:
	if GameState.ui_blocking:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * SPEED
	move_and_slide()

	# Yürürken hafif zıplama hissi (yer tutucu animasyon)
	if dir.length_squared() > 0.01:
		sprite.position.y = sin(Time.get_ticks_msec() / 90.0) * 1.0
	else:
		sprite.position.y = 0.0
