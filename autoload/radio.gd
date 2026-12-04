extends Node

## Telsiz sistemi: data/radio_T*.json dosyalarını yükler, tetikleyicilere
## göre mesajları sıraya koyar ve EventBus.radio_message ile yayınlar.
##
## Tetikleyiciler: game_start (ilk bölgeye girişte), clue_1 ... clue_N,
## backyard_unlocked, game_won.
## Stajyerin itirafı (T6) kapı açılmadan önce, clue_4'te gelir; yoksa kaçırılabilir.

const START_DELAY := 1.2

var _by_trigger: Dictionary = {}   # trigger -> Array[Dictionary]
var _all: Array[Dictionary] = []   # tüm telsiz kayıtları (sahadaki ekip için)
var _played: Dictionary = {}       # radio id -> true
var _queue: Array[Dictionary] = []
var _busy := false
## Ekrana gelmiş ama oyuncunun henüz geçmediği mesajlar (Defter dahil).
## Panel her bölgede yeniden kurulur; sıra burada durur ki bölge değişince kaybolmasın.
## inbox[0] = şu an gösterilen mesaj.
var inbox: Array[Dictionary] = []


func _ready() -> void:
	_load_all()
	EventBus.clue_found.connect(_on_clue_found)
	EventBus.zone_entered.connect(func(_t: String) -> void: fire("game_start"))
	EventBus.backyard_unlocked.connect(func() -> void: fire("backyard_unlocked"))
	EventBus.game_won.connect(func() -> void: fire("game_won"))
	EventBus.radio_message.connect(func(speaker: String, text: String) -> void:
		inbox.append({"speaker": speaker, "text": text}))


func _load_all() -> void:
	var dir := DirAccess.open("res://data")
	if dir == null:
		push_error("data/ klasörü açılamadı")
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.begins_with("radio_") and file_name.ends_with(".json"):
			var f := FileAccess.open("res://data/" + file_name, FileAccess.READ)
			if f:
				var parsed = JSON.parse_string(f.get_as_text())
				if parsed is Dictionary:
					var trigger := str(parsed.get("trigger", ""))
					if not _by_trigger.has(trigger):
						_by_trigger[trigger] = []
					_by_trigger[trigger].append(parsed)
					_all.append(parsed)
		file_name = dir.get_next()
	dir.list_dir_end()


## Bir tetikleyiciyi çalıştırır. Aynı telsiz kaydı iki kez çalmaz.
func fire(trigger: String) -> void:
	if not _by_trigger.has(trigger):
		return
	for msg in _by_trigger[trigger]:
		var id := str(msg.get("id", ""))
		if _played.get(id, false):
			continue
		_played[id] = true
		for line in msg.get("messages", []):
			_queue.append({
				"speaker": "%s (%s)" % [str(msg.get("speaker", "Telsiz")), str(msg.get("role", ""))]
						if str(msg.get("role", "")) != "" else str(msg.get("speaker", "Telsiz")),
				"text": str(line),
			})
	_pump()


func _on_clue_found(_npc_id: String, _clue: String) -> void:
	fire("clue_%d" % GameState.true_clue_count())


func _pump() -> void:
	if _busy:
		return
	_busy = true
	await get_tree().create_timer(START_DELAY).timeout
	# Hız yok: mesajlar panelde sıraya girer, oyuncu R ile tek tek geçer.
	while not _queue.is_empty():
		var item: Dictionary = _queue.pop_front()
		EventBus.radio_message.emit(item["speaker"], item["text"])
	_busy = false


## Bu telsiz kaydı çaldı mı? (sahadaki ekip ne söyleyeceğini buna göre seçer)
func has_played(id: String) -> bool:
	return _played.get(id, false)


## "field.zone" alanı verilen bölgeyle eşleşen ekip üyeleri.
func team_in_zone(zone_key: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in _all:
		var field: Dictionary = r.get("field", {})
		if str(field.get("zone", "")) == zone_key:
			out.append(r)
	return out


## Yeniden başlatmada tüm mesajlar tekrar çalabilsin.
func reset() -> void:
	_played.clear()
	_queue.clear()
	inbox.clear()
	_busy = false
