extends Node

## Headless end-to-end gameplay test:
##   godot --headless --path . tests/e2e_flow_test.tscn

const ENTRANCE := "res://scenes/zones/zone_entrance.tscn"
const CAFE := "res://scenes/zones/zone_cafe.tscn"
const ANIMALS := "res://scenes/zones/zone_animals.tscn"
const BACKYARD := "res://scenes/zones/zone_backyard.tscn"
const GREENHOUSE_INTERIOR := "res://scenes/zones/greenhouse_interior.tscn"
const GREENHOUSE_CORRIDOR := "res://scenes/zones/greenhouse_corridor.tscn"

@onready var gs: Node = get_node("/root/GameState")
@onready var radio: Node = get_node("/root/Radio")
@onready var zm: Node = get_node("/root/ZoneManager")

var failures := 0


func _ready() -> void:
	await get_tree().process_frame
	gs.reset()
	radio.reset()
	zm.reset()

	var first: Node = load(ENTRANCE).instantiate()
	get_tree().root.add_child.call_deferred(first)
	await get_tree().process_frame
	get_tree().current_scene = first
	await get_tree().process_frame

	await _earn_clue("npc_02", true)
	if gs.true_clue_count() != 0 or gs.backyard_unlocked:
		_fail("Yanlış ipucu doğru ipucu sayıldı veya kapıyı açtı")
	await _earn_clue("npc_01", false)
	if gs.true_clue_count() != 1:
		_fail("NPC 01 ipucu doğru sayılmadı")

	await _transition_to(ANIMALS, Vector2(240, 100))
	await _transition_to(CAFE, Vector2(240, 100))
	await _transition_to(ANIMALS, Vector2(480, 450))
	await _transition_to(ENTRANCE, Vector2(480, 400))
	await _transition_to(CAFE, Vector2(96, 270))
	await _earn_clue("npc_03", false)
	await _earn_clue("npc_04", false)
	await _transition_to(ANIMALS, Vector2(480, 450))
	await _earn_clue("npc_06", false)
	if gs.true_clue_count() != 4:
		_fail("Dört doğru ipucuda sayaç beklenen değerde değil")
	await _check_locked_gate()
	await _earn_clue("npc_08", false)
	if gs.true_clue_count() != gs.REQUIRED_CLUES or not gs.backyard_unlocked:
		_fail("Beş doğru ipucu arka bahçe kapısını açmadı")
	await _transition_to(BACKYARD, Vector2(96, 270))
	await _check_winning_search()
	await _restart_and_check_reset()
	await _check_losing_searches()

	print("\n=== E2E FLOW %s (%d hata) ===" % ["OK" if failures == 0 else "FAIL", failures])
	get_tree().quit(0 if failures == 0 else 1)


func _fail(message: String) -> void:
	failures += 1
	push_error(message)


func _earn_clue(npc_id: String, expected_red: bool) -> void:
	var npc: Node = null
	for candidate in get_tree().get_nodes_in_group("npc"):
		if candidate.get_parent() == get_tree().current_scene and str(candidate.data.get("id", "")) == npc_id:
			npc = candidate
			break
	if npc == null:
		_fail("NPC bulunamadı: %s (%s)" % [npc_id, get_tree().current_scene.scene_file_path])
		return

	npc.speak()
	var box := _dialogue_box()
	if box == null or not box._active:
		_fail("%s diyaloğu açılmadı" % npc_id)
		return
	box._close()

	var minigame := await _wait_for_minigame()
	if minigame == null:
		_fail("%s mini oyunu açılmadı" % npc_id)
		return

	var script_path := str(minigame.get_script().resource_path)
	if script_path.ends_with("quiz.gd"):
		for _i in minigame.questions.size():
			minigame.answer_correct()
	elif script_path.ends_with("matching.gd"):
		for i in minigame._pairs.size():
			minigame._pick_left(i)
			minigame._pick_right(i)
	else:
		_fail("%s beklenmeyen mini oyun: %s" % [npc_id, script_path])
		return

	var got_clue := false
	for _i in 600:
		await get_tree().process_frame
		if gs.collected_clues.has(npc_id):
			got_clue = true
			break
	if not got_clue:
		_fail("%s mini oyunu tamamlandı ama ipucu verilmedi" % npc_id)
		return
	if gs.red_herrings.has(npc_id) != expected_red:
		_fail("%s kırmızı ipucu durumu beklenenden farklı" % npc_id)

	await _dismiss_dialogue()


func _wait_for_minigame() -> Node:
	for _i in 600:
		await get_tree().process_frame
		for candidate in get_tree().root.find_children("*", "CanvasLayer", true, false):
			if candidate.has_signal("finished") and not candidate.solved:
				return candidate
	return null


func _transition_to(path: String, spawn: Vector2) -> void:
	var scene := get_tree().current_scene
	var player := scene.get_node_or_null("Player")
	var exit: Node = null
	for candidate in scene.get_children():
		if candidate.is_in_group("zone_exit") and candidate.target_scene == path:
			exit = candidate
			break
	if player == null or exit == null:
		_fail("Bölge çıkışı bulunamadı: %s -> %s" % [scene.scene_file_path, path])
		return

	exit._on_body_entered(player)
	if not await _wait_scene(path):
		_fail("Bölge geçişi başarısız: %s" % path)
		return
	for _i in 600:
		if not zm.is_busy():
			break
		await get_tree().process_frame

	var new_player := get_tree().current_scene.get_node_or_null("Player")
	if new_player == null or new_player.global_position.distance_to(spawn) > 1.0:
		_fail("%s oyuncuyu beklenen doğuş noktasına yerleştirmedi" % path)


func _check_locked_gate() -> void:
	var exit: Node = null
	for candidate in get_tree().current_scene.get_children():
		if candidate.is_in_group("zone_exit") and candidate.requires_unlock:
			exit = candidate
			break
	var player := get_tree().current_scene.get_node_or_null("Player")
	if exit == null or player == null:
		_fail("Arka bahçe kapısı veya oyuncu bulunamadı")
		return

	exit._on_body_entered(player)
	await get_tree().process_frame
	if get_tree().current_scene.scene_file_path != ANIMALS:
		_fail("Dört doğru ipucuyla kilitli kapıdan geçildi")
	var box := _dialogue_box()
	if box == null or not box._active or "kilitli" not in box.dialogue_text().to_lower():
		_fail("Dört doğru ipucuda kilitli kapı uyarısı görünmedi")
	await _dismiss_dialogue()
	exit._on_body_exited(player)


func _check_winning_search() -> void:
	var spot := _search_spot("sera")
	if spot == null:
		_fail("Arka bahçede gerçek sera arama noktası bulunamadı")
		return
	var guesses_before: int = gs.guesses_left
	spot.interact()
	await _dismiss_dialogue()
	spot.interact()

	if gs.guesses_left != guesses_before:
		_fail("Doğru final tahmini tahmin hakkı düşürdü")
	if not await _wait_scene(GREENHOUSE_INTERIOR):
		_fail("Doğru sera tahmini iç mekâna geçirmedi")
		return
	var game_over := _game_over()
	if game_over == null or game_over._root.visible:
		_fail("Sera odasına girince oyun sonu ekranı erken açıldı")

	for _i in 600:
		if not zm.is_busy():
			break
		await get_tree().process_frame
	await _transition_to(GREENHOUSE_CORRIDOR, Vector2(80, 270))

	var python: Node = null
	for candidate in get_tree().get_nodes_in_group("python_discovery"):
		if candidate.get_parent() == get_tree().current_scene:
			python = candidate
			break
	if python == null:
		_fail("Koridor sonunda piton etkileşimi bulunamadı")
		return
	python.interact()
	var box := _dialogue_box()
	if box == null or not box._active:
		_fail("Piton bulunduğunda final diyaloğu açılmadı")
		return
	await _dismiss_dialogue()
	await get_tree().process_frame

	game_over = _game_over()
	if game_over == null or not game_over._root.visible or game_over._title.text != "DAVA ÇÖZÜLDÜ":
		_fail("Piton bulunduğunda kazanma ekranı açılmadı")


func _restart_and_check_reset() -> void:
	var game_over := _game_over()
	if game_over == null:
		_fail("Yeniden başlatma için oyun sonu ekranı bulunamadı")
		return
	game_over._restart()
	if not await _wait_scene(ENTRANCE):
		_fail("Yeniden başlatma başlangıç bölgesine dönmedi")
		return
	for _i in 120:
		if not zm.is_busy():
			break
		await get_tree().process_frame

	if gs.clue_count() != 0 or gs.true_clue_count() != 0 or gs.backyard_unlocked:
		_fail("Yeniden başlatma ipuçlarını veya kapı durumunu sıfırlamadı")
	if gs.guesses_left != gs.MAX_GUESSES or not gs.wrong_guesses.is_empty():
		_fail("Yeniden başlatma tahmin durumunu sıfırlamadı")
	var new_game_over := _game_over()
	if new_game_over == null or new_game_over._root.visible:
		_fail("Yeniden başlatma sonrası oyun sonu ekranı açık kaldı")


func _check_losing_searches() -> void:
	# Yenilgi dalı için ipuçlarını yeniden oynatmadan final alanına eriştir.
	gs.backyard_unlocked = true
	EventBus.backyard_unlocked.emit()
	await _transition_to(CAFE, Vector2(96, 270))
	await _make_wrong_guess("kafe_arkasi", gs.MAX_GUESSES - 1)
	await _transition_to(ANIMALS, Vector2(480, 450))
	await _make_wrong_guess("kaya_havuzu", 0)

	var game_over := _game_over()
	if game_over == null or not game_over._root.visible or game_over._title.text != "DAVA KAPANDI":
		_fail("Tüm yanlış aramalardan sonra kaybetme ekranı açılmadı")
	elif not game_over._text.text.contains("Tahmin hakların bitti"):
		_fail("Kaybetme ekranı tahminlerin tükendiğini söylemedi")


func _make_wrong_guess(location: String, expected_left: int) -> void:
	var spot := _search_spot(location)
	if spot == null:
		_fail("Arama noktası bulunamadı: %s" % location)
		return
	spot.interact()
	await _dismiss_dialogue()
	spot.interact()
	await get_tree().process_frame

	if gs.guesses_left != expected_left:
		_fail("%s araması sonrası %d hak bekleniyordu, %d kaldı" % [location, expected_left, gs.guesses_left])
	if expected_left > 0:
		await _dismiss_dialogue()


func _search_spot(location: String) -> Node:
	for candidate in get_tree().get_nodes_in_group("search_spot"):
		if candidate.get_parent() == get_tree().current_scene and candidate.location == location:
			return candidate
	return null


func _game_over() -> Node:
	var scene := get_tree().current_scene
	return scene.get_node_or_null("GameUI/GameOver")


func _dialogue_box() -> Node:
	return get_tree().get_first_node_in_group("dialogue_box")


func _dismiss_dialogue() -> void:
	var box := _dialogue_box()
	if box != null and box._active:
		box._close()
		await get_tree().process_frame


func _wait_scene(path: String) -> bool:
	for _i in 600:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene != null and scene.scene_file_path == path:
			return true
	return false
