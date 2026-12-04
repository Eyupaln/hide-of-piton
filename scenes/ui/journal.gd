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

## Kâğıt üstünde mürekkep renkleri (koyu zemin değil, kareli sayfa).
const INK := Color("3a2a1c")
const INK_SOFT := Color("6b5a48")
const INK_FAINT := Color("9a8f80")
const INK_BLUE := Color("2f5d8a")
const INK_RED := Color("a8432a")
const INK_TEAL := Color("1f6f73")

var _open := false
var _root: Control
var _dim: ColorRect
var _slide: Control   # animasyon taşıyıcısı (tam ekran, payı yok)
var _book: Control
var _bag: TextureRect
var _summary: Label
var _list: VBoxContainer
var _guess_hint: Label
var _index: Dictionary = {}
var _tween: Tween


func _ready() -> void:
	layer = 25   # dokunmatik düğmelerin (20) üstünde: defter açılınca onlar altta kalır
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


func _style(path: String, l: int, t: int, r: int, b: int, tile := false) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.texture_margin_left = l
	sb.texture_margin_top = t
	sb.texture_margin_right = r
	sb.texture_margin_bottom = b
	if tile:
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return sb


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.04, 0.03, 0.55)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_dim)

	_slide = Control.new()
	_slide.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_slide)

	var m: Dictionary = Controls.safe_margins(get_viewport())
	_book = Control.new()
	_book.set_anchors_preset(Control.PRESET_FULL_RECT)
	_book.offset_left = 18.0 + m["left"]
	_book.offset_top = 14.0 + m["top"]
	_book.offset_right = -18.0 - m["right"]
	_book.offset_bottom = -8.0 - m["bottom"]
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide.add_child(_book)

	# Deri kapak
	var cover := Panel.new()
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.add_theme_stylebox_override("panel", _style("res://art/ui/journal_cover.png", 12, 12, 12, 12))
	_book.add_child(cover)

	# Kareli sayfa
	var page := PanelContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 8.0
	page.offset_top = 9.0
	page.offset_right = -8.0
	page.offset_bottom = -8.0
	page.add_theme_stylebox_override("panel", _style("res://art/ui/journal_page.png", 14, 6, 6, 6, true))
	_book.add_child(page)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 6)
	page.add_child(margin)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	margin.add_child(v)

	var title := Label.new()
	title.text = "DEDEKTİF DEFTERİ · %s" % GameState.PLAYER_NAME.to_upper()
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", INK)
	v.add_child(title)

	_summary = Label.new()
	_summary.add_theme_font_size_override("font_size", 9)
	_summary.add_theme_color_override("font_color", INK_SOFT)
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
	_guess_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guess_hint.add_theme_font_size_override("font_size", 9)
	_guess_hint.add_theme_color_override("font_color", INK_RED)
	v.add_child(_guess_hint)

	if not Controls.is_touch():
		var hint := Label.new()
		hint.text = "Tab / Esc → kapat"
		hint.add_theme_font_size_override("font_size", 8)
		hint.add_theme_color_override("font_color", INK_FAINT)
		v.add_child(hint)

	# Süsler: spiral, fotoğraf, kurdele (dokunmayı engellemez)
	var rings := TextureRect.new()
	rings.texture = load("res://art/ui/journal_rings.png")
	rings.stretch_mode = TextureRect.STRETCH_TILE
	rings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rings.anchor_right = 1.0
	rings.offset_left = 30.0
	rings.offset_right = -30.0
	rings.offset_top = -6.0
	rings.offset_bottom = 10.0
	_book.add_child(rings)

	var photo := TextureRect.new()
	photo.texture = load("res://art/ui/journal_photo.png")
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.anchor_left = 1.0
	photo.anchor_right = 1.0
	photo.offset_left = -92.0
	photo.offset_right = -62.0
	photo.offset_top = 6.0
	photo.offset_bottom = 40.0
	photo.rotation = 0.1
	_book.add_child(photo)

	var ribbon := TextureRect.new()
	ribbon.texture = load("res://art/ui/journal_ribbon.png")
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.anchor_left = 1.0
	ribbon.anchor_right = 1.0
	ribbon.offset_left = -50.0
	ribbon.offset_right = -40.0
	ribbon.offset_top = 6.0
	ribbon.offset_bottom = 50.0
	_book.add_child(ribbon)

	# Kapat düğmesi (telefonda tek çıkış yolu; masaüstünde de tıklanır)
	var close_btn := TextureButton.new()
	close_btn.texture_normal = load("res://art/ui/icon_close.png")
	close_btn.ignore_texture_size = true
	close_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	close_btn.anchor_left = 1.0
	close_btn.anchor_right = 1.0
	close_btn.offset_left = -30.0
	close_btn.offset_right = -4.0
	close_btn.offset_top = -6.0
	close_btn.offset_bottom = 20.0
	close_btn.tooltip_text = Controls.hint("Kapat (Tab)", "Kapat")
	close_btn.pressed.connect(close)
	_book.add_child(close_btn)

	# Çanta: defter bunun içinden çıkar (önde çizilir)
	_bag = TextureRect.new()
	_bag.texture = load("res://art/ui/journal_bag.png")
	_bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bag.anchor_left = 0.5
	_bag.anchor_right = 0.5
	_bag.anchor_top = 1.0
	_bag.anchor_bottom = 1.0
	_bag.offset_left = -48.0
	_bag.offset_right = 48.0
	_bag.offset_top = 0.0
	_bag.offset_bottom = 44.0
	_root.add_child(_bag)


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


## Çantadan çıkarma: çanta aşağıdan gelir, defter içinden hafif yatık fırlar
## ve yerine oturur, çanta geri iner.
func open() -> void:
	_open = true
	GameState.ui_blocking = true
	_refresh()
	_root.show()
	if _tween:
		_tween.kill()
	var h := get_viewport().get_visible_rect().size.y
	_slide.pivot_offset = _slide.size * 0.5
	_slide.position.y = h
	_slide.rotation = -0.12
	_dim.modulate.a = 0.0
	_bag.position.y = h
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_dim, "modulate:a", 1.0, 0.2)
	_tween.tween_property(_bag, "position:y", h - 40.0, 0.14).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_slide, "position:y", 0.0, 0.42).set_delay(0.1) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_slide, "rotation", 0.0, 0.42).set_delay(0.1) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_bag, "position:y", h + 4.0, 0.2).set_delay(0.42).set_ease(Tween.EASE_IN)


## Defter aşağı, çantaya geri kayar.
func close() -> void:
	_open = false
	GameState.ui_blocking = false
	if _tween:
		_tween.kill()
	var h := get_viewport().get_visible_rect().size.y
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_slide, "position:y", h, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(_slide, "rotation", 0.08, 0.22)
	_tween.tween_property(_dim, "modulate:a", 0.0, 0.22)
	_tween.chain().tween_callback(func() -> void:
		if not _open:
			_root.hide())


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
		header.add_theme_color_override("font_color", INK_BLUE)
		_list.add_child(header)

		for npc in by_zone[zone]:
			var label := "%s (%s)" % [str(npc.get("name", "?")), str(npc.get("role", ""))]
			_add_row(str(npc.get("id", "")), label, bool(npc.get("red_herring", false)))

	_add_radio_log()

	_guess_hint.text = (
		Controls.hint("Piton nerede? Sera, kafe arkası ya da kaya havuzu: oraya git ve E'ye bas.",
			"Piton nerede? Sera, kafe arkası ya da kaya havuzu: oraya git ve büyütece dokun.")
		if GameState.backyard_unlocked
		else Controls.hint("Yeterince sağlam ipucu toplayınca arka bahçe kapısı açılır.  İpucuna tıkla → işaretle.",
			"Yeterince sağlam ipucu toplayınca arka bahçe kapısı açılır.  İpucuna dokun → işaretle.")
	)


const MARK_TEXT := {"dogru": "  [✓ doğru gibi]", "supheli": "  [? şüpheli]"}
const MARK_COLOR := {
	"dogru": Color("2e7d32"),
	"supheli": Color("b03a2e"),
}


func _add_row(npc_id: String, npc_name: String, _red: bool) -> void:
	var has_clue: bool = GameState.collected_clues.has(npc_id)
	var text := "%s: %s" % [npc_name, str(GameState.collected_clues.get(npc_id, "?"))]
	var color := INK

	if not has_clue:
		var row := Label.new()
		row.text = text + "  — henüz ipucu yok"
		row.add_theme_font_size_override("font_size", 9)
		row.add_theme_color_override("font_color", INK_FAINT)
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
	b.focus_mode = Control.FOCUS_NONE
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
	_section("⚠ ÇELİŞKİLER", INK_RED)
	for red_id in found:
		var by: String = found[red_id]["by"]
		_note("%s ↔ %s
   %s: \"%s\"" % [
			GameState.npc_names.get(red_id, red_id),
			GameState.npc_names.get(by, by),
			GameState.npc_names.get(by, by),
			found[red_id]["text"],
		], Color("7a3b20"))


## Kaçırılan telsiz mesajları buradan okunur (en yeni üstte).
func _add_radio_log() -> void:
	if GameState.radio_log.is_empty():
		return
	_section("TELSİZ KAYDI", INK_TEAL)
	for i in range(GameState.radio_log.size() - 1, -1, -1):
		var e: Dictionary = GameState.radio_log[i]
		_note("%s: %s" % [e["speaker"], e["text"]], Color("2d5d60"))
