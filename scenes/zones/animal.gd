extends Node2D

## Etrafta dolaşan süs hayvanı (Sunnyside: tavuk, inek, domuz, koyun, ördek, kuş).
## Ara sıra birkaç adım yürür, durur; yönüne göre döner. Oyunla etkileşimi yok.
## Gideceği yeri seçmeden önce fizik dünyasına sorar: çit, ev, gölet gibi
## katı bir şeyin içinden geçecekse o hedefi bırakır (ağıldan kaçmasın).

## Resmi sağa bakan hayvanlar (tools/build_zoo_animals.py, build_python_snake.py).
const FACES_RIGHT := ["cat", "lion", "penguin", "monkey", "giraffe", "python"]
## Ayak izi: hayvanın yere bastığı küçük dikdörtgen (çite sürtünmesin diye biraz geniş).
const FOOT := Vector2(12, 6)
## Bir turda denenecek hedef sayısı; hepsi kapalıysa biraz bekleyip yeniden dener.
const TRIES := 8
## Türe göre görsel ölçek; kedi 0.55 ölçeğinde gösterilir.
const SCALE_BY_KIND := {"giraffe": 0.9, "cat": 0.55}

var kind := "chicken"
var radius := 40.0

var _home := Vector2.ZERO
var _spr: AnimatedSprite2D
var _rng := RandomNumberGenerator.new()
var _foot_shape := RectangleShape2D.new()
## Yuvası katı bir şeyin içinde mi (ör. göletin üstünde yüzen ördek)?
## Öyleyse yalnızca suyun üstünde kalarak dolaşır, karaya çıkmaz.
var _swimmer := false


func _ready() -> void:
	_home = position
	_rng.seed = int(position.x * 31.0 + position.y)
	_foot_shape.size = FOOT
	if ResourceLoader.exists(_anim_path()):
		_setup_animated()
	else:
		_setup_strip()
	# Bölgenin çitleri/duvarları (Solids) fizik uzayına ancak bir iki fizik
	# karesi sonra girer; ilk yürüyüş onlardan sonra başlasın.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if is_inside_tree():
		_swimmer = _in_solid(get_world_2d().direct_space_state, _home)
	_wander()


## idle/walk animasyonu olan hayvanlar: res://art/animals/<tür>_frames.tres
## (ör. LibreSprite'ta çizilen kedi ve zürafa, 64x64 kare, kaynak art/animals/).
func _anim_path() -> String:
	return "res://art/animals/%s_frames.tres" % kind


func _has_walk() -> bool:
	return _spr.sprite_frames.has_animation("walk")


func _setup_animated() -> void:
	_spr = AnimatedSprite2D.new()
	_spr.sprite_frames = load(_anim_path())
	_spr.centered = false
	# Karenin ayak ucu (zemin) noktası: kare ortası x, alttan 5 px yukarı. Konum ayak ucudur.
	var fr: Texture2D = _spr.sprite_frames.get_frame_texture("idle", 0)
	_spr.offset = Vector2(-fr.get_width() / 2.0, -(fr.get_height() - 5.0))
	_spr.scale = Vector2.ONE * SCALE_BY_KIND.get(kind, 1.0)
	add_child(_spr)
	_spr.play("idle")
	_spr.frame = _rng.randi() % _spr.sprite_frames.get_frame_count("idle")


func _setup_strip() -> void:
	var tex: Texture2D = load("res://art/sunny/animal_%s.png" % kind)
	var fw := tex.get_width() / 4.0
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", 3.0 if kind == "python" else 6.0)
	for i in 4:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fw, 0, fw, tex.get_height())
		at.filter_clip = true
		sf.add_frame("default", at)
	_spr = AnimatedSprite2D.new()
	_spr.sprite_frames = sf
	_spr.centered = false
	_spr.offset = Vector2(-fw * 0.5, -tex.get_height())
	_spr.scale = Vector2.ONE * SCALE_BY_KIND.get(kind, 1.0)
	add_child(_spr)
	_spr.play()
	_spr.frame = _rng.randi() % 4


func _process(_d: float) -> void:
	z_index = int(position.y)


func _wander() -> void:
	if not is_inside_tree():
		return
	# Fizik sorguları fizik karesinde güvenlidir.
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var target := _pick_target()
	var t := create_tween()
	if target != position:
		# Sunnyside hayvanları sola, kodla çizdiklerimiz sağa bakar: yürüdüğü yöne dönsün.
		var moving_right := target.x > position.x
		_spr.flip_h = moving_right != (kind in FACES_RIGHT)
		if _has_walk():
			_spr.play("walk")
		t.tween_property(self, "position", target, position.distance_to(target) / 14.0)
	if _has_walk():
		t.tween_callback(_spr.play.bind("idle"))
	t.tween_interval(_rng.randf_range(1.5, 4.0))
	t.finished.connect(_wander)


## Engelsiz bir hedef seçer; bulamazsa yerinde kalır (mevcut konumu döndürür).
## Denedikçe yarıçap küçülür: gölet kıyısındaki hayvan da az da olsa kıpırdar.
func _pick_target() -> Vector2:
	var space := get_world_2d().direct_space_state
	for i in TRIES:
		var r := radius * lerpf(1.0, 0.3, float(i) / float(TRIES - 1))
		var target := (_home + Vector2(_rng.randf_range(-r, r), _rng.randf_range(-r, r) * 0.5)).round()
		if target.distance_to(position) < 2.0:
			continue
		if _path_free(space, target):
			return target
	return position


func _path_free(space: PhysicsDirectSpaceState2D, target: Vector2) -> bool:
	if _swimmer:
		# Su hayvanı: yol boyunca her nokta hâlâ suyun (katının) içinde olmalı.
		var steps := maxi(1, ceili(position.distance_to(target) / 3.0))
		for i in steps + 1:
			if not _in_solid(space, position.lerp(target, float(i) / steps)):
				return false
		return true
	# 1) Hedefte ayak izi boş olmalı.
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _foot_shape
	q.transform = Transform2D(0.0, _foot_at(target))
	if not space.intersect_shape(q, 1).is_empty():
		return false
	# 2) Yuvadan hedefe düz çizgi bir şeye çarpmamalı (ağıl dışına "sıçramasın").
	if _ray_hits(space, _home, target):
		return false
	# 3) Bulunduğu yerden hedefe ayak izini kaydır; yolda katı bir şey olmasın.
	q.transform = Transform2D(0.0, _foot_at(position))
	if space.intersect_shape(q, 1).is_empty():
		q.motion = target - position
		var frac := space.cast_motion(q)
		return frac.size() == 2 and frac[0] >= 1.0
	# Zaten bir şeye değiyorsa (kıyıya yerleştirilmiş) yalnızca orta çizgiye bak.
	return not _ray_hits(space, position, target)


func _in_solid(space: PhysicsDirectSpaceState2D, p: Vector2) -> bool:
	var pq := PhysicsPointQueryParameters2D.new()
	pq.position = _foot_at(p) + Vector2(0, FOOT.y * 0.5 - 1.0)
	return not space.intersect_point(pq, 1).is_empty()


func _ray_hits(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2) -> bool:
	var rq := PhysicsRayQueryParameters2D.create(_foot_at(from), _foot_at(to))
	return not space.intersect_ray(rq).is_empty()


## Ayak izinin dünya koordinatındaki merkezi: konum ayak ucudur, iz onun hemen üstünde.
func _foot_at(p: Vector2) -> Vector2:
	var parent := get_parent() as Node2D
	var g := parent.to_global(p) if parent else p
	return g + Vector2(0, -FOOT.y * 0.5)
