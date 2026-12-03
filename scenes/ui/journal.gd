extends CanvasLayer

## Dedektif defteri: Tab ile açılır/kapanır.
## Bölgeye göre 12 NPC'yi listeler, toplanan ipuçlarını gösterir.
## Arka bahçe açıldıysa final tahmin düğmeleri de burada.

const ZONE_ORDER := ["entrance", "cafe", "animals", "backyard"]
const ZONE_NAMES := {
	"entrance": "GİRİŞ",
	"cafe": "KAFE",
	"animals": "SÜRÜNGENLER",
	"backyard": "ARKA BAHÇE",
}
const LOCATION_NAMES := {
	"sera": "Sera",
	"kafe_arkasi": "Kafe arkası",
	"kaya_havuzu": "Kaya havuzu",
}

var _open := false
var _root: Control
var _summary: Label
var _list: VBoxContainer
var _guess_row: HBoxContainer
var _guess_hint: Label
var _index: Dictionary = {}


func _ready() -> void:
	layer = 15
	add_to_group("journal")
	_load_index()
	_build()
	_root.hide()


func _load_index() -> void:
	var f := FileAccess.open("res://data/index.json", FileAccess.READ)
	if f == null:
		push_error("index.json açılamadı")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_index = parsed


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 24.0
	panel.offset_top = 12.0
	panel.offset_right = -24.0
	panel.offset_bottom = -12.0
	_root.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	margin.add_child(v)

	var title := Label.new()
	title.text = "DEDEKTİF DEFTERİ"
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color(1, 0.84, 0.4))
	v.add_child(title)

	_summary = Label.new()
	_summary.add_theme_font_size_override("font_size", 9)
	_summary.add_theme_color_override("font_color", Color(0.72, 0.75, 0.78))
	v.add_child(_summary)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)

	_guess_hint = Label.new()
	_guess_hint.add_theme_font_size_override("font_size", 9)
	_guess_hint.add_theme_color_override("font_color", Color(0.9, 0.7, 0.5))
	v.add_child(_guess_hint)

	_guess_row = HBoxContainer.new()
	_guess_row.add_theme_constant_override("separation", 6)
	v.add_child(_guess_row)

	var hint := Label.new()
	hint.text = "Tab / Esc → kapat"
	hint.add_theme_font_size_override("font_size", 9)
	hint.add_theme_color_override("font_color", Color(0.6, 0.62, 0.65))
	v.add_child(hint)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("journal"):
		if _open:
			close()
		elif not GameState.ui_blocking:
			open()
		get_viewport().set_input_as_handled()
	elif _open and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	_open = true
	GameState.ui_blocking = true
	_refresh()
	_root.show()


func close() -> void:
	_open = false
	GameState.ui_blocking = false
	_root.hide()


func _refresh() -> void:
	_summary.text = "Doğru ipucu: %d/%d     Tahmin hakkı: %d     Arka bahçe: %s" % [
		GameState.true_clue_count(),
		GameState.REQUIRED_CLUES,
		GameState.guesses_left,
		"açık" if GameState.backyard_unlocked else "kilitli",
	]

	for child in _list.get_children():
		child.queue_free()

	var npcs: Array = _index.get("npcs", [])
	var by_zone := {}
	for npc in npcs:
		var zone := str(npc.get("zone", ""))
		if not by_zone.has(zone):
			by_zone[zone] = []
		by_zone[zone].append(npc)

	for zone in ZONE_ORDER:
		if not by_zone.has(zone):
			continue
		var header := Label.new()
		header.text = str(ZONE_NAMES.get(zone, zone.to_upper()))
		header.add_theme_font_size_override("font_size", 10)
		header.add_theme_color_override("font_color", Color(0.55, 0.8, 0.95))
		_list.add_child(header)

		for npc in by_zone[zone]:
			_add_row(str(npc.get("id", "")), str(npc.get("name", "?")), bool(npc.get("red_herring", false)))

	_guess_hint.text = (
		"Final tahmini: piton nerede?"
		if GameState.backyard_unlocked
		else "5 doğru ipucu toplayınca arka bahçe ve final tahmini açılır."
	)
	_rebuild_guesses()


func _add_row(npc_id: String, npc_name: String, red: bool) -> void:
	var has_clue: bool = GameState.collected_clues.has(npc_id)
	var is_red: bool = GameState.red_herrings.has(npc_id)
	var suffix := ""
	if has_clue and is_red:
		suffix = "  [şüpheli]"
	elif not has_clue:
		suffix = "  — henüz konuşulmadı"

	var row := Label.new()
	row.text = "%s: %s%s" % [npc_name, str(GameState.collected_clues.get(npc_id, "?")), suffix]
	row.add_theme_font_size_override("font_size", 9)
	row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not has_clue:
		row.add_theme_color_override("font_color", Color(0.5, 0.5, 0.55))
	elif is_red:
		row.add_theme_color_override("font_color", Color(0.95, 0.62, 0.55))
	else:
		row.add_theme_color_override("font_color", Color(0.85, 0.9, 0.85))
	_list.add_child(row)


func _rebuild_guesses() -> void:
	for child in _guess_row.get_children():
		child.queue_free()

	if not GameState.backyard_unlocked:
		return

	for loc in GameState.locations:
		var key := str(loc)
		var b := Button.new()
		b.text = str(LOCATION_NAMES.get(key, key))
		b.add_theme_font_size_override("font_size", 9)
		b.custom_minimum_size = Vector2(0, 20)
		b.pressed.connect(func() -> void: _guess(key))
		_guess_row.add_child(b)


func _guess(location: String) -> void:
	if not GameState.backyard_unlocked:
		return
	close()
	GameState.try_guess(location)
