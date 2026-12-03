extends "res://minigames/minigame_base.gd"

## JSON: { "prompt": "...", "options": ["a","b","c"], "correct": 1 }
## Diyalog seçimi: doğru cevabı seç (yalan tespiti / doğru soru).

func _build() -> void:
	var prompt := str(data.get("prompt", "Doğru cevabı seç."))
	var options: Array = data.get("options", [])
	var correct := int(data.get("correct", 0))

	var v := _panel("Mini Oyun · Seçim", prompt, 400.0)

	for i in options.size():
		var idx := i
		_button(v, str(options[i]), func() -> void: _answer(idx, correct))

	feedback = _footer(v)


func _answer(idx: int, correct: int) -> void:
	if idx == correct:
		_ok("Doğru seçim.")
		await get_tree().create_timer(0.4).timeout
		_close(true)
	else:
		_fail("Bu cevap seni yanlış yöne götürür.")
