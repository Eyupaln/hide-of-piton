class_name MiniGameBase
extends CanvasLayer

## Tüm mini oyunların ortak iskeleti.
## Alt sınıflar sadece _build() yazar; kapanış her zaman _close(success) ile olur.
## NPC tarafı `await mg.finished` ile sonucu bekler.

signal finished(success: bool)

var data: Dictionary = {}
var solved := false
var feedback: Label

@onready var root: Control = $Root


func _ready() -> void:
	layer = 20
	GameState.ui_blocking = true
	_build()


## Alt sınıf doldurur.
func _build() -> void:
	pass


func _panel(title_text: String, prompt_text: String = "", min_width: float = 380.0) -> VBoxContainer:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	root.add_child(center)
	center.set_anchors_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(min_width, 0)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var title := _label(vbox, title_text, 14, Color(1, 0.84, 0.4))
	title.name = "Title"

	if prompt_text != "":
		var prompt := _label(vbox, prompt_text, 12)
		prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	return vbox


func _label(parent: Node, text: String, size: int = 12, color: Color = Color(0.9, 0.9, 0.92)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 26)
	b.add_theme_font_size_override("font_size", 11)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## Alt sınıf en sonda çağırır: geri bildirim satırı + kaçış butonu.
func _footer(parent: Node) -> Label:
	var fb := _label(parent, "", 11)
	fb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var skip := _button(parent, "Kapat (ipucu yok)", func() -> void: _close(false))
	skip.add_theme_font_size_override("font_size", 10)
	return fb


func _ok(text: String) -> void:
	if feedback:
		feedback.text = text
		feedback.add_theme_color_override("font_color", Color(0.5, 0.95, 0.6))


func _fail(text: String) -> void:
	if feedback:
		feedback.text = text
		feedback.add_theme_color_override("font_color", Color(1, 0.55, 0.5))


func _close(success: bool) -> void:
	if solved:
		return
	solved = true
	GameState.ui_blocking = false
	finished.emit(success)
	queue_free()
