extends CanvasLayer

## Oyun sonu ekranı: kazandın / kaybettin + dedektif raporu + yeniden başlat.

const START_SCENE := "res://scenes/zones/zone_entrance.tscn"

var _root: Control
var _title: Label
var _text: Label
var _report: Label
var _won := false


func _ready() -> void:
	layer = 30
	_build()
	_root.hide()
	EventBus.game_won.connect(func() -> void: _show(true))
	EventBus.game_lost.connect(func() -> void: _show(false))


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320, 0)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 6)
	panel.add_child(margin)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	margin.add_child(v)

	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 16)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title)

	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 11)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(290, 0)
	v.add_child(_text)

	_report = Label.new()
	_report.add_theme_font_size_override("font_size", 10)
	_report.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7))
	v.add_child(_report)

	var again := Button.new()
	again.text = "Yeniden başlat"
	again.custom_minimum_size = Vector2(0, 20)
	again.add_theme_font_size_override("font_size", 11)
	again.pressed.connect(_restart)
	v.add_child(again)

	var quit := Button.new()
	quit.text = "Çıkış"
	quit.custom_minimum_size = Vector2(0, 18)
	quit.add_theme_font_size_override("font_size", 10)
	quit.pressed.connect(func() -> void: get_tree().quit())
	v.add_child(quit)


func _show(won: bool) -> void:
	_won = won
	GameState.ui_blocking = true
	if won:
		_title.text = "DAVA ÇÖZÜLDÜ"
		_title.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
		_text.text = "Zeytin serada, sıcak taşların üstünde uyuyor. Telsizde Musa: \"İyi iş, Dedektif %s.\"" % GameState.PLAYER_NAME
	else:
		_title.text = "DAVA KAPANDI"
		_title.add_theme_color_override("font_color", Color(1, 0.55, 0.5))
		_text.text = "Tahmin hakların bitti. Zeytin hâlâ kayıp — belki de hiç gitmek istemediği bir yerde."
	_report.text = report_text(GameState.score(), won)
	_root.show()


static func report_text(s: Dictionary, won: bool) -> String:
	var secs: int = s["seconds"]
	var lines := [
		"Süre: %02d:%02d" % [secs / 60, secs % 60],
		"Bulunan ipucu: %d / 12" % s["clues"],
		"Doğru işaret: %d    Yanlış işaret: %d" % [s["right_marks"], s["wrong_marks"]],
		"Yanlış arama: %d" % s["wrong_guesses"],
	]
	if won:
		lines.append("Puan: %d  —  %s" % [s["points"], s["rank"]])
	return "
".join(lines)


func _restart() -> void:
	GameState.reset()
	Radio.reset()
	ZoneManager.reset()
	GameState.ui_blocking = false
	_root.hide()
	var error := get_tree().change_scene_to_file(START_SCENE)
	if error != OK:
		push_error("Başlangıç bölgesi açılamadı: %s" % START_SCENE)
