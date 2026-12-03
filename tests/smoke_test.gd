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
	await _check_characters()
	await _check_ui()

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


func _check_characters() -> void:
	var ids: Array[String] = ["player"]
	for i in range(1, 13):
		ids.append("npc_%02d" % i)

	var anims := [
		"idle_down", "walk_down", "idle_right", "walk_right",
		"idle_up", "walk_up", "idle_left", "walk_left",
	]
	for id in ids:
		var path := "res://art/characters/%s_frames.tres" % id
		if not ResourceLoader.exists(path):
			_fail("Karakter frames yok: %s" % path)
			continue
		var sf: SpriteFrames = load(path)
		if sf.get_animation_names().size() != 8:
			_fail("%s: 8 animasyon bekleniyordu, %d bulundu" % [id, sf.get_animation_names().size()])
		for anim in anims:
			if not sf.has_animation(anim):
				_fail("%s: %s animasyonu yok" % [id, anim])
			elif sf.get_frame_count(anim) != 4:
				_fail("%s/%s: 4 kare bekleniyordu" % [id, anim])


func _check_ui() -> void:
	var ui = load("res://scenes/ui/game_ui.tscn").instantiate()
	add_child(ui)
	await get_tree().process_frame

	var journal = get_tree().get_first_node_in_group("journal")
	if journal == null:
		_fail("Journal grubu yok")
	else:
		journal.open()
		await get_tree().process_frame
		if not journal._open:
			_fail("Defter açılmadı")
		journal.close()

	if get_tree().get_first_node_in_group("dialogue_box") == null:
		_fail("DialogueBox grubu yok")

	ui.queue_free()
	await get_tree().process_frame
