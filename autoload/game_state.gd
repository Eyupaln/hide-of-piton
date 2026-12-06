extends Node

## Toplanan ipuçları, kalan tahmin hakkı ve konuşulan NPC'ler.
## Sahne geçişlerinde veri kaybolmasın diye autoload.

signal guesses_changed(left: int)
signal clue_added(npc_id: String)

const MAX_GUESSES := 2
const REQUIRED_CLUES := 5

var collected_clues: Dictionary = {}   # npc_id -> clue metni
var red_herrings: Dictionary = {}      # kırmızı balık ipuçları (yanlış)
var talked_to: Array[String] = []
## Oyuncunun defterde koyduğu işaret: npc_id -> "dogru" | "supheli".
## Oyun hangi ipucunun yanlış olduğunu söylemez; ayırt etmek oyuncunun işi.
var clue_marks: Dictionary = {}
var guesses_left: int = MAX_GUESSES
var backyard_unlocked := false

## Diyalog/mini oyun açıkken oyuncu hareket etmesin diye UI tarafından set edilir.
var ui_blocking := false

## Telsizden gelen her satır: {"speaker", "text"}. Defterde okunur.
var radio_log: Array[Dictionary] = []
## Yanlış tahmin yapılan yerler (puan için).
var wrong_guesses: Array[String] = []
var _start_ms := 0

## NPC verisinden: yanlış ipucu id -> {"by": doğru ipucu id, "text": çürüten ifade}
var refutations: Dictionary = {}
var npc_names: Dictionary = {}

const PLAYER_NAME := "Eyyüp"

var correct_location := "sera"
var locations := ["sera", "kafe_arkasi", "kaya_havuzu"]


func _ready() -> void:
	_load_npc_meta()
	_start_ms = Time.get_ticks_msec()
	# EventBus, autoload sırasında GameState'ten sonra geliyor.
	_connect_bus.call_deferred()


func _connect_bus() -> void:
	EventBus.radio_message.connect(func(speaker: String, text: String) -> void:
		if speaker != "Defter":
			radio_log.append({"speaker": speaker, "text": text}))


func _load_npc_meta() -> void:
	for i in range(1, 13):
		var path := "res://data/npc_%02d.json" % i
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var d = JSON.parse_string(f.get_as_text())
		if not d is Dictionary:
			continue
		var id := str(d.get("id", ""))
		var role := str(d.get("role", ""))
		npc_names[id] = str(d.get("name", id)) + ("" if role == "" else " (%s)" % role)
		var ref = d.get("refutes", null)
		if ref is Dictionary:
			refutations[str(ref.get("npc", ""))] = {"by": id, "text": str(ref.get("text", ""))}


## Defterde ikisi de bulunan çelişkiler: yanlış ipucu id -> {"by", "text"}.
## Oyun hangisinin yanlış olduğunu SÖYLEMEZ; yalnızca iki ifadenin çeliştiğini gösterir.
func found_contradictions() -> Dictionary:
	var out := {}
	for red_id in refutations:
		var by: String = refutations[red_id]["by"]
		if collected_clues.has(red_id) and collected_clues.has(by):
			out[red_id] = refutations[red_id]
	return out


func elapsed_seconds() -> int:
	return int((Time.get_ticks_msec() - _start_ms) / 1000.0)


## Oyun sonu dedektif raporu.
func score() -> Dictionary:
	var right_marks := 0
	var wrong_marks := 0
	for id in collected_clues:
		var mark := str(clue_marks.get(id, ""))
		if mark == "":
			continue
		var is_red := red_herrings.has(id)
		if (mark == "supheli") == is_red:
			right_marks += 1
		else:
			wrong_marks += 1
	var points := collected_clues.size() * 10 + right_marks * 15 - wrong_marks * 10 			- wrong_guesses.size() * 25
	var secs := elapsed_seconds()
	if secs < 15 * 60:
		points += 20
	var rank := "Çaylak Dedektif"
	if points >= 220:
		rank = "Baş Dedektif"
	elif points >= 150:
		rank = "Dedektif"
	elif points >= 90:
		rank = "Komiser Yardımcısı"
	return {
		"clues": collected_clues.size(),
		"right_marks": right_marks,
		"wrong_marks": wrong_marks,
		"wrong_guesses": wrong_guesses.size(),
		"seconds": secs,
		"points": maxi(points, 0),
		"rank": rank,
	}


func add_clue(npc_id: String, clue: String, is_red_herring: bool = false) -> void:
	if collected_clues.has(npc_id):
		return
	var before := found_contradictions().size()
	collected_clues[npc_id] = clue
	clue_added.emit(npc_id)
	if is_red_herring:
		red_herrings[npc_id] = clue
	else:
		EventBus.clue_found.emit(npc_id, clue)
	if found_contradictions().size() > before:
		EventBus.radio_message.emit("Defter",
				Controls.hint("İki ifade birbiriyle çelişiyor! Defteri aç (Tab) ve hangisinin yalan olduğuna karar ver.",
					"İki ifade birbiriyle çelişiyor! Defteri aç ve hangisinin yalan olduğuna karar ver."))
	_check_unlock()


func mark_talked(npc_id: String) -> void:
	if not talked_to.has(npc_id):
		talked_to.append(npc_id)
		EventBus.dialogue_started.emit(npc_id)


func clue_count() -> int:
	return collected_clues.size()


## Defterdeki işareti sırayla değiştirir: yok -> doğru gibi -> şüpheli -> yok.
func cycle_mark(npc_id: String) -> void:
	match str(clue_marks.get(npc_id, "")):
		"":
			clue_marks[npc_id] = "dogru"
		"dogru":
			clue_marks[npc_id] = "supheli"
		_:
			clue_marks.erase(npc_id)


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
		# Sera tahmini iç mekâna geçirir; zafer piton bulunduğunda ilan edilir.
		return true
	guesses_left -= 1
	if not wrong_guesses.has(location):
		wrong_guesses.append(location)
	guesses_changed.emit(guesses_left)
	if guesses_left <= 0:
		EventBus.game_lost.emit()
	return false


func reset() -> void:
	collected_clues.clear()
	red_herrings.clear()
	clue_marks.clear()
	radio_log.clear()
	wrong_guesses.clear()
	_start_ms = Time.get_ticks_msec()
	talked_to.clear()
	guesses_left = MAX_GUESSES
	backyard_unlocked = false
	ui_blocking = false
