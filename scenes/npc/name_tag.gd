class_name NameTag

## Karakterin başının üstünde küçük ad etiketi ("Gülçin").
## NPC'ler krem, telsiz ekibi telsiz rengiyle (turkuaz) yazılır.

const NPC_COLOR := Color(1.0, 0.95, 0.82)
const TEAM_COLOR := Color(0.55, 0.88, 0.92)


static func make(parent: Node2D, text: String, color: Color = NPC_COLOR) -> Label:
	var l := Label.new()
	l.text = text
	l.size = Vector2(80, 10)
	l.position = Vector2(-40, -36)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.04))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = 4000
	parent.add_child(l)
	return l
