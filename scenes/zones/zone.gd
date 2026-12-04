extends Node2D

## Tüm bölgelerin ortak iskeleti.
## Alt sınıflar sadece `_build()` yazar: zemin, dekor, NPC ve kapılar.
##
## Sahne içinde yalnızca `Player` ve `GameUI` düğümleri hazır gelir;
## NPC'ler ve kapılar kodla eklenir (konumları tek yerde dursun diye).

@export var zone_title := "Bölge"
@export var default_spawn := Vector2(480, 270)
@export var map_size := Vector2(960, 540)

@onready var player: CharacterBody2D = $Player


func _ready() -> void:
	var spawn := ZoneManager.consume_spawn(default_spawn)
	player.global_position = spawn

	var cam := player.get_node_or_null("Camera")
	if cam is Camera2D:
		cam.limit_left = 0
		cam.limit_top = 0
		cam.limit_right = int(map_size.x)
		cam.limit_bottom = int(map_size.y)
		# Oyuncu ekranın altına yakın dursun: üstteki evler ve gökyüzü görünsün.
		cam.offset = Vector2(0, -60)

	_build()
	_spawn_team()
	EventBus.zone_entered.emit(zone_title)


## Telsiz ekibinden bu bölgede duranlar (data/radio_TX.json -> "field").
## Bölge anahtarı sahne adından gelir: zone_cafe.tscn -> "cafe".
func _spawn_team() -> void:
	var key := scene_file_path.get_file().get_basename().trim_prefix("zone_")
	for r in Radio.team_in_zone(key):
		var p: Array = r["field"].get("pos", [0, 0])
		add_team(Vector2(float(p[0]), float(p[1])), r)


func add_team(pos: Vector2, radio_data: Dictionary) -> Node:
	var member := CharacterBody2D.new()
	member.set_script(load("res://scenes/npc/team_member.gd"))
	member.setup(radio_data, pos)
	add_child(member)
	return member


## Alt sınıf doldurur.
func _build() -> void:
	pass


## Düzen listesinden zemini, binaları ve ağaç sınırını kurar.
func build_map(layout: Array, gaps: Array = []) -> void:
	ZoneProps.build(self, layout, map_size, gaps)


func add_npc(pos: Vector2, npc_id: String) -> Node:
	var packed: PackedScene = load("res://scenes/npc/npc.tscn")
	var npc := packed.instantiate()
	npc.position = pos
	npc.data_path = "res://data/%s.json" % npc_id
	add_child(npc)
	return npc


## Final tahmin noktası (sera / kafe_arkasi / kaya_havuzu).
func add_search_spot(pos: Vector2, location: String, title: String) -> Area2D:
	var spot := Area2D.new()
	spot.set_script(load("res://scenes/zones/search_spot.gd"))
	spot.position = pos
	spot.location = location
	spot.title = title
	add_child(spot)
	return spot


func add_exit(center: Vector2, size: Vector2, target: String, spawn: Vector2, label: String, locked := false, point_left := false) -> Area2D:
	var area := Area2D.new()
	area.set_script(load("res://scenes/zones/zone_exit.gd"))
	area.position = center
	area.target_scene = target
	area.spawn_position = spawn
	area.label_text = label
	area.requires_unlock = locked
	area.point_left = point_left

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	col.shape = shape
	area.add_child(col)

	add_child(area)
	return area
