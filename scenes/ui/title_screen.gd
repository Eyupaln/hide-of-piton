extends Control

## Oyun giriş ekranı: başlık, kısa hikaye ve nasıl oynanır sayfaları.
## Ana sahne bu ekran. Başla -> hikaye -> "Devam et" ile giriş bölgesi açılır.

const START_SCENE := "res://scenes/zones/zone_entrance.tscn"
const PYTHON_SHEET := preload("res://art/sunny/animal_python.png")
const FRAME_W := 32
const FRAME_H := 24
const FRAME_TIME := 0.3

const INK := Color(0.20, 0.32, 0.14)
## Panel koyu kahverengi olduğu için gövde metni krem renkte.
const BODY_COLOR := Color(1.0, 0.95, 0.84)

var _pages: Dictionary = {}
var _atlases: Array[AtlasTexture] = []
var _python: TextureRect
var _story_text: Label
var _frame := 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_background()

	for i in range(4):
		var a := AtlasTexture.new()
		a.atlas = PYTHON_SHEET
		a.region = Rect2(FRAME_W * i, 0, FRAME_W, FRAME_H)
		_atlases.append(a)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var stack := Control.new()
	stack.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_child(stack)

	_pages["menu"] = _make_menu()
	_pages["story"] = _make_story()
	_pages["howto"] = _make_howto()
	for key in _pages:
		var page: Control = _pages[key]
		page.set_anchors_preset(Control.PRESET_FULL_RECT)
		stack.add_child(page)
	_show("menu")

	var timer := Timer.new()
	timer.wait_time = FRAME_TIME
	timer.timeout.connect(_next_frame)
	add_child(timer)
	timer.start()


## Arka plan: hayvanat bahçesi haritası bir SubViewport'ta çalışır (hayvanlar
## canlı kalsın diye), görüntüsü tam ekran bir TextureRect'e basılır.
func _build_background() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(int(TitleBackdrop.MAP_SIZE.x), int(TitleBackdrop.MAP_SIZE.y))
	vp.transparent_bg = false
	add_child(vp)

	var world := Node2D.new()
	vp.add_child(world)
	TitleBackdrop.build_into(world)

	var bg := TextureRect.new()
	bg.texture = vp.get_texture()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)


func _make_menu() -> Control:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)

	v.add_child(_header("KAYIP PİTON", 30))
	v.add_child(_header("Hayvanat Bahçesi Dedektifi", 13))

	_python = TextureRect.new()
	_python.custom_minimum_size = Vector2(FRAME_W * 3, FRAME_H * 3)
	_python.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_python.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_python.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_python.texture = _atlases[0]
	var art_row := CenterContainer.new()
	art_row.add_child(_python)
	v.add_child(art_row)

	var btns := VBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	btns.custom_minimum_size = Vector2(200, 0)
	btns.add_child(_button("Başla", func() -> void: _show("story")))
	btns.add_child(_button("Nasıl oynanır", func() -> void: _show("howto")))
	var btn_row := CenterContainer.new()
	btn_row.add_child(btns)
	v.add_child(btn_row)
	return v


func _make_story() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)

	v.add_child(_header("Ne oluyor?"))

	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(panel)

	var inner := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, 8)
	panel.add_child(inner)

	_story_text = _label("", 11, HORIZONTAL_ALIGNMENT_LEFT, BODY_COLOR)
	_story_text.text = (
		"Sabah 09:00. Hayvanat bahçesinin sürüngenler bölümünde Zeytin adlı iki metrelik piton, kafesinden kayboldu.\n"
		+ "Bahçe yönetimi seni dedektif olarak çağırdı. Telsizden arama ekibini yönetecek, bahçedeki on iki kişiyle konuşacak ve ipuçlarını defterine yazacaksın.\n"
		+ "İpuçlarının bir kısmı yanlış. Hangisinin doğru olduğunu sen ayırt edeceksin. %d doğru ipucu toplayınca arka bahçe kapısı açılır. Pitonun yerini %d tahminle bulmalısın."
	) % [GameState.REQUIRED_CLUES, GameState.MAX_GUESSES]
	inner.add_child(_story_text)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.add_child(_button("Geri", func() -> void: _show("menu")))
	row.add_child(_button("Devam et", _start_game))
	v.add_child(row)
	return v


func _make_howto() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)

	v.add_child(_header("Nasıl oynanır?"))

	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(panel)

	var inner := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, 8)
	panel.add_child(inner)

	inner.add_child(_label(
		"Hareket: W A S D veya yön tuşları. Telefonda ekrandaki yön düğmeleri.\n"
		+ "Konuş / incele: E, Space veya Enter. NPC'ye yaklaşıp tuşa bas.\n"
		+ "Defter: Tab. İpuçlarını doğru ya da şüpheli diye işaretle.\n"
		+ "Telsiz: R. Ekipten gelen mesajları dinle; bazen yanlış yönlendirirler.\n\n"
		+ "Mini oyunu kazanırsan ipucu deftere düşer. Kaybedersen tekrar deneyebilirsin.",
		11, HORIZONTAL_ALIGNMENT_LEFT, BODY_COLOR))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_button("Geri", func() -> void: _show("menu")))
	v.add_child(row)
	return v


func _show(page: String) -> void:
	for key in _pages:
		_pages[key].visible = (key == page)
	if page == "story":
		_story_text.visible_ratio = 0.0
		var t := create_tween()
		t.tween_property(_story_text, "visible_ratio", 1.0, 6.0)


func _start_game() -> void:
	GameState.reset()
	Radio.reset()
	ZoneManager.reset()
	GameState.ui_blocking = false
	Sfx.play("door")
	get_tree().change_scene_to_file(START_SCENE)


func _next_frame() -> void:
	_frame = (_frame + 1) % _atlases.size()
	_python.texture = _atlases[_frame]


## Sayfa başlıkları harita üstünde: krem renk + koyu kontur ile okunur.
func _header(text: String, size := 16) -> Label:
	var l := _label(text, size, HORIZONTAL_ALIGNMENT_CENTER, BODY_COLOR)
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.10, 0.05))
	l.add_theme_constant_override("outline_size", 4)
	return l


func _label(text: String, size: int, align: HorizontalAlignment, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(200, 34)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(func() -> void:
		Sfx.play("blip")
		cb.call())
	return b
