extends CanvasLayer

## Telefon kontrolleri: sol altta joystick, sağ altta düğmeler.
## Yalnızca telefonda görünür (masaüstünde denemek için: godot -- --touch).
## Defter, diyalog ya da mini oyun açıkken hepsi gizlenir; onların kendi düğmeleri var.
##
## Joystick hareket eylemlerini (move_*) gücüyle birlikte basar; oyuncu
## Input.get_vector ile okuduğu için klavyeyle aynı yoldan yürür.
## Düğmeler klavye eylemlerini gönderir:
##   büyük yeşil  -> interact (E)     konuş / incele / devam
##   defter       -> journal (Tab)
##   telsiz       -> radio_next (R)   yalnız bekleyen mesaj varken
## Telefonun geri tuşu Esc gibi davranır (oyundan çıkmaz).

const JOY_RADIUS := 30.0        # topuzun gidebileceği en uzak mesafe
const EDGE := 14.0              # ekran kenarından (ve kamera deliğinden) boşluk
const DEADZONE := 0.2
const MOVE_ACTIONS := ["move_left", "move_right", "move_up", "move_down"]

var _base: Sprite2D
var _knob: Sprite2D
var _joy_touch := -1
var _joy_center := Vector2.ZERO
## düğme adı -> {sprite, action, radius, touch}
var _buttons: Dictionary = {}
var _enabled := false


func _ready() -> void:
	layer = 20
	add_to_group("touch_controls")
	_enabled = Controls.is_touch()
	_base = _sprite("res://art/ui/joy_base.png")
	_knob = _sprite("res://art/ui/joy_knob.png")
	_add_button("action", "res://art/ui/touch_action.png", "interact", 24.0)
	_add_button("journal", "res://art/ui/touch_journal.png", "journal", 18.0)
	_add_button("radio", "res://art/ui/touch_radio.png", "radio_next", 18.0)
	visible = _enabled
	get_viewport().size_changed.connect(_layout)
	_layout()


func _sprite(path: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	add_child(s)
	return s


func _add_button(id: String, tex: String, action: String, radius: float) -> void:
	_buttons[id] = {"sprite": _sprite(tex), "action": action, "radius": radius, "touch": -1}


func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


## Ekranın içi: kenar payı + kamera deliği / çentik payı.
func _inner() -> Rect2:
	var s := _screen()
	var m: Dictionary = Controls.safe_margins(get_viewport())
	var tl := Vector2(m["left"] + EDGE, m["top"] + EDGE)
	var br := Vector2(s.x - m["right"] - EDGE, s.y - m["bottom"] - EDGE)
	return Rect2(tl, br - tl)


func _layout() -> void:
	var r := _inner()
	_joy_center = _home()
	if _joy_touch == -1:
		_base.position = _joy_center
		_knob.position = _joy_center
	var action := Vector2(r.end.x - 24, r.end.y - 24)
	_buttons["action"].sprite.position = action
	_buttons["journal"].sprite.position = action + Vector2(0, -52)
	_buttons["radio"].sprite.position = action + Vector2(-52, 0)


func _home() -> Vector2:
	var r := _inner()
	return Vector2(r.position.x + 40, r.end.y - 40)


func _process(_delta: float) -> void:
	if not _enabled:
		return
	# Defter / diyalog / mini oyun açıkken kontroller gizlenir (onların altında kalır).
	var blocking := GameState.ui_blocking
	_base.visible = not blocking
	_knob.visible = not blocking
	if blocking:
		if _joy_touch != -1:
			_release_joystick()
		for id in _buttons:
			if _buttons[id].touch != -1:
				_on_release(_buttons[id].touch)
	_buttons["action"].sprite.visible = not blocking
	_buttons["journal"].sprite.visible = not blocking
	_buttons["radio"].sprite.visible = not blocking and not Radio.inbox.is_empty()


## Bu nokta bir kontrolün üstünde mi? (Diyalog kutusu, dokunmadan doğan
## fare tıklamasını burada yok sayar; yoksa düğmeye basmak iki kez sayılırdı.)
func owns_point(p: Vector2) -> bool:
	if not _enabled:
		return false
	if _base.visible and _in_joy_zone(p):
		return true
	return _button_at(p) != ""


func _in_joy_zone(p: Vector2) -> bool:
	var s := _screen()
	return p.x < s.x * 0.4 and p.y > s.y * 0.35


func _button_at(p: Vector2) -> String:
	for id in _buttons:
		var b: Dictionary = _buttons[id]
		if b.sprite.visible and p.distance_to(b.sprite.position) <= b.radius + 4.0:
			return id
	return ""


func _input(event: InputEvent) -> void:
	if not _enabled:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_on_press(event.index, event.position)
		else:
			_on_release(event.index)
	elif event is InputEventScreenDrag and event.index == _joy_touch:
		_move_knob(event.position)
		get_viewport().set_input_as_handled()


func _on_press(index: int, p: Vector2) -> void:
	var id := _button_at(p)
	if id != "":
		_buttons[id].touch = index
		_buttons[id].sprite.modulate = Color(0.75, 0.75, 0.75)
		_send(_buttons[id].action, true)
		get_viewport().set_input_as_handled()
		return
	if _base.visible and _joy_touch == -1 and _in_joy_zone(p):
		_joy_touch = index
		# Joystick parmağın değdiği yerde açılır (ekrandan taşmadan).
		var r := _inner()
		_joy_center = Vector2(clampf(p.x, r.position.x + 30, r.end.x - 30),
				clampf(p.y, r.position.y + 30, r.end.y - 30))
		_base.position = _joy_center
		_move_knob(p)
		get_viewport().set_input_as_handled()


func _on_release(index: int) -> void:
	if index == _joy_touch:
		_release_joystick()
		return
	for id in _buttons:
		if _buttons[id].touch == index:
			_buttons[id].touch = -1
			_buttons[id].sprite.modulate = Color.WHITE
			_send(_buttons[id].action, false)


func _move_knob(p: Vector2) -> void:
	var v := (p - _joy_center).limit_length(JOY_RADIUS)
	_knob.position = _joy_center + v
	var dir := v / JOY_RADIUS
	if dir.length() < DEADZONE:
		dir = Vector2.ZERO
	_set_strength("move_left", maxf(0.0, -dir.x))
	_set_strength("move_right", maxf(0.0, dir.x))
	_set_strength("move_up", maxf(0.0, -dir.y))
	_set_strength("move_down", maxf(0.0, dir.y))


func _release_joystick() -> void:
	_joy_touch = -1
	for a in MOVE_ACTIONS:
		Input.action_release(a)
	_joy_center = _home()
	_base.position = _joy_center
	_knob.position = _joy_center


func _set_strength(action: String, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


## Klavyede tuşa basılmış gibi: hem eylem durumu hem _unhandled_input olayı.
func _send(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


## Telefonun geri tuşu: oyundan çıkmasın, Esc gibi davransın.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_send("pause", true)
		_send("pause", false)
