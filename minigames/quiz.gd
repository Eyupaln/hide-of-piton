extends "res://minigames/minigame_base.gd"

## JSON: { "question": "...", "options": ["a","b"], "correct": 0, "python": "opsiyonel kod" }

func _build() -> void:
	var question := str(data.get("question", "Soru"))
	var options: Array = data.get("options", [])
	var correct := int(data.get("correct", 0))

	var v := _panel("Mini Oyun Â· Soru", "", 380.0)
	var q := _label(v, question, 12)
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	if data.has("python"):
		var code := _label(v, str(data["python"]), 11, Color(0.62, 0.92, 0.72))
		code.add_theme_constant_override("line_spacing", 2)

	for i in options.size():
		var idx := i
		_button(v, str(options[i]), func() -> void: _answer(idx, correct))

	feedback = _footer(v)


func _answer(idx: int, correct: int) -> void:
	if idx == correct:
		_ok("DoÄŸru!")
		await get_tree().create_timer(0.4).timeout
		_close(true)
	else:
		_fail("YanlÄ±ÅŸ cevap, tekrar dene.")

