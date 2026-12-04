extends "res://minigames/minigame_base.gd"

## JSON: { "pairs": [["sol","sağ"], ...] }
## Soldan bir, sağdan bir seç; eşleşirse ikisi de kilitlenir.

var _pairs: Array = []
var _left_buttons: Array[Button] = []
var _right_buttons: Array[Button] = []
var _right_pair: Array[int] = []
var _selected_left := -1
var _matched := 0


func _build() -> void:
	_pairs = data.get("pairs", [])
	if _pairs.is_empty():
		_pairs = [["?", "?"]]

	var title := "Python · %s" % str(data["topic"]) if data.has("topic") else "Mini Oyun · Eşleştirme"
	var v := _panel(title, str(data.get("prompt", "Eşleşen çiftleri bul.")))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	v.add_child(cols)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 4)
	cols.add_child(left_col)

	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 4)
	cols.add_child(right_col)

	for i in _pairs.size():
		var idx := i
		var b := _button(left_col, str(_pairs[i][0]), func() -> void: _pick_left(idx))
		_left_buttons.append(b)

	# Sağ taraf karıştırılır ki cevap sırayla bulunmasın
	var order: Array[int] = []
	for i in _pairs.size():
		order.append(i)
	order.shuffle()

	for pair_idx in order:
		var real := pair_idx
		var b := _button(right_col, str(_pairs[real][1]), func() -> void: _pick_right(real))
		_right_buttons.append(b)
		_right_pair.append(real)

	feedback = _footer(v)


func _pick_left(idx: int) -> void:
	if _left_buttons[idx].disabled:
		return
	_selected_left = idx
	for i in _left_buttons.size():
		_left_buttons[i].modulate = Color(1, 1, 0.55) if i == idx else Color(1, 1, 1)


func _pick_right(pair_idx: int) -> void:
	if _selected_left < 0:
		_fail("Önce soldan bir kutu seç.")
		return
	if pair_idx == _selected_left:
		_left_buttons[_selected_left].disabled = true
		_left_buttons[_selected_left].modulate = Color(0.6, 1, 0.6)
		for b in _right_buttons:
			if not b.disabled and b.text == str(_pairs[pair_idx][1]):
				b.disabled = true
				b.modulate = Color(0.6, 1, 0.6)
				break
		_selected_left = -1
		_matched += 1
		_ok("Eşleşti!")
		if _matched >= _pairs.size():
			await get_tree().create_timer(0.35).timeout
			_close(true)
	else:
		_fail("Eşleşmedi, tekrar dene.")
		_left_buttons[_selected_left].modulate = Color(1, 1, 1)
		_selected_left = -1
