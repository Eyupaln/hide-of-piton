extends "res://scenes/zones/greenhouse_zone.gd"

const BACKYARD := "res://scenes/zones/zone_backyard.tscn"
const CORRIDOR := "res://scenes/zones/greenhouse_corridor.tscn"
const ROOM_ART := "res://art/ai_in/sera_room.png"


func _build() -> void:
	_add_background(ROOM_ART, Color(0.10, 0.22, 0.17))
	if not _using_generated_art:
		_add_rect(Vector2(24, 24), Vector2(912, 492), Color(0.27, 0.18, 0.12), -10)
		_add_rect(Vector2(36, 36), Vector2(888, 468), Color(0.47, 0.32, 0.21), -5)
		for y in range(64, 500, 36):
			_add_rect(Vector2(40, y), Vector2(880, 2), Color(0.30, 0.21, 0.15, 0.8), -2)
		_add_rect(Vector2(340, 112), Vector2(280, 318), Color(0.23, 0.38, 0.24, 0.9), 0)
		_add_rect(Vector2(352, 124), Vector2(256, 294), Color(0.28, 0.45, 0.27, 0.9), 1)

	var wall_color := Color(0.20, 0.13, 0.10)
	_add_boundary(Vector2(12, 270), Vector2(24, 540), wall_color)
	_add_boundary(Vector2(948, 270), Vector2(24, 540), wall_color)
	_add_boundary(Vector2(220, 12), Vector2(440, 24), wall_color)
	_add_boundary(Vector2(740, 12), Vector2(440, 24), wall_color)
	_add_boundary(Vector2(220, 528), Vector2(440, 24), wall_color)
	_add_boundary(Vector2(740, 528), Vector2(440, 24), wall_color)

	add_exit(Vector2(480, 38), Vector2(180, 48), CORRIDOR,
			Vector2(80, 270), "↑  KORİDOR", false, "up")
	add_exit(Vector2(480, 502), Vector2(180, 54), BACKYARD,
			Vector2(752, 300), "BAHÇE  ↓", false, "down")
