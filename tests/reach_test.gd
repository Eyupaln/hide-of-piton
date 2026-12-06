extends Node

## Çarpışma ve erişilebilirlik testi:
##   godot --headless --path . tests/reach_test.tscn
## Her bölgede doğuş noktasından başlayıp (oyuncu boyutunda) ızgara taraması yapar;
## her NPC'ye, kapıya ve arama noktasına yürüyerek ulaşılabildiğini doğrular.

const ZONES := [
	"res://scenes/zones/zone_entrance.tscn",
	"res://scenes/zones/zone_cafe.tscn",
	"res://scenes/zones/zone_animals.tscn",
	"res://scenes/zones/zone_backyard.tscn",
	"res://scenes/zones/greenhouse_interior.tscn",
	"res://scenes/zones/greenhouse_corridor.tscn",
]
const STEP := 6.0
const BODY := Vector2(10, 8)

var failures := 0


func _ready() -> void:
	await get_tree().process_frame
	for path in ZONES:
		await _check_zone(path)
	print("\n=== REACH %s (%d hata) ===" % ["OK" if failures == 0 else "FAIL", failures])
	get_tree().quit(0 if failures == 0 else 1)


func _fail(msg: String) -> void:
	failures += 1
	push_error(msg)


func _check_zone(path: String) -> void:
	var zone: Node2D = load(path).instantiate()
	add_child(zone)
	for _i in 3:
		await get_tree().physics_frame
	var space := zone.get_world_2d().direct_space_state
	var shape := RectangleShape2D.new()
	shape.size = BODY
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.collide_with_areas = false
	q.exclude = [zone.get_node("Player").get_rid()]

	var start: Vector2 = zone.default_spawn
	var blocked := func(p: Vector2) -> bool:
		q.transform = Transform2D(0, p)
		return not space.intersect_shape(q, 1).is_empty()

	var solids := zone.get_node_or_null("Solids")
	var minimum_solids := 10
	if path in [
			"res://scenes/zones/greenhouse_interior.tscn",
			"res://scenes/zones/greenhouse_corridor.tscn",
	]:
		minimum_solids = 6
	if solids == null or solids.get_child_count() < minimum_solids:
		_fail("%s: Solids içinde en az %d engel bekleniyordu" % [path, minimum_solids])

	if blocked.call(start):
		_fail("%s: doğuş noktası engelin içinde %s" % [path, start])

	# Izgara BFS
	var size: Vector2 = zone.map_size
	var seen := {}
	var queue := [Vector2i(roundi(start.x / STEP), roundi(start.y / STEP))]
	seen[queue[0]] = true
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n):
				continue
			var p := Vector2(n) * STEP
			if p.x < 0 or p.y < 0 or p.x > size.x or p.y > size.y:
				continue
			seen[n] = true
			if not blocked.call(p):
				queue.append(n)
			else:
				seen[n] = false

	var targets := []
	for n in zone.get_children():
		if n.is_in_group("npc") or n.is_in_group("team") or n.is_in_group("zone_exit") \
				or n.is_in_group("search_spot") or n.is_in_group("python_discovery"):
			targets.append(n)
	for t in targets:
		if not _reachable(seen, t.global_position, 22.0):
			_fail("%s: '%s' konumuna (%s) yürüyerek ulaşılamıyor" % [path, t.name, t.global_position])
	print("%s: %d hedef kontrol edildi" % [path.get_file(), targets.size()])
	zone.queue_free()
	await get_tree().process_frame


func _reachable(seen: Dictionary, pos: Vector2, radius: float) -> bool:
	for k in seen:
		if seen[k] and (Vector2(k) * STEP).distance_to(pos) <= radius:
			return true
	return false
