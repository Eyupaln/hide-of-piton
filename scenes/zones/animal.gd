extends Node2D

## Etrafta dolaşan süs hayvanı (Sunnyside: tavuk, inek, domuz, koyun, ördek, kuş).
## Ara sıra birkaç adım yürür, durur; yönüne göre döner. Oyunla etkileşimi yok.

## Resmi sağa bakan hayvanlar (tools/build_zoo_animals.py, build_python_snake.py).
const FACES_RIGHT := ["cat", "lion", "penguin", "monkey", "giraffe", "python"]

var kind := "chicken"
var radius := 40.0

var _home := Vector2.ZERO
var _spr: AnimatedSprite2D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_home = position
	_rng.seed = int(position.x * 31.0 + position.y)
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
	add_child(_spr)
	_spr.play()
	_spr.frame = _rng.randi() % 4
	_wander()


func _process(_d: float) -> void:
	z_index = int(position.y)


func _wander() -> void:
	if not is_inside_tree():
		return
	var target := _home + Vector2(_rng.randf_range(-radius, radius), _rng.randf_range(-radius, radius) * 0.5)
	# Sunnyside hayvanları sola bakar; sağa giderken aynalanır.
	# Sunnyside hayvanları sola, kodla çizdiklerimiz sağa bakar: yürüdüğü yöne dönsün.
	var moving_right := target.x > position.x
	_spr.flip_h = moving_right != (kind in FACES_RIGHT)
	var t := create_tween()
	t.tween_property(self, "position", target.round(), position.distance_to(target) / 14.0)
	t.tween_interval(_rng.randf_range(1.5, 4.0))
	t.finished.connect(_wander)
