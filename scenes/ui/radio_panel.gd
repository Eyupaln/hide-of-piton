extends CanvasLayer

## Sağ üstte beliren telsiz balonu. Mesajlar sıraya girer; oyuncu okuyunca
## R tuşuyla (ya da panele tıklayarak) sonrakine geçer. Kendiliğinden kaybolmaz.
## Yazı bitmeden R'ye basılırsa önce satırın tamamı görünür.

const CPS := 40.0

var _root: Control
var _panel: PanelContainer
var _speaker: Label
var _text: Label
var _hint: Label
var _typing := 0.0


func _ready() -> void:
	layer = 12
	_build()
	_root.hide()
	# Radio, mesajı kendi inbox'una bu panelden önce ekler (autoload önce bağlandı).
	EventBus.radio_message.connect(_on_message)
	if not Radio.inbox.is_empty():
		_show_current()   # başka bölgede okunmadan kalan mesajlar


func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var panel := PanelContainer.new()
	_panel = panel
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			advance()
			panel.accept_event())
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -232.0
	panel.offset_right = -8.0
	panel.offset_top = 8.0
	panel.offset_bottom = 78.0
	var m: Dictionary = Controls.safe_margins(get_viewport())   # telefonda çentikten içeri
	panel.offset_left -= m["right"]
	panel.offset_right -= m["right"]
	panel.offset_top += m["top"]
	panel.offset_bottom += m["top"]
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

	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 8)
	_hint.add_theme_color_override("font_color", Color(0.7, 0.78, 0.74))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_hint)


func _on_message(_speaker: String, _text_: String) -> void:
	if not _root.visible:
		_show_current()
	else:
		_update_hint()


func _show_current() -> void:
	if Radio.inbox.is_empty():
		_root.hide()
		return
	var m: Dictionary = Radio.inbox[0]
	var speaker := str(m["speaker"])
	_speaker.text = "DEFTER" if speaker == "Defter" else "TELSİZ · " + speaker
	_text.text = str(m["text"])
	_text.visible_characters = 0
	_typing = 0.0
	_update_hint()
	_root.show()


func _update_hint() -> void:
	var waiting := Radio.inbox.size() - 1
	var more := "" if waiting <= 0 else "   (+%d)" % waiting
	var verb := "kapat" if waiting <= 0 else "devam"
	_hint.text = Controls.hint("R / tık → %s%s", "dokun → %s%s") % [verb, more]


## Gösterilen mesaj sayısı (bekleyenlerle birlikte). Testler için.
func pending() -> int:
	return Radio.inbox.size()


func is_typing() -> bool:
	return _text.visible_characters < _text.get_total_character_count() 		and _text.visible_characters != -1


## R / tık: yazı sürüyorsa tamamla, bittiyse sonrakine geç (yoksa kapat).
func advance() -> void:
	if not _root.visible:
		return
	if is_typing():
		_text.visible_characters = -1
		return
	if not Radio.inbox.is_empty():
		Radio.inbox.pop_front()
	_show_current()


func _unhandled_input(event: InputEvent) -> void:
	if _root.visible and event.is_action_pressed("radio_next"):
		advance()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _root.visible or not is_typing():
		return
	_typing += CPS * delta
	_text.visible_characters = int(_typing)
	if _text.visible_characters >= _text.get_total_character_count():
		_text.visible_characters = -1
