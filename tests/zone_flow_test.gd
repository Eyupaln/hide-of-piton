extends Node

## Bölge akışı testi (penceresiz çalışır):
##   godot --headless --path . tests/zone_flow_test.tscn
## Sahne değişimini, doğuş noktasını ve kilitli arka bahçe kapısını doğrular.

const ENTRANCE := "res://scenes/zones/zone_entrance.tscn"

# Autoload'lara çalışma zamanında erişiyoruz: test dosyası tek başına
# derlendiğinde (ör. --script ya da editör taraması) "Identifier not found"
# hatası çıkmasın.
@onready var gs: Node = get_node("/root/GameState")
@onready var radio: Node = get_node("/root/Radio")
@onready var zm: Node = get_node("/root/ZoneManager")

var failures := 0


func _ready() -> void:
	await get_tree().process_frame
	gs.reset()
	radio.reset()
	zm.reset()

	# Bölge sahneleri change_scene_to_file ile değişirken bu test düğümü
	# özgür kalmalı: kendi sahnemizi current_scene'den çıkarıyoruz.
	var first: Node = load(ENTRANCE).instantiate()
	get_tree().root.add_child.call_deferred(first)
	await get_tree().process_frame
	get_tree().current_scene = first

	var ui: Node = load("res://scenes/ui/game_ui.tscn").instantiate()
	add_child(ui)
	await get_tree().process_frame

	await _check_transition("res://scenes/zones/zone_cafe.tscn", Vector2(96, 270))
	await _check_transition("res://scenes/zones/zone_animals.tscn", Vector2(200, 260))
	await _check_locked_door()

	print("\n=== ZONE FLOW %s (%d hata) ===" % ["OK" if failures == 0 else "FAIL", failures])
	get_tree().quit(0 if failures == 0 else 1)


func _fail(msg: String) -> void:
	failures += 1
	push_error(msg)


## Bölgeye geçer; oyuncunun beklenen doğuş noktasına yerleştiğini doğrular.
func _check_transition(path: String, spawn: Vector2) -> void:
	zm.change_zone(path, spawn)
	if not await _wait_scene(path):
		_fail("Sahne değişmedi: %s" % path)
		return

	var scene := get_tree().current_scene
	var player := scene.get_node_or_null("Player")
	if player == null:
		_fail("%s icinde Player yok" % path)
		return
	if player.global_position.distance_to(spawn) > 1.0:
		_fail("%s: oyuncu %s konumunda, beklenen %s" % [path, player.global_position, spawn])
	# Dogus noktasi sahne _ready icinde tuketilmis olmali (ikinci kez verilmemeli).
	if zm.consume_spawn(Vector2.INF) != Vector2.INF:
		_fail("%s: dogus noktasi iki kez verildi" % path)

	# Giris animasyonunun bitmesini bekle (kararma + 0.35 s).
	await get_tree().create_timer(0.7).timeout


## Kilitli arka bahçe kapısı: önce geçirmemeli, kilit açılınca geçirmeli.
func _check_locked_door() -> void:
	var scene := get_tree().current_scene
	if scene == null or "animals" not in scene.scene_file_path:
		_fail("Kilit testi icin surungenler bolgesi acik degil")
		return

	var player := scene.get_node("Player") as Node2D
	var door: Node = null
	for exit in get_tree().get_nodes_in_group("zone_exit"):
		if exit.requires_unlock:
			door = exit
	if door == null:
		_fail("Kilitli kapi bulunamadi")
		return
	if gs.backyard_unlocked:
		_fail("Kilit testi icin backyard_unlocked false olmali")
		return

	door._on_body_entered(player)
	await get_tree().create_timer(0.3).timeout
	if "animals" not in get_tree().current_scene.scene_file_path:
		_fail("Kilitli kapi oyuncuyu gecirdi")

	var box := get_tree().get_first_node_in_group("dialogue_box")
	if box == null:
		_fail("Diyalog kutusu bulunamadi (uyari gosterelemedi)")
	else:
		var root := box.get_node_or_null("Root") as Control
		if root == null or not root.visible:
			_fail("Kilitli kapi uyarisi gosterilmedi")
		elif "kilitli" not in box.dialogue_text().to_lower():
			_fail("Uyari metni kilit bilgisini icermiyor: %s" % box.dialogue_text())
		box._close()
		await get_tree().create_timer(0.2).timeout

	# Kilit acilinca ayni kapi gecirmeli.
	gs.backyard_unlocked = true
	door._inside = false
	# Onceki gecisin kararmasi bitmemis olabilir; meşgulken cagri yutulur.
	for _i in 120:
		if not zm.is_busy():
			break
		await get_tree().process_frame
	door._on_body_entered(player)
	if not await _wait_scene("res://scenes/zones/zone_backyard.tscn"):
		_fail("Kilit acildiktan sonra kapi gecirmedi")


func _wait_scene(path: String) -> bool:
	for _i in 600:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene != null and scene.scene_file_path == path:
			return true
	return false

