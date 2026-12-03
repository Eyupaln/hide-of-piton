extends Node2D

## Giriş bölgesi. Sahne hazır olunca ilk telsiz anonsunu tetikler.


func _ready() -> void:
	Radio.fire("game_start")
