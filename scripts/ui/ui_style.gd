extends RefCounted
## Shared colours and StyleBox helpers for the fantasy UI look.

const PARCHMENT := Color("f6e7c8")
const GOLD := Color("e0b04a")
const GOLD_DARK := Color("9c7424")
const PANEL_BG := Color(0.11, 0.09, 0.08, 0.86)
const TEXT_DARK := Color("2a1d12")
const HP_COLOR := Color("d6413a")
const XP_COLOR := Color("e8b93c")
const MANA_COLOR := Color("3f7fe0")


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
	label.add_theme_font_size_override("font_size", ScreenScale.font(size))
	label.add_theme_color_override("font_color", color)
	if outline > 0:
		label.add_theme_constant_override("outline_size", outline)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Gold fantasy button (primary) or dark button (secondary).
static func style_button(button: Button, primary: bool = true, font_size: int = 22) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", ScreenScale.font(font_size))
	if primary:
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(state, TEXT_DARK)
		button.add_theme_color_override("font_disabled_color", Color(0.2, 0.15, 0.1, 0.5))
		button.add_theme_stylebox_override("normal", panel(GOLD, Color("fff2c4"), 14, 2))
		button.add_theme_stylebox_override("hover", panel(GOLD.lightened(0.18), Color.WHITE, 14, 2))
		button.add_theme_stylebox_override("pressed", panel(GOLD_DARK, Color("fff2c4"), 14, 2))
		button.add_theme_stylebox_override("disabled", panel(Color(0.5, 0.45, 0.35, 0.7), Color(1, 1, 1, 0.2), 14, 2))
	else:
		for state: String in ["font_color", "font_focus_color"]:
			button.add_theme_color_override(state, PARCHMENT)
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("font_pressed_color", GOLD)
		button.add_theme_stylebox_override("normal", panel(PANEL_BG, GOLD_DARK, 14, 2))
		button.add_theme_stylebox_override("hover", panel(Color(0.2, 0.16, 0.12, 0.92), GOLD, 14, 2))
		button.add_theme_stylebox_override("pressed", panel(Color(0.08, 0.06, 0.05, 0.95), GOLD, 14, 2))
		button.add_theme_stylebox_override("disabled", panel(Color(0.12, 0.1, 0.08, 0.8), GOLD_DARK.darkened(0.35), 14, 2))


static func make_button(text: String, primary: bool = true, font_size: int = 22, min_size: Vector2 = Vector2(220, 56)) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	style_button(button, primary, font_size)
	return button


## Full-screen dark overlay with a centred message, e.g. "Laster ...".
static func make_loading_overlay(text: String) -> Control:
	var overlay := ColorRect.new()
	overlay.color = Color(0.03, 0.04, 0.05, 0.85)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var label := make_label(text, 30, PARCHMENT, 6)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay.add_child(label)
	return overlay
