extends Node

## Klavye eşlemeleri kodda tanımlanır; project.godot içine elle
## InputEvent yazmaya gerek kalmaz. Yeni tuş eklemek için BINDINGS'i düzenle.

const BINDINGS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"interact": [KEY_E, KEY_SPACE, KEY_ENTER],
	"journal": [KEY_TAB],
	"radio_next": [KEY_R],
	"pause": [KEY_ESCAPE],
}


func _ready() -> void:
	for action in BINDINGS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for key in BINDINGS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)


# ------------------------------------------------------------ telefon / dokunmatik

## Testlerde telefonu taklit etmek için.
var force_touch := false


## Telefonda mı oynanıyor? (Android, ya da masaüstünde: godot -- --touch)
## Dokunmatik ekranlı dizüstüler masaüstü sayılır; orada klavye ipuçları kalsın.
func is_touch() -> bool:
	return force_touch or OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()


## Ekranda tuş adı yerine telefonda başka söz: hint("E'ye bas", "büyütece dokun").
func hint(desktop: String, touch: String) -> String:
	return touch if is_touch() else desktop


## Kamera deliği / çentik / yuvarlak köşe payı, oyun pikseli cinsinden.
## Masaüstünde hepsi 0.
func safe_margins(vp: Viewport) -> Dictionary:
	var out := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if not OS.has_feature("mobile"):
		return out
	var win := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if win.x <= 0.0 or win.y <= 0.0 or safe.size.x <= 0.0:
		return out
	var f := vp.get_visible_rect().size / win
	out["left"] = maxf(0.0, safe.position.x) * f.x
	out["top"] = maxf(0.0, safe.position.y) * f.y
	out["right"] = maxf(0.0, win.x - safe.end.x) * f.x
	out["bottom"] = maxf(0.0, win.y - safe.end.y) * f.y
	return out


## NPC başında "buraya basabilirsin" simgesi: masaüstünde E tuşu, telefonda balon.
func interact_icon() -> Texture2D:
	return load("res://art/ui/icon_talk.png" if is_touch() else "res://art/ui/icon_key_e.png")
