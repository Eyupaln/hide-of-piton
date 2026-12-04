extends CanvasLayer

## JSON'dan gelen satırları daktilo efektiyle gösterir.
## E / Boşluk / Enter / tıklama ile ilerler. Esc konuşmayı keser
## (mini oyun açılmaz; NPC'ye tekrar E ile dönülür).
## Telefonda: kutuya ya da ekrana dokununca ilerler, köşedeki çarpı konuşmadan çıkar.

const CPS := 45.0

var _lines: Array = []
var _index := 0
var _active := false
var _npc: Node = null
var _typed := 0.0

@onready var name_label: Label = $Root/Panel/Margin/VBox/NameLabel
@onready var text_label: RichTextLabel = $Root/Panel/Margin/VBox/TextLabel
@onready var hint_label: Label = $Root/Panel/Margin/VBox/HintLabel


var _close_btn: TextureButton
var _tween: Tween
var _portrait_box: Control
var _portrait: TextureRect


func _ready() -> void:
	add_to_group("dialogue_box")
	$Root.hide()
	# Kutunun kendisine dokunmak da ilerletsin (önceden panel dokunmayı yutuyordu).
	var panel: Control = $Root/Panel
	for c in panel.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.gui_input.connect(_on_panel_input)
	_make_portrait()
	_make_close_button()


## Konuşanın portresi, metnin solunda (art/portraits/<id>.png).
func _make_portrait() -> void:
	var margin: Node = $Root/Panel/Margin
	var vbox: Control = $Root/Panel/Margin/VBox
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.remove_child(vbox)
	margin.add_child(row)

	_portrait_box = Control.new()
	_portrait_box.custom_minimum_size = Vector2(68, 68)
	_portrait_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_portrait_box)

	var frame := TextureRect.new()
	frame.texture = load("res://art/ui/portrait_frame.png")
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_box.add_child(frame)

	_portrait = TextureRect.new()
	_portrait.position = Vector2(2, 2)
	_portrait.size = Vector2(64, 64)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_box.add_child(_portrait)

	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(vbox)
	_portrait_box.hide()


## Kimin portresi? "Defter" notları ve arama noktaları dedektifin kendisi.
func _portrait_id(npc: Node, speaker: String) -> String:
	if speaker == "Defter":
		return "player"
	if npc != null and npc.has_method("portrait_id"):
		return npc.portrait_id()
	return ""


func _set_portrait(id: String) -> void:
	var path := "res://art/portraits/%s.png" % id
	if id != "" and ResourceLoader.exists(path):
		_portrait.texture = load(path)
		_portrait_box.show()
	else:
		_portrait.texture = null
		_portrait_box.hide()


## Testler için: gösterilen portrenin kimliği ("" = yok).
func portrait_shown() -> String:
	if not _portrait_box.visible or _portrait.texture == null:
		return ""
	return _portrait.texture.resource_path.get_file().get_basename()


func _make_close_button() -> void:
	_close_btn = TextureButton.new()
	_close_btn.texture_normal = load("res://art/ui/icon_close.png")
	_close_btn.ignore_texture_size = true
	_close_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_close_btn.anchor_left = 1.0
	_close_btn.anchor_right = 1.0
	_close_btn.anchor_top = 1.0
	_close_btn.anchor_bottom = 1.0
	_close_btn.offset_left = -42.0
	_close_btn.offset_right = -14.0
	_close_btn.offset_top = -118.0
	_close_btn.offset_bottom = -90.0
	_close_btn.pressed.connect(cancel)
	_close_btn.visible = Controls.is_touch()
	$Root.add_child(_close_btn)


func _on_panel_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if _active and mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		$Root/Panel.accept_event()


## Kutu aşağıdan kayarak gelir.
func _slide_in() -> void:
	var root: Control = $Root
	if _tween:
		_tween.kill()
	root.position.y = 40.0
	root.modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(root, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(root, "modulate:a", 1.0, 0.12)


func start(npc: Node, speaker: String, lines: Array) -> void:
	_npc = npc
	name_label.text = speaker
	_set_portrait(_portrait_id(npc, speaker))
	_lines = lines if lines.size() > 0 else ["..."]
	_index = 0
	var was_active := _active
	_active = true
	GameState.ui_blocking = true
	$Root.show()
	if not was_active:
		_slide_in()
	_show_line()


## Testler/otomasyon için: o an gösterilen satırın tam metni.
func dialogue_text() -> String:
	return text_label.text


func _show_line() -> void:
	text_label.text = str(_lines[_index])
	text_label.visible_characters = 0
	_typed = 0.0
	hint_label.text = Controls.hint("E / tık → devam     Esc → çık", "dokun → devam")


func _process(delta: float) -> void:
	if not _active:
		return
	var total := text_label.get_total_character_count()
	if text_label.visible_characters < total:
		_typed += CPS * delta
		text_label.visible_characters = int(_typed)


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	var advance := event.is_action_pressed("interact")
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and not _on_touch_control(mb.position):
		advance = true
	if advance:
		_advance()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		cancel()
		get_viewport().set_input_as_handled()


## Telefonda dokunma bir de fare tıklaması üretir; joystick ya da düğmeye
## dokunmak konuşmayı ayrıca ilerletmesin.
func _on_touch_control(p: Vector2) -> bool:
	var tc := get_tree().get_first_node_in_group("touch_controls")
	return tc != null and tc.owns_point(p)


## Konuşmayı yarıda keser; NPC'ye "bitti" haberi gitmez.
func cancel() -> void:
	if not _active:
		return
	_active = false
	$Root.hide()
	GameState.ui_blocking = false
	if _npc and _npc.has_method("on_dialogue_cancelled"):
		_npc.on_dialogue_cancelled()


func _advance() -> void:
	var total := text_label.get_total_character_count()
	if text_label.visible_characters < total:
		text_label.visible_characters = total
		return

	_index += 1
	if _index >= _lines.size():
		_close()
	else:
		_show_line()


func _close() -> void:
	_active = false
	$Root.hide()
	GameState.ui_blocking = false
	if _npc and _npc.has_method("on_dialogue_finished"):
		_npc.on_dialogue_finished()
