extends CanvasLayer

## Dedektif defteri: Tab ile açılır/kapanır.
## Bölgeye göre 12 NPC'yi listeler, toplanan ipuçlarını gösterir.
## Oyuncu her ipucuna tıklayıp "doğru gibi / şüpheli" diye kendisi işaretler.
## Final tahmini burada yapılmaz: oyuncu aradığı yere gidip E'ye basar.

const ZONE_ORDER := ["entrance", "cafe", "animals", "backyard"]
const ZONE_NAMES := {
	"entrance": "GİRİŞ",
	"cafe": "KAFE",
	"animals": "SÜRÜNGENLER",
	"backyard": "ARKA BAHÇE",
}

var _open := false
var _root: Control
var _summary: Label
var _list: VBoxContainer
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
	_summary.text = "Toplanan ipucu: %d     Tahmin hakkı: %d     Arka bahçe: %s" % [
		GameState.clue_count(),
		GameState.guesses_left,
		"açık" if GameState.backyard_unlocked else "kilitli",
	]

	for child in _list.get_children():
		child.queue_free()

	# Çelişkiler en üstte: oyuncunun karar vermesi gereken yer burası.
	_add_contradictions()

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
			var label := "%s (%s)" % [str(npc.get("name", "?")), str(npc.get("role", ""))]
			_add_row(str(npc.get("id", "")), label, bool(npc.get("red_herring", false)))

	_add_radio_log()

	_guess_hint.text = (
		"Piton nerede? Sera, kafe arkası ya da kaya havuzu: oraya git ve E'ye bas."
		if GameState.backyard_unlocked
		else "Yeterince sağlam ipucu toplayınca arka bahçe kapısı açılır.  İpucuna tıkla → işaretle."
	)


const MARK_TEXT := {"dogru": "  [✓ doğru gibi]", "supheli": "  [? şüpheli]"}
const MARK_COLOR := {
	"dogru": Color(0.62, 0.92, 0.62),
	"supheli": Color(0.95, 0.62, 0.55),
}


func _add_row(npc_id: String, npc_name: String, _red: bool) -> void:
	var has_clue: bool = GameState.collected_clues.has(npc_id)
	var text := "%s: %s" % [npc_name, str(GameState.collected_clues.get(npc_id, "?"))]
	var color := Color(0.85, 0.9, 0.85)

	if not has_clue:
		var row := Label.new()
		row.text = text + "  — henüz ipucu yok"
		row.add_theme_font_size_override("font_size", 9)
		row.add_theme_color_override("font_color", Color(0.5, 0.5, 0.55))
		_list.add_child(row)
		return

	var mark := str(GameState.clue_marks.get(npc_id, ""))
	text += str(MARK_TEXT.get(mark, ""))
	color = MARK_COLOR.get(mark, color)

	# Tıklanabilir satır: işaret döngüsü.
	var b := Button.new()
	b.flat = true
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 9)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, color)
	b.tooltip_text = "Tıkla: doğru gibi / şüpheli / işaretsiz"
	b.pressed.connect(func() -> void:
		GameState.cycle_mark(npc_id)
		_refresh())
	_list.add_child(b)


func _section(text: String, color: Color) -> void:
	var header := Label.new()
	header.text = text
	header.add_theme_font_size_override("font_size", 10)
	header.add_theme_color_override("font_color", color)
	_list.add_child(header)


func _note(text: String, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", color)
	_list.add_child(l)


## Defterde iki tarafı da bulunan çelişkiler. Hangisinin yalan olduğunu oyuncu seçer.
func _add_contradictions() -> void:
	var found := GameState.found_contradictions()
	if found.is_empty():
		return
	_section("⚠ ÇELİŞKİLER", Color(1, 0.7, 0.35))
	for red_id in found:
		var by: String = found[red_id]["by"]
		_note("%s ↔ %s
   %s: \"%s\"" % [
			GameState.npc_names.get(red_id, red_id),
			GameState.npc_names.get(by, by),
			GameState.npc_names.get(by, by),
			found[red_id]["text"],
		], Color(0.98, 0.85, 0.65))


## Kaçırılan telsiz mesajları buradan okunur (en yeni üstte).
func _add_radio_log() -> void:
	if GameState.radio_log.is_empty():
		return
	_section("TELSİZ KAYDI", Color(0.39, 0.77, 0.81))
	for i in range(GameState.radio_log.size() - 1, -1, -1):
		var e: Dictionary = GameState.radio_log[i]
		_note("%s: %s" % [e["speaker"], e["text"]], Color(0.75, 0.85, 0.86))
