class_name MiniGameBase
extends CanvasLayer

## Tüm mini oyunların ortak iskeleti.
## Alt sınıflar sadece _build() yazar; kapanış her zaman _close(success) ile olur.
## NPC tarafı `await mg.finished` ile sonucu bekler.
## Kart her zaman ekrana sığar (içerik uzunsa kaydırılır); kapatma düğmesi
## başlık satırında durur ve Esc de kapatır. Klavye: ok tuşları + E/Enter.

signal finished(success: bool)

var data: Dictionary = {}
var solved := false
var feedback: Label

@onready var root: Control = $Root


const SCREEN_MARGIN := 8.0

var _card: PanelContainer
var _content: VBoxContainer


func _ready() -> void:
	layer = 20
	GameState.ui_blocking = true
	_build()
	_fit_card.call_deferred()
	# İlk şıkka otomatik odak verilmez: sarı çerçeve "seçilmiş" gibi görünüyordu.


## Kartı içeriğe göre boyutla; ekrandan uzunsa ekrana sığdırıp kaydır.
func _fit_card() -> void:
	if _card == null or _content == null:
		return
	var screen := root.get_viewport_rect().size
	var need := _card.get_combined_minimum_size().y + _content.get_combined_minimum_size().y
	var h := minf(need, screen.y - SCREEN_MARGIN * 2.0)
	_card.anchor_top = 0.5
	_card.anchor_bottom = 0.5
	_card.offset_top = -h * 0.5
	_card.offset_bottom = h * 0.5


func _unhandled_input(event: InputEvent) -> void:
	if solved:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close(false)


## Klavyeyle oynanabilsin diye ilk düğmeye odaklan.
func _focus_first() -> void:
	if not is_instance_valid(root):
		return
	for b in root.find_children("*", "Button", true, false):
		var btn := b as Button
		if btn.visible and not btn.disabled and btn.name != "CloseButton":
			btn.grab_focus()
			return


## Alt sınıf doldurur.
func _build() -> void:
	pass


func _panel(title_text: String, prompt_text: String = "", min_width: float = 380.0) -> VBoxContainer:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)

	# Kart: yatayda ortalı, dikeyde ekranın tamamını kullanır (taşma olmaz).
	var screen := root.get_viewport_rect().size
	var w := minf(min_width, screen.x - SCREEN_MARGIN * 2.0)
	var panel := PanelContainer.new()
	_card = panel
	root.add_child(panel)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -w * 0.5
	panel.offset_right = w * 0.5
	panel.offset_top = SCREEN_MARGIN
	panel.offset_bottom = -SCREEN_MARGIN

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 4)
	margin.add_child(outer)

	# Başlık satırı + her zaman görünen kapat düğmesi
	var head := HBoxContainer.new()
	outer.add_child(head)
	var title := _label(head, title_text, 12, Color(1, 0.84, 0.4))
	title.name = "Title"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := Button.new()
	close.name = "CloseButton"
	close.icon = load("res://art/ui/icon_close.png")
	close.flat = true
	close.tooltip_text = Controls.hint("Kapat (Esc)", "Kapat")
	close.custom_minimum_size = Vector2(28, 28) if Controls.is_touch() else Vector2(20, 20)
	close.expand_icon = Controls.is_touch()   # telefonda parmakla rahat basılsın
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func() -> void: _close(false))
	head.add_child(close)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	outer.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 5)
	scroll.add_child(vbox)
	_content = vbox

	if prompt_text != "":
		var prompt := _label(vbox, prompt_text, 10)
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
	b.custom_minimum_size = Vector2(0, 20)
	b.add_theme_font_size_override("font_size", 10)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## Alt sınıf en sonda çağırır: geri bildirim satırı + kaçış butonu.
func _footer(parent: Node) -> Label:
	var fb := _label(parent, "", 10)
	fb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
