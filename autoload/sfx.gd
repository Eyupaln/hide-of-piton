extends Node

## Ses efektleri. Dosyalar audio/sfx/ altında (Kenney, CC0).
## Olaylara EventBus üzerinden bağlanır. Her ses adı bir havuzdur; birden fazla
## dosya varsa rastgele biri seçilir (adım ve diyalog bipi için).

const DIR := "res://audio/sfx/"

## Ses adı -> dosyalar. Adım havuzları toprak/çim ayrımı için spektral merkeze
## göre ayrıldı (koyu = toprak, parlak = çim); kulakla ters çıkarsa yer değiştir.
const POOLS := {
	"chime": ["clue_found.ogg"],
	"success": ["minigame_correct.ogg"],
	"fail": ["minigame_wrong.ogg"],
	"radio": ["radio_beep.ogg"],
	"door": ["door_open.ogg"],
	"win": ["final_win.ogg"],
	"lose": ["final_lose.ogg"],
	"step_dirt": ["step_05.ogg", "step_10.ogg", "step_03.ogg", "step_07.ogg", "step_02.ogg"],
	"step_grass": ["step_01.ogg", "step_08.ogg", "step_09.ogg", "step_04.ogg", "step_06.ogg"],
	"blip": ["text_blip_01.ogg", "text_blip_02.ogg", "text_blip_03.ogg",
		"text_blip_04.ogg", "text_blip_05.ogg", "text_blip_06.ogg"],
}

var _player: AudioStreamPlayer
var _pools: Dictionary = {}


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.volume_db = -6.0
	add_child(_player)

	for key in POOLS:
		var streams: Array = []
		for f in POOLS[key]:
			var path: String = DIR + f
			if ResourceLoader.exists(path):
				streams.append(load(path))
			else:
				push_warning("Ses dosyası yok: " + path)
		_pools[key] = streams

	var bus := get_node_or_null("/root/EventBus")
	if bus == null:
		return
	bus.clue_found.connect(func(_npc: String, _clue: String) -> void: play("chime"))
	bus.minigame_finished.connect(func(ok: bool) -> void: play("success" if ok else "fail"))
	bus.radio_message.connect(func(_s: String, _t: String) -> void: play("radio"))
	bus.zone_entered.connect(func(_title: String) -> void: play("door"))
	bus.backyard_unlocked.connect(func() -> void: play("door"))
	bus.game_won.connect(func() -> void: play("win"))
	bus.game_lost.connect(func() -> void: play("lose"))


## Havuzdan rastgele bir ses çalar. Havuz boşsa sessizce geçer.
func play(sound_name: String) -> void:
	var s := _pick(sound_name)
	if s == null:
		return
	_player.stream = s
	_player.play()


## Diyalog bipi için bir ses döndürür (dialogue_box kendi oynatıcısında kullanır).
func blip() -> AudioStream:
	return _pick("blip")


func _pick(sound_name: String) -> AudioStream:
	var pool: Array = _pools.get(sound_name, [])
	if pool.is_empty():
		return null
	return pool[randi() % pool.size()]
