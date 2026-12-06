extends Node

## Arka plan müziği. Autoload olduğu için ana menüden bölgelere geçerken kesilmez.
## Parça: audio/music/ (CC0, kaynak README'de). Ses seviyesi düşük tutuldu.

const TRACK := "res://audio/music/creepy_loop.ogg"
const VOLUME_DB := -18.0

var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.volume_db = VOLUME_DB
	add_child(_player)
	if not ResourceLoader.exists(TRACK):
		push_warning("Müzik dosyası yok: " + TRACK)
		return
	var stream := load(TRACK)
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_player.stream = stream
	_player.play()
