class_name UIKit
extends RefCounted
## Small helpers for the beat-up arcade-broadcast look. TEMPORARY styling.

const ORANGE := Color(1.0, 0.5, 0.1)
const GOLD := Color(1.0, 0.78, 0.1)
const PURPLE := Color(0.62, 0.38, 1.0)
const INK := Color(0.06, 0.05, 0.05)


static func label(text: String, size: int, color: Color = Color.WHITE, outline: int = 8) -> Label:
	var l := Label.new()
	l.text = text
	var s := LabelSettings.new()
	s.font_size = size
	s.font_color = color
	s.outline_size = outline
	s.outline_color = INK
	s.shadow_size = 4 if outline > 0 else 0
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_offset = Vector2(3, 3)
	l.label_settings = s
	return l


static func panel(color: Color = Color(0.08, 0.07, 0.06, 0.88), border: Color = ORANGE) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.skew = Vector2(-0.08, 0.0)
	p.add_theme_stylebox_override("panel", sb)
	return p


static func bar(fill: Color, height: float = 14.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0.0
	b.max_value = 1.0
	b.step = 0.001
	b.show_percentage = false
	b.custom_minimum_size = Vector2(220, height)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.15, 0.13, 0.12)
	bg.set_border_width_all(2)
	bg.border_color = INK
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b


static func button(text: String, size: int = 28) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(320, size + 26)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.14, 0.12, 0.1)
	normal.border_color = ORANGE
	normal.set_border_width_all(3)
	normal.skew = Vector2(-0.12, 0.0)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = ORANGE.darkened(0.2)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = GOLD.darkened(0.3)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_color_override("font_color", Color.WHITE)
	return b
