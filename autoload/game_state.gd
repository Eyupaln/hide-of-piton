extends Node

## Toplanan ipuçları, kalan tahmin hakkı ve konuşulan NPC'ler.
## Sahne geçişlerinde veri kaybolmasın diye autoload.

signal guesses_changed(left: int)

const MAX_GUESSES := 3
const REQUIRED_CLUES := 5

var collected_clues: Dictionary = {}   # npc_id -> clue metni
var red_herrings: Dictionary = {}      # kırmızı balık ipuçları (yanlış)
var talked_to: Array[String] = []
var guesses_left: int = MAX_GUESSES
var backyard_unlocked := false

## Diyalog/mini oyun açıkken oyuncu hareket etmesin diye UI tarafından set edilir.
var ui_blocking := false

var correct_location := "sera"
var locations := ["sera", "kafe_arkasi", "kaya_havuzu"]


func add_clue(npc_id: String, clue: String, is_red_herring: bool = false) -> void:
	if collected_clues.has(npc_id):
		return
	collected_clues[npc_id] = clue
	if is_red_herring:
		red_herrings[npc_id] = clue
	else:
		EventBus.clue_found.emit(npc_id, clue)
	_check_unlock()


func mark_talked(npc_id: String) -> void:
	if not talked_to.has(npc_id):
		talked_to.append(npc_id)
		EventBus.dialogue_started.emit(npc_id)


func true_clue_count() -> int:
	return collected_clues.size() - red_herrings.size()


func _check_unlock() -> void:
	if backyard_unlocked:
		return
	if true_clue_count() >= REQUIRED_CLUES:
		backyard_unlocked = true
		EventBus.backyard_unlocked.emit()


func try_guess(location: String) -> bool:
	if location == correct_location:
		EventBus.game_won.emit()
		return true
	guesses_left -= 1
	guesses_changed.emit(guesses_left)
	if guesses_left <= 0:
		EventBus.game_lost.emit()
	return false


func reset() -> void:
	collected_clues.clear()
	red_herrings.clear()
	talked_to.clear()
	guesses_left = MAX_GUESSES
	backyard_unlocked = false
	ui_blocking = false
