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


## 1.0 = eski görünüm (480x270 oyun pikseli); 1.25 = 384x216 görünür alan.
const CAMERA_ZOOM := 1.25


func _ready() -> void:
	var spawn := ZoneManager.consume_spawn(default_spawn)
	player.global_position = spawn

	var cam := player.get_node_or_null("Camera")
	if cam is Camera2D:
		cam.limit_left = 0
		cam.limit_top = 0
		cam.limit_right = int(map_size.x)
		cam.limit_bottom = int(map_size.y)
		# Kamera oyuncuya biraz yakın (karakterler ve hayvanlar daha büyük görünür).
		cam.zoom = Vector2(CAMERA_ZOOM, CAMERA_ZOOM)
		# Oyuncu ekranın ortasının biraz altında dursun: üstteki evler görünsün.
		cam.offset = Vector2(0, -36)

	_add_ambient_light()
	_add_outer_ground()
	_build()
	_spawn_team()
	EventBus.zone_entered.emit(zone_title)


## Bölgeye sıcak bir ortam ışığı verir. Renk 1.0'a yakın olduğu için
## görünüm neredeyse aynı kalır; sadece zemin ve dekor biraz sıcak tonlanır.
## Kapatmak için AMBIENT_COLOR'ı Color(1, 1, 1) yap.
const AMBIENT_COLOR := Color(1.0, 0.96, 0.88)


## Telefonda ekran oranı farklı olunca (stretch aspect "expand") kamera harita
## sınırının dışını da gösterir; orada Godot'un varsayılan gri arka planı çıkardı.
## Haritanın dışını çim renginde geniş bir zeminle kapatır.
const OUTER_GROUND_COLOR := Color(0.37, 0.75, 0.29)


func _add_outer_ground() -> void:
	var rect := ColorRect.new()
	rect.name = "OuterGround"
	rect.color = OUTER_GROUND_COLOR
	rect.position = Vector2(-4000, -4000)
	rect.size = Vector2(9000, 9000)
	rect.z_index = -4096
	add_child(rect)
	move_child(rect, 0)


func _add_ambient_light() -> void:
	var mod := CanvasModulate.new()
	mod.name = "AmbientLight"
	mod.color = AMBIENT_COLOR
	add_child(mod)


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


func add_exit(center: Vector2, size: Vector2, target: String, spawn: Vector2, label: String, locked := false, direction := "right") -> Area2D:
	var area := Area2D.new()
	area.set_script(load("res://scenes/zones/zone_exit.gd"))
	area.position = center
	area.target_scene = target
	area.spawn_position = spawn
	area.label_text = label
	area.requires_unlock = locked
	area.direction = direction

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	col.shape = shape
	area.add_child(col)

	add_child(area)
	return area
