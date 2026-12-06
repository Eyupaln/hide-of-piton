extends CanvasLayer

## JSON'dan gelen satırları daktilo efektiyle gösterir.
## E / Boşluk / Enter / tıklama ile ilerler. Esc konuşmayı keser
## (mini oyun açılmaz; NPC'ye tekrar E ile dönülür).
## Telefonda: kutuya ya da ekrana dokununca ilerler, köşedeki çarpı konuşmadan çıkar.

## Daktilo: saniyede 35 harf; noktalamada kısa nefes (Stardew tarzı).
const CPS := 35.0
const PAUSE := {",": 0.10, ";": 0.12, ":": 0.12, ".": 0.28, "!": 0.28, "?": 0.28, "…": 0.35}
## Yazı sesi: her harfte değil, her BLIP_EVERY harfte bir; çok sık çalmasın diye en az BLIP_GAP sn.
const BLIP_EVERY := 2
const BLIP_GAP := 0.06

var _lines: Array = []
var _index := 0
var _active := false
var _npc: Node = null
var _wait := 0.0          # sonraki harfe kalan süre
var _plain := ""          # gösterilen satırın düz metni (noktalama için)
var _letters := 0         # sesli harf sayacı
var _last_blip := 0.0
var _clock := 0.0
var _blip: AudioStreamPlayer

@onready var name_label: Label = $Root/Panel/Margin/VBox/NameLabel
@onready var text_label: RichTextLabel = $Root/Panel/Margin/VBox/TextLabel
@onready var hint_label: Label = $Root/Panel/Margin/VBox/HintLabel


var _close_btn: TextureButton
var _tween: Tween
var _portrait_box: Control
var _portrait: TextureRect
var _portrait_id_now := ""
var _portrait_cache: Dictionary = {}


func _ready() -> void:
	add_to_group("dialogue_box")
	$Root.hide()
	# Kutunun kendisine dokunmak da ilerletsin (önceden panel dokunmayı yutuyordu).
	var panel: Control = $Root/Panel
	for c in panel.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.gui_input.connect(_on_panel_input)
	_make_portrait()
	_make_close_button()
	_make_blip()


## Kısa, yumuşak "bip": sinüs dalgası, yumuşak giriş ve çıkış (ses dosyası gerekmez).
## Eski kare dalga sert ve tiz çıkıyordu; sinüs daha temiz duyulur.
func _make_blip() -> void:
	var rate := 22050
	var length := int(rate * 0.06)
	var data := PackedByteArray()
	data.resize(length * 2)
	for i in length:
		var t := float(i) / rate
		var fade := minf(float(i) / (rate * 0.008), 1.0)      # tık sesini önler
		var env := fade * (1.0 - float(i) / length) ** 2        # hızla sönen
		var v := sin(TAU * 620.0 * t) * env * 0.4
		data.encode_s16(i * 2, int(v * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	_blip = AudioStreamPlayer.new()
	_blip.stream = wav
	_blip.volume_db = -16.0
	add_child(_blip)


## Her konuşanın sesi biraz farklı perdede (adından hesaplanır, hep aynı kalır).
func _voice_pitch(speaker: String) -> float:
	return 0.8 + float(absi(speaker.hash()) % 100) / 100.0 * 0.5


## Konuşanın portresi, metnin solunda (art/portraits/<id>.png).
func _make_portrait() -> void:
	var margin: Node = $Root/Panel/Margin
	var vbox: Control = $Root/Panel/Margin/VBox
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.remove_child(vbox)
	margin.add_child(row)

	_portrait_box = Control.new()
	_portrait_box.custom_minimum_size = Vector2(68, 68)
	_portrait_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_portrait_box)

	var frame := TextureRect.new()
	frame.texture = load("res://art/ui/portrait_frame.png")
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_box.add_child(frame)

	# Portre 192x192 kaynaktan hafif pikselli görünüm için 48x48'e küçültülür;
	# 64x64 kutuda yumuşak ölçeklenerek telefonlarda düzensiz bloklar önlenir.
	_portrait = TextureRect.new()
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.position = Vector2(2, 2)
	_portrait.size = Vector2(64, 64)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_box.add_child(_portrait)

	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(vbox)
	_portrait_box.hide()


## Kimin portresi? "Defter" notları ve arama noktaları dedektifin kendisi.
func _portrait_id(npc: Node, speaker: String) -> String:
	if speaker == "Defter":
		return "player"
	if npc != null and npc.has_method("portrait_id"):
		return npc.portrait_id()
	return ""


func _set_portrait(id: String) -> void:
	var path := "res://art/portraits/%s.png" % id
	if id != "" and ResourceLoader.exists(path):
		_portrait.texture = _pixel_portrait(id, path)
		_portrait_id_now = id
		_portrait_box.show()
	else:
		_portrait.texture = null
		_portrait_id_now = ""
		_portrait_box.hide()


## 192 px portreyi 48 px'e Lanczos ile küçültür;
## sonuç önbelleğe alınır.
func _pixel_portrait(id: String, path: String) -> Texture2D:
	if _portrait_cache.has(id):
		return _portrait_cache[id]
	var img: Image = (load(path) as Texture2D).get_image()
	img.resize(48, 48, Image.INTERPOLATE_LANCZOS)
	var tex := ImageTexture.create_from_image(img)
	_portrait_cache[id] = tex
	return tex


## Testler için: gösterilen portrenin kimliği ("" = yok).
func portrait_shown() -> String:
	if not _portrait_box.visible or _portrait.texture == null:
		return ""
	return _portrait_id_now


func _make_close_button() -> void:
	_close_btn = TextureButton.new()
	_close_btn.texture_normal = load("res://art/ui/icon_close.png")
	_close_btn.ignore_texture_size = true
	_close_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_close_btn.anchor_left = 1.0
	_close_btn.anchor_right = 1.0
	_close_btn.anchor_top = 1.0
	_close_btn.anchor_bottom = 1.0
	_close_btn.offset_left = -42.0
	_close_btn.offset_right = -14.0
	_close_btn.offset_top = -118.0
	_close_btn.offset_bottom = -90.0
	_close_btn.pressed.connect(cancel)
	_close_btn.visible = Controls.is_touch()
	$Root.add_child(_close_btn)


func _on_panel_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if _active and mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		$Root/Panel.accept_event()


## Kutu aşağıdan kayarak gelir.
func _slide_in() -> void:
	var root: Control = $Root
	if _tween:
		_tween.kill()
	root.position.y = 40.0
	root.modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(root, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(root, "modulate:a", 1.0, 0.12)


func start(npc: Node, speaker: String, lines: Array) -> void:
	_npc = npc
	name_label.text = speaker
	_set_portrait(_portrait_id(npc, speaker))
	_lines = lines if lines.size() > 0 else ["..."]
	_index = 0
	var was_active := _active
	_active = true
	GameState.ui_blocking = true
	$Root.show()
	if not was_active:
		_slide_in()
	_show_line()


## Testler/otomasyon için: o an gösterilen satırın tam metni.
func dialogue_text() -> String:
	return text_label.text


func _show_line() -> void:
	text_label.text = str(_lines[_index])
	text_label.visible_characters = 0
	_plain = text_label.get_parsed_text()
	_wait = 1.0 / CPS          # ilk harf bir adım sonra
	_letters = 0
	_blip.pitch_scale = _voice_pitch(name_label.text)
	hint_label.text = Controls.hint("E / tık → devam     Esc → çık", "dokun → devam")


## Yazı hâlâ akıyor mu?
func is_typing() -> bool:
	var v := text_label.visible_characters
	return v != -1 and v < text_label.get_total_character_count()


func _process(delta: float) -> void:
	_clock += delta
	if not _active:
		return
	if not is_typing():
		_portrait.position.y = 2.0
		return
	_wait -= delta
	var total := text_label.get_total_character_count()
	while _wait <= 0.0001 and text_label.visible_characters < total:
		var i := text_label.visible_characters
		text_label.visible_characters = i + 1
		var c := _plain[i] if i < _plain.length() else ""
		_wait += 1.0 / CPS + _pause_after(i)
		_sound(c)


## Noktalamadan sonra kısa bekleme; "09:00", "3.5" ya da "..." ortasında beklemez.
func _pause_after(i: int) -> float:
	var c := _plain[i] if i < _plain.length() else ""
	if not PAUSE.has(c):
		return 0.0
	var next := _plain[i + 1] if i + 1 < _plain.length() else " "
	return PAUSE[c] if next in [" ", "\n", "\"", "'"] else 0.0


func _sound(c: String) -> void:
	if c.strip_edges() == "" or PAUSE.has(c):
		return
	_letters += 1
	if _letters % BLIP_EVERY != 0 or _clock - _last_blip < BLIP_GAP:
		return
	_last_blip = _clock
	_blip.pitch_scale = _voice_pitch(name_label.text) * randf_range(0.96, 1.04)
	var sfx := get_node_or_null("/root/Sfx")
	var kenney_blip: AudioStream = sfx.blip() if sfx != null else null
	if kenney_blip != null:
		_blip.stream = kenney_blip
	_blip.play()


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	var advance := event.is_action_pressed("interact")
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and not _on_touch_control(mb.position):
		advance = true
	if advance:
		_advance()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		cancel()
		get_viewport().set_input_as_handled()


## Telefonda dokunma bir de fare tıklaması üretir; joystick ya da düğmeye
## dokunmak konuşmayı ayrıca ilerletmesin.
func _on_touch_control(p: Vector2) -> bool:
	var tc := get_tree().get_first_node_in_group("touch_controls")
	return tc != null and tc.owns_point(p)


## Konuşmayı yarıda keser; NPC'ye "bitti" haberi gitmez.
func cancel() -> void:
	if not _active:
		return
	_active = false
	$Root.hide()
	GameState.ui_blocking = false
	if _npc and _npc.has_method("on_dialogue_cancelled"):
		_npc.on_dialogue_cancelled()


## Yazı akıyorsa tamamını göster; bittiyse sonraki satıra geç.
func _advance() -> void:
	if is_typing():
		text_label.visible_characters = text_label.get_total_character_count()
		return

	_index += 1
	if _index >= _lines.size():
		_close()
	else:
		_show_line()


func _close() -> void:
	_active = false
	$Root.hide()
	GameState.ui_blocking = false
	if _npc and _npc.has_method("on_dialogue_finished"):
		_npc.on_dialogue_finished()
