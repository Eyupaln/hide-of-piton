extends Node

## Headless duman testi:
##   godot --headless --path . tests/smoke_test.tscn
## 12 NPC JSON'unu, 4 mini oyun sahnesini ve quiz başarı akışını doğrular.

var failures := 0


func _ready() -> void:
	await get_tree().process_frame
	await _check_npc_data()
	await _check_minigames()
	await _check_quiz_success()

	print("\n=== SMOKE %s (%d hata) ===" % ["OK" if failures == 0 else "FAIL", failures])
	get_tree().quit(0 if failures == 0 else 1)


func _fail(msg: String) -> void:
	failures += 1
	push_error(msg)


func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		_fail("JSON açılamadı: %s" % path)
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}


func _check_npc_data() -> void:
	var npc_scene: PackedScene = load("res://scenes/npc/npc.tscn")
	for i in range(1, 13):
		var path := "res://data/npc_%02d.json" % i
		var npc = npc_scene.instantiate()
		npc.data_path = path
		add_child(npc)
		await get_tree().process_frame
		if npc.data.is_empty():
			_fail("NPC verisi yüklenemedi: %s" % path)
		else:
			for key in ["id", "name", "zone", "dialogue", "minigame", "clue"]:
				if not npc.data.has(key):
					_fail("%s içinde '%s' yok" % [path, key])
			if str(npc.data.get("clue", "")) == "":
				_fail("İpucu boş: %s" % path)
			if not ResourceLoader.exists(str(npc.data.get("minigame", ""))):
				_fail("Mini oyun sahnesi yok: %s" % npc.data.get("minigame"))
		npc.queue_free()
		await get_tree().process_frame


func _check_minigames() -> void:
	var cases := [
		["res://minigames/quiz.tscn", "res://data/npc_02.json"],
		["res://minigames/matching.tscn", "res://data/npc_06.json"],
		["res://minigames/click_find.tscn", "res://data/npc_09.json"],
		["res://minigames/choice.tscn", "res://data/npc_12.json"],
	]
	for c in cases:
		var npc_data := _read_json(c[1])
		var mg = load(c[0]).instantiate()
		mg.data = npc_data.get("minigame_data", {})
		add_child(mg)
		await get_tree().process_frame
		if mg.feedback == null:
			_fail("Mini oyun arayüzü kurulamadı: %s" % c[0])
		mg._close(false)
		await get_tree().process_frame


func _check_quiz_success() -> void:
	var npc_data := _read_json("res://data/npc_02.json")
	var mg = load("res://minigames/quiz.tscn").instantiate()
	mg.data = npc_data.get("minigame_data", {})
	var got := [null]
	mg.finished.connect(func(success: bool) -> void: got[0] = success)
	add_child(mg)
	await get_tree().process_frame

	var correct := int(mg.data.get("correct", 0))
	await mg._answer(correct, correct)
	await get_tree().process_frame

	if got[0] != true:
		_fail("Quiz doğru cevapta finished(true) göndermedi")
	if GameState.ui_blocking:
		_fail("Mini oyun kapandıktan sonra ui_blocking açık kaldı")
