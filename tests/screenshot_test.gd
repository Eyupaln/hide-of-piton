extends Node

## Ekran görüntüsü alıcısı (pencere gerekli, headless değil):
##   godot --path . tests/screenshot_test.tscn
## Her bölgeyi sırayla açar, birkaç kare bekler ve PNG kaydeder.

const OUT_DIR := "C:/Users/eypal/AppData/Local/Temp/opencode/shots"

const ZONES := [
	["entrance", "res://scenes/zones/zone_entrance.tscn", Vector2(240, 270)],
	["cafe", "res://scenes/zones/zone_cafe.tscn", Vector2(480, 270)],
	["animals", "res://scenes/zones/zone_animals.tscn", Vector2(480, 270)],
	["backyard", "res://scenes/zones/zone_backyard.tscn", Vector2(560, 270)],
]

var failures := 0

# Autoload'lara çalışma zamanında eriş (bkz. zone_flow_test.gd).
@onready var gs: Node = get_node("/root/GameState")
@onready var radio: Node = get_node("/root/Radio")
@onready var zm: Node = get_node("/root/ZoneManager")


func _ready() -> void:
	await get_tree().process_frame
	gs.reset()
	radio.reset()
	zm.reset()
	gs.backyard_unlocked = true

	DirAccess.make_dir_recursive_absolute(OUT_DIR)

	# Bölge sahneleri kendi GameUI'sini getiriyor; burada ayrıca UI eklemiyoruz.

	var current: Node = null
	for zone in ZONES:
		# Önceki bölge özgür kalmalı: root'un çocukları aynı anda çizilir.
		var scene: Node = load(zone[1]).instantiate()
		get_tree().root.add_child.call_deferred(scene)
		await get_tree().process_frame
		get_tree().current_scene = scene
		if is_instance_valid(current) and current != get_tree().root:
			current.queue_free()
			await get_tree().process_frame
		current = scene
		var rp := scene.get_node_or_null("GameUI/RadioPanel")
		if rp is CanvasLayer:
			rp.hide()   # harita incelemesinde telsiz balonu görünmesin
		await _settle(160)

		var player := scene.get_node_or_null("Player")
		if player != null:
			player.global_position = zone[2]
			await _settle(15)

		var path := "%s/%s.png" % [OUT_DIR, zone[0]]
		var img := get_viewport().get_texture().get_image()
		# Küçük viewport'u inceleme için 3x büyüt (piksel net kalsın).
		if img.get_width() < 1000:
			img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
		var err := img.save_png(path)
		if err != OK:
			failures += 1
			push_error("Kaydedilemedi: %s" % path)
		else:
			print("SHOT %s" % path)

	print("\n=== SCREENSHOTS %s ===" % ("OK" if failures == 0 else "FAIL"))
	get_tree().quit(0 if failures == 0 else 1)


func _settle(frames: int) -> void:
	for _i in frames:
		await get_tree().process_frame

