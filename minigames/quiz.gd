extends "res://minigames/minigame_base.gd"

## Python sorusu (öğretici). Bir NPC birden fazla soru sorabilir; hepsi bilinince kazanılır.
##
## JSON:
## {
##   "topic": "Listeler: indeksleme",            (kartın başlığında görünür)
##   "questions": [
##     {
##       "question": "Bu kod ekrana ne yazar?",   (boşluk doldurmada: "Boşluğa ne gelmeli?")
##       "python": "x = 5\nprint(x * 2)",         (kodda boşluk "____" ile gösterilir)
##       "options": ["5", "10", "52"],
##       "correct": 1,                             (options içindeki doğru şıkkın sırası)
##       "hint": "Yanlışta gösterilir: düşündürür, cevabı söylemez.",
##       "explain": "Doğruda gösterilir: neden doğru olduğunu anlatır."
##     }
##   ]
## }
## Eski tek soru biçimi ("question"/"options"/"correct" en üstte) de çalışır.

const CODE_BG := Color(0.07, 0.09, 0.08)
const CODE_FG := Color(0.62, 0.92, 0.72)

var questions: Array = []
var index := 0
var _v: VBoxContainer
var _body: VBoxContainer
var _order: Array[int] = []       # ekrandaki sıra -> gerçek şık sırası
var _locked := false


func _build() -> void:
	questions = data.get("questions", [])
	if questions.is_empty() and data.has("question"):
		questions = [data]
	if questions.is_empty():
		questions = [{"question": "?", "options": ["Tamam"], "correct": 0}]

	var title := "Python · %s" % str(data.get("topic", "Soru"))
	_v = _panel(title, "", 400.0)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 4)
	_v.add_child(_body)
	feedback = _footer(_v)
	_show_question()


func _code_box(parent: Node, code: String) -> void:
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = CODE_BG
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	box.add_theme_stylebox_override("panel", sb)
	parent.add_child(box)

	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "Courier New", "monospace"])
	var l := Label.new()
	l.text = code.replace("\t", "    ")
	l.add_theme_font_override("font", mono)
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", CODE_FG)
	box.add_child(l)


func _show_question() -> void:
	_locked = false
	for c in _body.get_children():
		c.queue_free()
	if feedback:
		feedback.text = ""

	var q: Dictionary = questions[index]
	if questions.size() > 1:
		_label(_body, "Soru %d / %d" % [index + 1, questions.size()], 9, Color(0.7, 0.66, 0.55))
	var text := _label(_body, str(q.get("question", "?")), 10)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if q.has("python"):
		_code_box(_body, str(q["python"]))

	var options: Array = q.get("options", [])
	_order.clear()
	for i in options.size():
		_order.append(i)
	_order.shuffle()

	var grid := GridContainer.new()
	grid.columns = 2 if options.size() >= 4 and _short(options) else 1
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	_body.add_child(grid)
	for shown in _order.size():
		var real := _order[shown]
		var b := _button(grid, str(options[real]), func() -> void: _answer(real))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Şıklara baştan odak verilmez; hiçbiri seçilmiş gibi görünmesin.
	_fit_card.call_deferred()


func _short(options: Array) -> bool:
	for o in options:
		if str(o).length() > 18:
			return false
	return true


func _answer(real_idx: int) -> void:
	if _locked or solved:
		return
	var q: Dictionary = questions[index]
	if real_idx == int(q.get("correct", 0)):
		_locked = true
		_ok("Doğru! " + str(q.get("explain", "")))
		_add_next_button()
	else:
		_fail("Olmadı. " + str(q.get("hint", "Kodu satır satır, bilgisayar gibi oku.")))


func _add_next_button() -> void:
	var last := index >= questions.size() - 1
	var b := _button(_body, "Bitir ✓" if last else "Sonraki soru →", _next)
	if not Controls.is_touch():
		b.grab_focus.call_deferred()   # masaüstünde E / Enter ile geçilsin
	_fit_card.call_deferred()


func _next() -> void:
	if index >= questions.size() - 1:
		_close(true)
		return
	index += 1
	_show_question()


## Testler için: o anki sorunun doğru şıkkını seçip ilerler.
func answer_correct() -> void:
	_answer(int(questions[index].get("correct", 0)))
	_next()
