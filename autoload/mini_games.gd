extends Node

## Mini oyun sahnesini açar. NPC `await mg.finished` ile sonucu bekler.

func spawn(scene_path: String, data: Dictionary) -> Node:
	if not ResourceLoader.exists(scene_path):
		push_warning("Mini oyun bulunamadı: %s" % scene_path)
		return null

	var packed: PackedScene = load(scene_path)
	if packed == null:
		push_warning("Mini oyun yüklenemedi: %s" % scene_path)
		return null

	var mg := packed.instantiate()
	mg.data = data if data != null else {}

	var host := get_tree().current_scene
	if host == null:
		host = get_tree().root
	host.add_child(mg)
	return mg
