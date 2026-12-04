extends CanvasLayer

## JSON'dan gelen satırları daktilo efektiyle gösterir.
## E / Boşluk / Enter / tıklama ile ilerler. Esc konuşmayı keser
## (mini oyun açılmaz; NPC'ye tekrar E ile dönülür).

const CPS := 45.0

var _lines: Array = []
var _index := 0
var _active := false
var _npc: Node = null
var _typed := 0.0

@onready var name_label: Label = $Root/Panel/Margin/VBox/NameLabel
@onready var text_label: RichTextLabel = $Root/Panel/Margin/VBox/TextLabel
@onready var hint_label: Label = $Root/Panel/Margin/VBox/HintLabel


func _ready() -> void:
	add_to_group("dialogue_box")
	$Root.hide()


func start(npc: Node, speaker: String, lines: Array) -> void:
	_npc = npc
	name_label.text = speaker
	_lines = lines if lines.size() > 0 else ["..."]
	_index = 0
	_active = true
	GameState.ui_blocking = true
	$Root.show()
	_show_line()


## Testler/otomasyon için: o an gösterilen satırın tam metni.
func dialogue_text() -> String:
	return text_label.text


func _show_line() -> void:
	text_label.text = str(_lines[_index])
	text_label.visible_characters = 0
	_typed = 0.0
	hint_label.text = "E / tık → devam     Esc → çık"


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
