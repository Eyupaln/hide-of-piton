extends Node

## Sinyal merkezi. UI ve oyun mantığı birbirini doğrudan tanımasın diye
## her olay buradan yayınlanır.

signal clue_found(npc_id: String, clue: String)
signal dialogue_started(npc_id: String)
signal dialogue_finished(npc_id: String)
signal radio_message(speaker: String, text: String)
signal minigame_finished(success: bool)
signal backyard_unlocked
signal zone_entered(title: String)
signal game_won
signal game_lost
