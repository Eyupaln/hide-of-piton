extends CanvasLayer

## Basit HUD: toplanan doğru ipucu, kalan tahmin hakkı, kapı durumu.

@onready var label: Label = $Label


func _ready() -> void:
	EventBus.clue_found.connect(_on_clue_found)
	EventBus.backyard_unlocked.connect(_refresh)
	EventBus.game_lost.connect(_refresh)
	_refresh()


func _on_clue_found(_npc_id: String, _clue: String) -> void:
	_refresh()


func _refresh() -> void:
	var door := "açık" if GameState.backyard_unlocked else "kilitli"
	label.text = "İpucu: %d/%d   Tahmin: %d   Arka bahçe: %s" % [
		GameState.true_clue_count(),
		GameState.REQUIRED_CLUES,
		GameState.guesses_left,
		door,
	]
