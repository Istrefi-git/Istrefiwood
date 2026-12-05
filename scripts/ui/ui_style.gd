extends RefCounted
## Shared colours and StyleBox helpers for the fantasy UI look.

const PARCHMENT := Color("f6e7c8")
const GOLD := Color("e0b04a")
const GOLD_DARK := Color("9c7424")
const PANEL_BG := Color(0.11, 0.09, 0.08, 0.86)
const TEXT_DARK := Color("2a1d12")
const HP_COLOR := Color("d6413a")
const XP_COLOR := Color("e8b93c")


static func panel(bg: Color = PANEL_BG, border: Color = GOLD, radius: int = 12, border_width: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.anti_aliasing = true
	return sb


static func bar_style(color: Color, radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	return sb


static func make_bar(fill: Color, height: float = 18.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, height)
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := bar_style(Color(0, 0, 0, 0.55))
	bg.border_color = Color(1, 1, 1, 0.12)
	bg.set_border_width_all(1)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", bar_style(fill))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


static func make_label(text: String, size: int, color: Color = PARCHMENT, outline: int = 4) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if outline > 0:
		label.add_theme_constant_override("outline_size", outline)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
