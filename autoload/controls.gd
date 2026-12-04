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
