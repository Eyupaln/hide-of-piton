extends "res://scenes/zones/greenhouse_zone.gd"

const INTERIOR := "res://scenes/zones/greenhouse_interior.tscn"
const CORRIDOR_ART := "res://art/ai_in/sera_corridor.png"


func _build() -> void:
	_add_background(CORRIDOR_ART, Color(0.08, 0.17, 0.13))
	if not _using_generated_art:
		_add_rect(Vector2(24, 224), Vector2(720, 104), Color(0.29, 0.20, 0.14), -10)
		_add_rect(Vector2(38, 238), Vector2(690, 76), Color(0.48, 0.33, 0.22), -5)
		_add_rect(Vector2(752, 54), Vector2(178, 194), Color(0.48, 0.33, 0.22), -5)
		for x in range(70, 720, 38):
			_add_rect(Vector2(x, 274), Vector2(2, 4), Color(0.31, 0.21, 0.15, 0.8), -2)

	var wall_color := Color(0.18, 0.12, 0.09)
	_add_boundary(Vector2(390, 230), Vector2(700, 20), wall_color)
	_add_boundary(Vector2(390, 320), Vector2(700, 20), wall_color)
	_add_boundary(Vector2(12, 155), Vector2(24, 150), wall_color)
	_add_boundary(Vector2(12, 390), Vector2(24, 140), wall_color)
	_add_boundary(Vector2(840, 40), Vector2(180, 18), wall_color)
	_add_boundary(Vector2(930, 150), Vector2(18, 220), wall_color)
	_add_boundary(Vector2(770, 250), Vector2(40, 18), wall_color)
	_add_boundary(Vector2(900, 250), Vector2(60, 18), wall_color)

	add_exit(Vector2(30, 270), Vector2(60, 130), INTERIOR,
			Vector2(480, 450), "SERA ODASI  ←", false, "left")
	_add_python_discovery(Vector2(830, 180))
