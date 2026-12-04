extends CanvasLayer

## Sağ üstte beliren telsiz balonu. Mesajı yazar, birkaç saniye sonra kaybolur.

const SHOW_TIME := 2.9
const CPS := 40.0

var _root: Control
var _speaker: Label
var _text: Label
var _typing := 0.0
var _show_left := 0.0


func _ready() -> void:
	layer = 12
	_build()
	_root.hide()
	EventBus.radio_message.connect(_on_message)


func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -232.0
	panel.offset_right = -8.0
	panel.offset_top = 8.0
	panel.offset_bottom = 66.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.theme_type_variation = &"RadioPanel"
	_root.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 6)
	panel.add_child(margin)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	margin.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	v.add_child(head)
	var icon := TextureRect.new()
	icon.texture = load("res://art/ui/icon_radio.png")
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(icon)

	_speaker = Label.new()
	_speaker.add_theme_font_size_override("font_size", 10)
	_speaker.add_theme_color_override("font_color", Color(0.39, 0.77, 0.81))
	head.add_child(_speaker)

	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 10)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(200, 0)
	v.add_child(_text)


func _on_message(speaker: String, text: String) -> void:
	_speaker.text = "DEFTER" if speaker == "Defter" else "TELSİZ · " + speaker
	_text.text = text
	_text.visible_characters = 0
	_typing = 0.0
	_show_left = SHOW_TIME
	_root.show()


func _process(delta: float) -> void:
	if not _root.visible:
		return

	if _text.visible_characters < _text.get_total_character_count():
		_typing += CPS * delta
		_text.visible_characters = int(_typing)
		return

	_show_left -= delta
	if _show_left <= 0.0:
		_root.hide()
