extends Node

## Headless duman testi:
##   godot --headless --path . tests/smoke_test.tscn
## 12 NPC JSON'unu, 4 mini oyun sahnesini ve quiz başarı akışını doğrular.

# Autoload'lara çalışma zamanında eriş (bkz. zone_flow_test.gd).
@onready var gs: Node = get_node("/root/GameState")
@onready var zm: Node = get_node("/root/ZoneManager")

var failures := 0


func _ready() -> void:
	await get_tree().process_frame
	await _check_npc_data()
	await _check_minigames()
	await _check_quiz_success()
	await _check_characters()
	await _check_ui()
	await _check_zones()
	await _check_backyard_lock()
	await _check_final_search()
	await _check_no_minigame_loop()
	await _check_deduction()
	await _check_facing()
	await _check_team()
	await _check_radio_manual()
	await _check_touch()
	await _check_portraits()
	await _check_typewriter()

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
	# Her NPC'nin kendi mini oyunu + kullanılmayan iki şablon (örnek veriyle)
	var cases := []
	for i in range(1, 13):
		var d := _read_json("res://data/npc_%02d.json" % i)
		cases.append([str(d.get("minigame", "")), d.get("minigame_data", {})])
	cases.append(["res://minigames/click_find.tscn", {"prompt": "Bul", "target": [0.5, 0.5]}])
	cases.append(["res://minigames/choice.tscn", {"prompt": "Seç", "options": ["a", "b"], "correct": 0}])
	for c in cases:
		var mg = load(c[0]).instantiate()
		mg.data = c[1]
		add_child(mg)
		await get_tree().process_frame
		if mg.feedback == null:
			_fail("Mini oyun arayüzü kurulamadı: %s" % c[0])
		mg._close(false)
		await get_tree().process_frame


func _check_quiz_success() -> void:
	var npc_data := _read_json("res://data/npc_10.json")   # 3 soruluk quiz
	var mg = load("res://minigames/quiz.tscn").instantiate()
	mg.data = npc_data.get("minigame_data", {})
	var got := [null]
	mg.finished.connect(func(success: bool) -> void: got[0] = success)
	add_child(mg)
	await get_tree().process_frame

	var n: int = mg.questions.size()
	if n < 2:
		_fail("Çok sorulu quiz yüklenmedi")
	# Yanlış cevap ilerletmemeli
	var q0: Dictionary = mg.questions[0]
	mg._answer((int(q0["correct"]) + 1) % q0["options"].size())
	if mg.index != 0 or mg._locked:
		_fail("Yanlış cevap soruyu geçti")
	for i in n:
		mg.answer_correct()
		await get_tree().process_frame

	if got[0] != true:
		_fail("Quiz doğru cevapta finished(true) göndermedi")
	if gs.ui_blocking:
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


func _check_zones() -> void:
	var zones := [
		["res://scenes/zones/zone_entrance.tscn", "GİRİŞ", ["npc_01", "npc_02", "npc_10"]],
		["res://scenes/zones/zone_cafe.tscn", "KAFE", ["npc_03", "npc_04", "npc_07"]],
		["res://scenes/zones/zone_animals.tscn", "SÜRÜNGENLER", ["npc_05", "npc_06", "npc_08"]],
		["res://scenes/zones/zone_backyard.tscn", "ARKA BAHÇE", ["npc_09", "npc_11", "npc_12"]],
	]
	zm.reset()

	for entry in zones:
		var path: String = entry[0]
		var title: String = entry[1]
		var expected: Array = entry[2]
		if not ResourceLoader.exists(path):
			_fail("Bölge sahnesi yok: %s" % path)
			continue

		var zone = load(path).instantiate()
		add_child(zone)
		await get_tree().process_frame
		await get_tree().process_frame

		if str(zone.zone_title) != title:
			_fail("%s: başlık '%s' bekleniyordu" % [path, title])

		var npc_ids := []
		for child in zone.get_children():
			if child.is_in_group("npc"):
				npc_ids.append(str(child.data.get("id", "")))
		for id in expected:
			if not npc_ids.has(id):
				_fail("%s: %s NPC'si yok (bulunan: %s)" % [path, id, npc_ids])

		if get_tree().get_nodes_in_group("zone_exit").size() < 1:
			_fail("%s: hiç çıkış kapısı yok" % path)

		var player = zone.get_node_or_null("Player")
		if player == null:
			_fail("%s: Player düğümü yok" % path)
		elif player.global_position.distance_to(zone.default_spawn) > 1.0:
			_fail("%s: oyuncu doğuş noktasında değil" % path)

		if path == "res://scenes/zones/zone_cafe.tscn":
			var chair_count := 0
			var bench_count := 0
			for candidate in zone.find_children("*", "Sprite2D", true, false):
				var sprite := candidate as Sprite2D
				if sprite == null or sprite.texture == null:
					continue
				match sprite.texture.resource_path.get_file():
					"chair.png":
						chair_count += 1
					"bench.png":
						bench_count += 1
			if chair_count != 0 or bench_count == 0:
				_fail("Kafede sandalye kalmamali, bank dokusu bekleniyordu; sandalye=%d, bank=%d"
						% [chair_count, bench_count])

		zone.queue_free()
		await get_tree().process_frame


func _check_backyard_lock() -> void:
	if gs.backyard_unlocked:
		_fail("Test başında arka bahçe kilitli olmalıydı")

	var zone = load("res://scenes/zones/zone_animals.tscn").instantiate()
	add_child(zone)
	await get_tree().process_frame

	var locked := 0
	for exit in get_tree().get_nodes_in_group("zone_exit"):
		if exit.requires_unlock:
			locked += 1
	if locked != 1:
		_fail("Sürüngenler bölgesinde 1 kilitli kapı bekleniyordu, %d bulundu" % locked)

	zone.queue_free()
	await get_tree().process_frame



## Final: yanlış arama hak düşürür; doğru sera tahmini iç mekânı keşfettirir,
## fakat oyun yalnızca koridorun sonundaki piton bulununca kazanılır.
func _check_final_search() -> void:
	gs.reset()
	gs.backyard_unlocked = true
	var won := [false]
	var on_won := func() -> void: won[0] = true
	get_node("/root/EventBus").game_won.connect(on_won)

	var spot_script := load("res://scenes/zones/search_spot.gd")
	var wrong: Area2D = Area2D.new()
	wrong.set_script(spot_script)
	wrong.location = "kaya_havuzu"
	add_child(wrong)
	await get_tree().process_frame

	wrong.interact()   # onay
	if gs.guesses_left != gs.MAX_GUESSES:
		_fail("İlk E tahmin hakkı düşürmemeli")
	wrong.interact()   # tahmin
	if gs.guesses_left != gs.MAX_GUESSES - 1:
		_fail("Yanlış yer hak düşürmedi: %d" % gs.guesses_left)
	wrong.interact()
	wrong.interact()
	if gs.guesses_left != gs.MAX_GUESSES - 1:
		_fail("Aynı yanlış yer ikinci kez denenebildi")

	var guesses_before: int = gs.guesses_left
	if not gs.try_guess("sera"):
		_fail("Doğru sera tahmini kabul edilmedi")
	if gs.guesses_left != guesses_before:
		_fail("Doğru sera tahmini hak düşürdü")
	if won[0]:
		_fail("Doğru sera tahmini oyunu piton bulunmadan bitirdi")

	get_node("/root/EventBus").game_won.disconnect(on_won)
	wrong.queue_free()
	gs.reset()


## Mini oyun kapatılınca "ipucu veremem" mesajı çıkar; o mesaj kapanınca
## mini oyun YENİDEN AÇILMAMALI (eski hata: sonsuz döngü, oyuncu çıkamıyordu).
func _check_no_minigame_loop() -> void:
	gs.reset()
	var ui: Node = load("res://scenes/ui/game_ui.tscn").instantiate()
	add_child(ui)
	var npc = load("res://scenes/npc/npc.tscn").instantiate()
	npc.data_path = "res://data/npc_08.json"
	add_child(npc)
	await get_tree().process_frame

	var box = get_tree().get_first_node_in_group("dialogue_box")
	npc.on_dialogue_finished()          # konuşma bitti -> mini oyun açılır
	await get_tree().process_frame
	var mg := _find_minigame()
	if mg == null:
		_fail("Mini oyun açılmadı")
	else:
		mg._close(false)                 # oyuncu kapattı
		await get_tree().process_frame
		await get_tree().process_frame
		if not box._active:
			_fail("Kapatınca bilgi mesajı çıkmadı")
		box._close()                     # mesajı kapat
		await get_tree().process_frame
		await get_tree().process_frame
		if _find_minigame() != null:
			_fail("Mini oyun kendiliğinden yeniden açıldı (döngü)")
		if gs.ui_blocking:
			_fail("Mesaj kapandıktan sonra oyuncu hâlâ kilitli")

	# Esc ile kesilen konuşma mini oyun açmamalı
	box.start(npc, "Test", ["satır"])
	box.cancel()
	await get_tree().process_frame
	if _find_minigame() != null or gs.ui_blocking:
		_fail("Esc konuşmayı temiz kapatmadı")

	npc.queue_free()
	ui.queue_free()
	await get_tree().process_frame
	gs.reset()


func _find_minigame() -> Node:
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n.get_script() != null and n.has_signal("finished") and not n.solved:
			return n
	return null


## Çelişki, işaret puanı, NPC hafızası ve telsiz kaydı.
func _check_deduction() -> void:
	gs.reset()
	await get_tree().process_frame

	# Her yanlış ipucunun bir çürüteni olmalı
	for red in ["npc_02", "npc_05", "npc_07", "npc_10"]:
		if not gs.refutations.has(red):
			_fail("Yanlış ipucu %s için çelişki tanımlı değil" % red)

	gs.add_clue("npc_02", "kafe", true)
	if not gs.found_contradictions().is_empty():
		_fail("Tek taraf varken çelişki gösterildi")
	gs.add_clue("npc_03", "simit", false)
	if not gs.found_contradictions().has("npc_02"):
		_fail("Dondurmacı ↔ Simitçi çelişkisi bulunmadı")

	# İşaret puanı: yanlışı şüpheli, doğruyu doğru işaretle
	gs.cycle_mark("npc_02"); gs.cycle_mark("npc_02")   # -> supheli
	gs.cycle_mark("npc_03")                            # -> dogru
	var sc: Dictionary = gs.score()
	if sc["right_marks"] != 2 or sc["wrong_marks"] != 0:
		_fail("İşaret puanı yanlış: %s" % sc)
	gs.cycle_mark("npc_03"); gs.cycle_mark("npc_03")   # -> işaretsiz
	gs.cycle_mark("npc_02"); gs.cycle_mark("npc_02")   # supheli -> yok -> dogru
	sc = gs.score()
	if sc["wrong_marks"] != 1:
		_fail("Yanlış işaret sayılmadı: %s" % sc)

	# NPC bölgeye dönünce ipucunu hatırlamalı
	var npc = load("res://scenes/npc/npc.tscn").instantiate()
	npc.data_path = "res://data/npc_03.json"
	add_child(npc)
	await get_tree().process_frame
	if not npc._gave_clue:
		_fail("NPC verdiği ipucunu unuttu (bölge yeniden kurulunca)")
	npc.queue_free()

	# Telsiz kaydı
	get_node("/root/EventBus").radio_message.emit("Şef", "deneme")
	if gs.radio_log.is_empty() or gs.radio_log[-1]["text"] != "deneme":
		_fail("Telsiz mesajı deftere kaydedilmedi")

	var txt: String = load("res://scenes/ui/game_over.gd").report_text(gs.score(), true)
	if not "Puan" in txt:
		_fail("Oyun sonu raporunda puan yok")
	gs.reset()
	await get_tree().process_frame


## Oyuncu soldayken NPC sola bakmalı (sağa bakan kare + yatay çevirme),
## arkadan çapraz poz olan 4. satıra ("idle_left") geçmemeli.
func _check_facing() -> void:
	var npc = load("res://scenes/npc/npc.tscn").instantiate()
	npc.data_path = "res://data/npc_03.json"
	npc.position = Vector2(100, 100)
	add_child(npc)
	var dummy := Node2D.new()
	dummy.position = Vector2(60, 100)
	add_child(dummy)
	await get_tree().process_frame
	npc._face_towards(dummy)
	if npc.anim.animation != &"idle_right" or not npc.anim.flip_h:
		_fail("NPC sola dönünce yanlış kare: %s flip=%s" % [npc.anim.animation, npc.anim.flip_h])
	dummy.position = Vector2(140, 100)
	npc._face_towards(dummy)
	if npc.anim.animation != &"idle_right" or npc.anim.flip_h:
		_fail("NPC sağa dönünce yanlış kare")
	npc.queue_free()
	dummy.queue_free()
	await get_tree().process_frame


## Telsiz ekibi sahada: doğru bölgede çıkar, mini oyun açmaz,
## telsiz mesajı gelince söyledikleri değişir.
func _check_team() -> void:
	gs.reset()
	Radio.reset()
	var expect := {
		"entrance": ["Musa", "Kenan"], "cafe": ["Bilal"],
		"animals": ["Mehemmed", "Aysel"], "backyard": ["Halit"],
	}
	var total := 0
	for z in expect:
		var zone: Node2D = load("res://scenes/zones/zone_%s.tscn" % z).instantiate()
		add_child(zone)
		await get_tree().process_frame
		var names := []
		for m in get_tree().get_nodes_in_group("team"):
			if zone.is_ancestor_of(m):
				names.append(str(m.data.get("speaker", "")))
				if m._anim.sprite_frames == null:
					_fail("Ekip üyesinin sprite'ı yok: %s" % m.name)
		names.sort()
		var want: Array = expect[z].duplicate()
		want.sort()
		if names != want:
			_fail("%s bölgesinde ekip %s, beklenen %s" % [z, names, want])
		total += names.size()
		zone.queue_free()
		await get_tree().process_frame
	if total != 6:
		_fail("Sahada 6 ekip üyesi olmalı, %d var" % total)

	# Önce/sonra diyalogu ve konuşma
	Radio.reset()
	var ui: Node = load("res://scenes/ui/game_ui.tscn").instantiate()
	add_child(ui)
	var r := _read_json("res://data/radio_T6.json")
	var m := CharacterBody2D.new()
	m.set_script(load("res://scenes/npc/team_member.gd"))
	m.setup(r, Vector2(100, 100))
	add_child(m)
	await get_tree().process_frame
	var before: Array = m.lines()
	Radio._played["radio_T6"] = true
	var after: Array = m.lines()
	if before == after or after.is_empty() or before.is_empty():
		_fail("Ekip üyesi telsizden önce/sonra aynı şeyi söylüyor")
	m.speak()
	await get_tree().process_frame
	var box = get_tree().get_first_node_in_group("dialogue_box")
	if not box._active or not str(box.name_label.text).begins_with("Bilal"):
		_fail("Ekip üyesiyle konuşma açılmadı")
	box._close()
	await get_tree().process_frame
	await get_tree().process_frame
	if _find_minigame() != null:
		_fail("Ekip üyesi mini oyun açmamalı")
	if gs.ui_blocking:
		_fail("Ekip konuşması bitince oyuncu kilitli kaldı")
	for l in m.lines():
		if "{" in str(l):
			_fail("Doldurulmamış yer tutucu: %s" % l)
	var t1 := CharacterBody2D.new()
	t1.set_script(load("res://scenes/npc/team_member.gd"))
	t1.setup(_read_json("res://data/radio_T1.json"), Vector2(0, 0))
	add_child(t1)
	Radio._played["radio_T1"] = true
	for l in t1.lines():
		if "{" in str(l):
			_fail("Doldurulmamış yer tutucu: %s" % l)
	m.queue_free()
	t1.queue_free()
	ui.queue_free()
	await get_tree().process_frame
	Radio.reset()
	gs.reset()


## Telsiz kendiliğinden geçmez: oyuncu R / tık ile ilerletir.
func _check_radio_manual() -> void:
	Radio.reset()
	var ui: Node = load("res://scenes/ui/game_ui.tscn").instantiate()
	add_child(ui)
	await get_tree().process_frame
	var panel = ui.get_node("RadioPanel")
	var bus := get_node("/root/EventBus")
	bus.radio_message.emit("Musa (Şef)", "bir")
	bus.radio_message.emit("Musa (Şef)", "iki")
	bus.radio_message.emit("Musa (Şef)", "üç")
	if panel.pending() != 3:
		_fail("Telsiz sırası 3 olmalı, %d" % panel.pending())
	# Uzun süre beklese de kendiliğinden geçmemeli
	for _i in 300:
		await get_tree().process_frame
	if panel.pending() != 3 or panel._text.text != "bir":
		_fail("Telsiz kendiliğinden geçti")
	panel.advance()
	if panel._text.text != "iki":
		_fail("R ile sonraki mesaja geçmedi")
	# Bölge değişince (yeni GameUI) okunmamış mesajlar kaybolmamalı
	ui.queue_free()
	await get_tree().process_frame
	ui = load("res://scenes/ui/game_ui.tscn").instantiate()
	add_child(ui)
	await get_tree().process_frame
	panel = ui.get_node("RadioPanel")
	if panel.pending() != 2 or panel._text.text != "iki" or not panel._root.visible:
		_fail("Bölge değişince bekleyen telsiz mesajları kayboldu")
	panel.advance()                    # yazı sürüyor -> önce tamamlanır
	if panel._text.text != "iki" or panel.is_typing():
		_fail("Yazı sürerken R önce satırı tamamlamalı")
	panel.advance()
	panel._text.visible_characters = -1
	panel.advance()
	if panel.pending() != 0 or panel._root.visible:
		_fail("Son mesajdan sonra telsiz kapanmalı")
	ui.queue_free()
	await get_tree().process_frame
	Radio.reset()


## Telefon kontrolleri: joystick yürütür, düğme eylem gönderir,
## düğmeye dokunmak diyalogu iki kez ilerletmez.
func _check_touch() -> void:
	gs.reset()
	Radio.reset()
	var ui: Node = load("res://scenes/ui/game_ui.tscn").instantiate()
	add_child(ui)
	await get_tree().process_frame
	var tc = ui.get_node("TouchControls")
	tc._enabled = true
	tc.visible = true
	await get_tree().process_frame

	# Joystick: sol alttan sağa sürükle -> sağa yürüme
	var start: Vector2 = tc._home()
	tc._on_press(0, start)
	tc._move_knob(start + Vector2(30, 0))
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v.x < 0.9 or absf(v.y) > 0.1:
		_fail("Joystick sağa itince yön %s" % v)
	tc._on_release(0)
	v = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v != Vector2.ZERO:
		_fail("Joystick bırakınca oyuncu durmadı: %s" % v)

	# Eylem düğmesi E gibi
	var action_pos: Vector2 = tc._buttons["action"].sprite.position
	if not tc.owns_point(action_pos):
		_fail("Eylem düğmesi dokunmayı sahiplenmiyor")
	tc._on_press(1, action_pos)
	await get_tree().process_frame
	if not Input.is_action_pressed("interact"):
		_fail("Eylem düğmesi interact göndermedi")
	tc._on_release(1)
	await get_tree().process_frame
	if Input.is_action_pressed("interact"):
		_fail("Eylem düğmesi bırakılınca interact basılı kaldı")

	# Diyalog açıkken tüm kontroller gizli (diyalogun altında kalır)
	var box = get_tree().get_first_node_in_group("dialogue_box")
	box.start(null, "Test", ["bir", "iki", "üç"])
	await get_tree().process_frame
	for id in tc._buttons:
		if tc._buttons[id].sprite.visible:
			_fail("Diyalog açıkken '%s' düğmesi görünmemeli" % id)
	if tc._base.visible or tc.owns_point(action_pos):
		_fail("Diyalog açıkken joystick gizlenmeli")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(240, 60)          # boş yere dokunmak ilerletir
	box.text_label.visible_characters = box.text_label.get_total_character_count()
	box._unhandled_input(click)
	if box._index != 1:
		_fail("Ekrana dokunmak diyalogu ilerletmedi")
	# Kutunun kendisine dokunmak da ilerletir (panel dokunmayı yutmamalı)
	box.text_label.visible_characters = box.text_label.get_total_character_count()
	box._on_panel_input(click)
	if box._index != 2:
		_fail("Diyalog kutusuna dokunmak diyalogu ilerletmedi")
	for c in box.get_node("Root/Panel").find_children("*", "Control", true, false):
		if (c as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			_fail("Diyalog kutusunda dokunmayı yutan öğe: %s" % c.name)
	box._close()
	await get_tree().process_frame
	ui.queue_free()
	await get_tree().process_frame
	gs.reset()


## Diyalogda konuşanın portresi: 19 karakterin hepsinin portresi var,
## NPC / ekip / Defter doğru portreyi gösterir.
func _check_portraits() -> void:
	var ids := ["player"]
	for i in range(1, 13):
		ids.append("npc_%02d" % i)
	for i in range(1, 7):
		ids.append("team_T%d" % i)
	for id in ids:
		var path := "res://art/portraits/%s.png" % id
		if not ResourceLoader.exists(path):
			_fail("Portre yok: %s" % path)
		else:
			var tex: Texture2D = load(path)
			if tex.get_width() != 192 or tex.get_height() != 192:
				_fail("Portre 192x192 değil: %s" % path)

	gs.reset()
	var ui: Node = load("res://scenes/ui/game_ui.tscn").instantiate()
	add_child(ui)
	var npc = load("res://scenes/npc/npc.tscn").instantiate()
	npc.data_path = "res://data/npc_04.json"
	add_child(npc)
	var member := CharacterBody2D.new()
	member.set_script(load("res://scenes/npc/team_member.gd"))
	member.setup(_read_json("res://data/radio_T3.json"), Vector2(50, 50))
	add_child(member)
	await get_tree().process_frame
	var box = get_tree().get_first_node_in_group("dialogue_box")
	for c in [[npc, "Eylül · Çocuk", "npc_04"], [member, "Aysel · Veteriner", "team_T3"],
			[npc, "Defter", "player"], [null, "Test", ""]]:
		box.start(c[0], c[1], ["satır"])
		if box.portrait_shown() != c[2]:
			_fail("%s için portre '%s', beklenen '%s'" % [c[1], box.portrait_shown(), c[2]])
		box._close()
		await get_tree().process_frame
	npc.queue_free()
	member.queue_free()
	ui.queue_free()
	await get_tree().process_frame
	gs.reset()


## Stardew tarzı yazı: harf harf gelir, noktalamada durur, dokununca tamamı gelir,
## sonra sonraki satıra geçer.
func _check_typewriter() -> void:
	gs.reset()
	var ui: Node = load("res://scenes/ui/game_ui.tscn").instantiate()
	add_child(ui)
	await get_tree().process_frame
	var box = get_tree().get_first_node_in_group("dialogue_box")
	box.set_process(false)                 # zamanı testte elle ilerletiyoruz
	box.start(null, "Test", ["Merhaba, saat 09:00... Tamam.", "ikinci"])
	var step: float = 1.0 / box.CPS
	if box.text_label.visible_characters != 0:
		_fail("Diyalog açılınca metin görünmemeli")
	box._process(step)
	if box.text_label.visible_characters != 1:
		_fail("Her adımda bir harf gelmeli, %d geldi" % box.text_label.visible_characters)
	for _i in 7:                           # "Merhaba," virgüle kadar
		box._process(step)
	if box.text_label.visible_characters != 8:
		_fail("Virgüle gelinmedi: %d" % box.text_label.visible_characters)
	box._process(step)
	if box.text_label.visible_characters != 8:
		_fail("Virgülden sonra kısa duraklama olmalı")
	box._process(box.PAUSE[","])
	if box.text_label.visible_characters != 9:
		_fail("Duraklamadan sonra yazı devam etmeli")
	# "09:00" ve "..." ortasında beklemez
	if box._pause_after(16) != 0.0 or box._pause_after(19) != 0.0:
		_fail("Saat ve üç nokta ortasında duraklamamalı")
	if box._pause_after(21) <= 0.0:
		_fail("Üç noktanın sonunda duraklamalı")
	if box._letters < 3:
		_fail("Yazı sesi sayacı ilerlemedi")
	# Dokun: yazı akıyorsa tamamı gelir, satır değişmez
	box._advance()
	if box.is_typing() or box._index != 0:
		_fail("Dokununca satırın tamamı gelmeli")
	box._advance()
	if box._index != 1 or box.text_label.visible_characters != 0:
		_fail("Tamamı görünürken dokununca sonraki satıra geçmeli")
	box._close()
	box.set_process(true)
	ui.queue_free()
	await get_tree().process_frame
	gs.reset()
