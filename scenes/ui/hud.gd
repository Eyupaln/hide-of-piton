extends CanvasLayer

## HUD: sol üstte küçük ahşap panel → [defter] ipucu sayısı, [kalp] x tahmin hakkı,
## [kilit] arka bahçe kapısı. İkonlar art/ui/ altında (tools/build_ui.py).
## Bölgeye girince üstte bölge adını birkaç saniye gösterir.

@onready var label: Label = $Label

var _zone_label: Label
var _clue_count: Label
var _hearts: Array[TextureRect] = []
var _lock: TextureRect

const TEX_HEART := preload("res://art/ui/icon_heart_full.png")
const TEX_HEART_EMPTY := preload("res://art/ui/icon_heart_empty.png")
const TEX_LOCK := preload("res://art/ui/icon_lock_closed.png")
const TEX_UNLOCK := preload("res://art/ui/icon_lock_open.png")


func _ready() -> void:
	EventBus.clue_found.connect(_on_clue_found)
	GameState.clue_added.connect(func(_id: String) -> void: _refresh())
	GameState.guesses_changed.connect(func(_l: int) -> void: _refresh())
	EventBus.backyard_unlocked.connect(_refresh)
	EventBus.game_lost.connect(_refresh)
	EventBus.zone_entered.connect(_on_zone_entered)
	_make_zone_label()
	_make_bar()
	_refresh()


func _icon(parent: Node, tex: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	parent.add_child(t)
	return t


func _make_bar() -> void:
	label.hide()   # eski düz metin; testler/okuma için metni güncel tutuluyor
	var panel := PanelContainer.new()
	var m: Dictionary = Controls.safe_margins(get_viewport())
	panel.position = Vector2(6 + m["left"], 4 + m["top"])   # telefonda kamera deliğinden içeri
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	panel.add_child(row)

	_icon(row, preload("res://art/ui/icon_notebook.png")).tooltip_text = "Defterdeki ipucu"
	_clue_count = Label.new()
	_clue_count.custom_minimum_size = Vector2(12, 0)
	row.add_child(_clue_count)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(4, 0)
	row.add_child(gap)

	for i in GameState.MAX_GUESSES:
		_hearts.append(_icon(row, TEX_HEART))

	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(4, 0)
	row.add_child(gap2)
	_lock = _icon(row, TEX_LOCK)


func _make_zone_label() -> void:
	_zone_label = Label.new()
	_zone_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_zone_label.offset_left = -120.0
	_zone_label.offset_right = 120.0
	_zone_label.offset_top = 218.0
	_zone_label.offset_bottom = 242.0
	_zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zone_label.add_theme_font_size_override("font_size", 11)
	_zone_label.add_theme_color_override("font_color", Color(1, 0.87, 0.5))
	_zone_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_zone_label.add_theme_constant_override("shadow_offset_x", 1)
	_zone_label.add_theme_constant_override("shadow_offset_y", 1)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.05, 0.72)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	_zone_label.add_theme_stylebox_override("normal", sb)
	_zone_label.modulate.a = 0.0
	add_child(_zone_label)


func _on_zone_entered(title: String) -> void:
	_zone_label.text = title
	_zone_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(_zone_label, "modulate:a", 0.0, 0.8)


func _on_clue_found(_npc_id: String, _clue: String) -> void:
	_refresh()


func _refresh() -> void:
	var door := "açık" if GameState.backyard_unlocked else "kilitli"
	# Doğru ipucu sayısı gösterilmez: yanlış ipuçlarını ele verirdi.
	if _clue_count:
		_clue_count.text = str(GameState.clue_count())
		for i in _hearts.size():
			_hearts[i].texture = TEX_HEART if i < GameState.guesses_left else TEX_HEART_EMPTY
		_lock.texture = TEX_UNLOCK if GameState.backyard_unlocked else TEX_LOCK
	label.text = "Defter: %d ipucu   Tahmin: %d   Arka bahçe: %s" % [
		GameState.clue_count(),
		GameState.guesses_left,
		door,
	]
