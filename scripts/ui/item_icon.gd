extends Control
## Draws an item's icon inside a frame in its rarity colour (no image files:
## simple shapes per icon kind, item_data.gd `icon`). Also shows the stack
## count and an "equipped" mark.

const ItemData := preload("res://scripts/data/item_data.gd")
const GearIcons := preload("res://scripts/ui/gear_icons.gd")

var item: RefCounted = null
var count := 1
var equipped := false
var selected := false
## Dimmed (e.g. the hero cannot wear it).
var dimmed := false
## Faint outline drawn in an empty equipment slot (an icon kind, e.g. "helm").
var empty_icon := ""
## Short red note when the hero cannot use the item (e.g. "Nv 4" or "X").
var block_text := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_item(new_item: RefCounted, new_count: int = 1) -> void:
	item = new_item
	count = new_count
	queue_redraw()


func _notification(what: int) -> void:
	# Gear icons are photographed from the 3D gear in the background: redraw
	# when ours is ready.
	if what == NOTIFICATION_ENTER_TREE:
		var inst := GearIcons.instance()
		if inst != null and not inst.icon_ready.is_connected(_on_icon_ready):
			inst.icon_ready.connect(_on_icon_ready)
	elif what == NOTIFICATION_EXIT_TREE:
		var inst := GearIcons._instance
		if is_instance_valid(inst) and inst.icon_ready.is_connected(_on_icon_ready):
			inst.icon_ready.disconnect(_on_icon_ready)


func _on_icon_ready(key: String) -> void:
	if item != null and GearIcons.key_of(item) == key:
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var frame: Color = item.rarity_color() if item != null else Color(0.55, 0.45, 0.3, 0.6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.09, 0.07, 0.06, 0.92) if item == null else Color(0.13, 0.1, 0.08, 0.95).lerp(frame, 0.12)
	bg.border_color = Color.WHITE if selected else frame
	bg.set_border_width_all(3 if selected or (item != null and item.rarity >= ItemData.Rarity.RARE) else 2)
	bg.set_corner_radius_all(8)
	bg.anti_aliasing = true
	draw_style_box(bg, r)
	if item == null:
		if empty_icon != "":
			var pad := size.x * 0.24
			_draw_shape(empty_icon, Color(1, 1, 1, 0.13), Rect2(Vector2(pad, pad), size - Vector2(pad, pad) * 2.0), true)
		return
	var inset := size.x * 0.16
	var area := Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0)
	var tex: Texture2D = GearIcons.texture_for(item)
	if tex != null:
		# The real 3D gear (as worn), a little larger than the drawn shapes.
		var pad := size.x * 0.07
		draw_texture_rect(tex, Rect2(Vector2(pad, pad), size - Vector2(pad, pad) * 2.0), false)
	else:
		_draw_shape(item.icon, item.color, area)
	if dimmed:
		draw_rect(r.grow(-2), Color(0.12, 0.0, 0.0, 0.55))
	if block_text != "":
		var font := get_theme_default_font()
		var fs := int(clampf(size.x * 0.21, 10, 15))
		var pos := Vector2(5, fs + 3)
		draw_string_outline(font, pos, block_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.95))
		draw_string(font, pos, block_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("ff6a5a"))
	if count > 1:
		var font := get_theme_default_font()
		var fs := int(clampf(size.x * 0.24, 11, 18))
		var text := str(count)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pos := Vector2(size.x - w - 5, size.y - 5)
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.9))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	if int(item.upgrade) > 0:
		# "+N" in gold in the top-left corner (upgraded at the smith).
		var font := get_theme_default_font()
		var fs := int(clampf(size.x * 0.24, 11, 18))
		var text := "+%d" % int(item.upgrade)
		var pos := Vector2(4, fs + 1)
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.95))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color("ffd76a") if int(item.upgrade) < 10 else Color("ff9a2e"))
	if equipped:
		var c := Vector2(size.x - 9, 9)
		draw_circle(c, 7, Color("2a1d12"))
		draw_circle(c, 5.5, Color("7dffb2"))


# -----------------------------------------------------------------------------
# Shapes (coordinates 0..1 inside `area`)
# -----------------------------------------------------------------------------

var _area := Rect2()

func _p(x: float, y: float) -> Vector2:
	return _area.position + Vector2(x * _area.size.x, y * _area.size.y)


var _ghost := false

func _poly(points: Array, color: Color) -> void:
	var pts := PackedVector2Array()
	for v: Vector2 in points:
		pts.append(_p(v.x, v.y))
	if _ghost:
		color = Color(1, 1, 1, 0.13)
	draw_colored_polygon(pts, color)
	if _ghost:
		return
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, color.darkened(0.55), maxf(1.0, _area.size.x * 0.03), true)


func _line(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	if _ghost:
		color = Color(1, 1, 1, 0.13)
	draw_line(_p(a.x, a.y), _p(b.x, b.y), color, maxf(1.0, _area.size.x * width), true)


func _circle(c: Vector2, radius: float, color: Color) -> void:
	if _ghost:
		color = Color(1, 1, 1, 0.13)
	draw_circle(_p(c.x, c.y), radius * _area.size.x, color)


func _draw_shape(kind: String, color: Color, area: Rect2, ghost: bool = false) -> void:
	_area = area
	_ghost = ghost
	var wood := Color("8a5a2e")
	var gold := Color("e0b04a")
	if ghost:
		wood = Color(1, 1, 1, 0.13)
		gold = wood
	match kind:
		"sword":
			_poly([Vector2(0.86, 0.06), Vector2(0.94, 0.14), Vector2(0.38, 0.7), Vector2(0.3, 0.62)], color)
			_line(Vector2(0.2, 0.52), Vector2(0.48, 0.8), gold, 0.09)
			_line(Vector2(0.32, 0.68), Vector2(0.12, 0.88), wood, 0.1)
			_circle(Vector2(0.1, 0.9), 0.06, gold)
		"greatsword":
			_poly([Vector2(0.9, 0.02), Vector2(0.98, 0.1), Vector2(0.4, 0.72), Vector2(0.28, 0.6)], color)
			_line(Vector2(0.14, 0.5), Vector2(0.5, 0.86), gold, 0.11)
			_line(Vector2(0.32, 0.68), Vector2(0.08, 0.92), wood, 0.12)
		"axe":
			_line(Vector2(0.2, 0.95), Vector2(0.7, 0.12), wood, 0.11)
			_poly([Vector2(0.52, 0.08), Vector2(0.95, 0.2), Vector2(0.9, 0.55), Vector2(0.62, 0.42)], color)
		"staff":
			_line(Vector2(0.22, 0.96), Vector2(0.66, 0.26), wood, 0.1)
			_circle(Vector2(0.72, 0.2), 0.17, color.darkened(0.3))
			_circle(Vector2(0.72, 0.2), 0.12, color)
			_circle(Vector2(0.68, 0.16), 0.04, Color(1, 1, 1, 0.8))
		"bow":
			var pts := PackedVector2Array()
			for i in 13:
				var a := lerpf(-1.25, 1.25, i / 12.0)
				pts.append(_p(0.32 + cos(a) * 0.55, 0.5 + sin(a) * 0.45))
			draw_polyline(pts, color.darkened(0.2), maxf(2.0, _area.size.x * 0.11), true)
			_line(Vector2(0.49, 0.07), Vector2(0.49, 0.93), Color(0.95, 0.92, 0.85), 0.03)
			_line(Vector2(0.15, 0.5), Vector2(0.92, 0.5), wood, 0.05)
			_poly([Vector2(0.92, 0.5), Vector2(0.8, 0.42), Vector2(0.8, 0.58)], Color(0.8, 0.82, 0.86))
		"shield":
			_poly([Vector2(0.12, 0.08), Vector2(0.88, 0.08), Vector2(0.86, 0.5), Vector2(0.5, 0.95), Vector2(0.14, 0.5)], color)
			_poly([Vector2(0.42, 0.2), Vector2(0.58, 0.2), Vector2(0.58, 0.7), Vector2(0.42, 0.7)], gold)
		"helm":
			_poly([Vector2(0.15, 0.62), Vector2(0.2, 0.25), Vector2(0.5, 0.08), Vector2(0.8, 0.25), Vector2(0.85, 0.62),
				Vector2(0.85, 0.88), Vector2(0.62, 0.88), Vector2(0.62, 0.55), Vector2(0.38, 0.55), Vector2(0.38, 0.88), Vector2(0.15, 0.88)], color)
			_line(Vector2(0.5, 0.1), Vector2(0.5, 0.5), color.lightened(0.3), 0.05)
		"hood":
			_poly([Vector2(0.5, 0.05), Vector2(0.88, 0.45), Vector2(0.92, 0.95), Vector2(0.08, 0.95), Vector2(0.12, 0.45)], color)
			_poly([Vector2(0.5, 0.35), Vector2(0.7, 0.6), Vector2(0.62, 0.9), Vector2(0.38, 0.9), Vector2(0.3, 0.6)], Color(0.08, 0.06, 0.05))
		"crown":
			_poly([Vector2(0.08, 0.85), Vector2(0.08, 0.3), Vector2(0.3, 0.55), Vector2(0.5, 0.15), Vector2(0.7, 0.55),
				Vector2(0.92, 0.3), Vector2(0.92, 0.85)], Color("5a8a3a"))
			for x: float in [0.25, 0.5, 0.75]:
				_circle(Vector2(x, 0.7), 0.08, color)
		"chest":
			_poly([Vector2(0.2, 0.12), Vector2(0.38, 0.06), Vector2(0.5, 0.18), Vector2(0.62, 0.06), Vector2(0.8, 0.12),
				Vector2(0.95, 0.4), Vector2(0.8, 0.45), Vector2(0.78, 0.94), Vector2(0.22, 0.94), Vector2(0.2, 0.45), Vector2(0.05, 0.4)], color)
			_line(Vector2(0.5, 0.2), Vector2(0.5, 0.9), color.darkened(0.35), 0.04)
			_line(Vector2(0.24, 0.55), Vector2(0.76, 0.55), color.lightened(0.25), 0.04)
		"vest":
			_poly([Vector2(0.22, 0.1), Vector2(0.42, 0.1), Vector2(0.5, 0.35), Vector2(0.58, 0.1), Vector2(0.78, 0.1),
				Vector2(0.86, 0.94), Vector2(0.14, 0.94)], color)
			_line(Vector2(0.5, 0.35), Vector2(0.5, 0.92), color.darkened(0.4), 0.04)
		"robe":
			_poly([Vector2(0.3, 0.06), Vector2(0.7, 0.06), Vector2(0.95, 0.35), Vector2(0.8, 0.42), Vector2(0.92, 0.96),
				Vector2(0.08, 0.96), Vector2(0.2, 0.42), Vector2(0.05, 0.35)], color)
			_line(Vector2(0.5, 0.1), Vector2(0.5, 0.95), gold, 0.05)
		"legs":
			_poly([Vector2(0.2, 0.06), Vector2(0.8, 0.06), Vector2(0.84, 0.94), Vector2(0.58, 0.94), Vector2(0.5, 0.36),
				Vector2(0.42, 0.94), Vector2(0.16, 0.94)], color)
			_line(Vector2(0.2, 0.14), Vector2(0.8, 0.14), color.darkened(0.4), 0.06)
		"boots":
			_poly([Vector2(0.18, 0.06), Vector2(0.52, 0.06), Vector2(0.54, 0.6), Vector2(0.92, 0.72), Vector2(0.92, 0.94),
				Vector2(0.14, 0.94)], color)
			_line(Vector2(0.14, 0.86), Vector2(0.92, 0.86), color.darkened(0.45), 0.06)
		"gloves":
			_poly([Vector2(0.25, 0.94), Vector2(0.22, 0.4), Vector2(0.3, 0.12), Vector2(0.4, 0.12), Vector2(0.42, 0.34),
				Vector2(0.48, 0.06), Vector2(0.58, 0.06), Vector2(0.6, 0.34), Vector2(0.68, 0.14), Vector2(0.77, 0.16),
				Vector2(0.76, 0.5), Vector2(0.92, 0.42), Vector2(0.92, 0.55), Vector2(0.75, 0.94)], color)
		"ring":
			draw_arc(_p(0.5, 0.58), _area.size.x * 0.28, 0, TAU, 24, color, maxf(2.0, _area.size.x * 0.1), true)
			_circle(Vector2(0.5, 0.24), 0.13, Color("7dffb2"))
		"necklace", "amulet":
			draw_arc(_p(0.5, 0.25), _area.size.x * 0.32, 0.25, PI - 0.25, 18, gold, maxf(1.5, _area.size.x * 0.04), true)
			_line(Vector2(0.2, 0.33), Vector2(0.5, 0.62), gold, 0.04)
			_line(Vector2(0.8, 0.33), Vector2(0.5, 0.62), gold, 0.04)
			if kind == "amulet":
				_circle(Vector2(0.5, 0.72), 0.2, gold)
				_circle(Vector2(0.5, 0.72), 0.14, color)
			else:
				for x: float in [0.35, 0.5, 0.65]:
					_poly([Vector2(x - 0.06, 0.6), Vector2(x + 0.06, 0.6), Vector2(x, 0.88)], color)
		"gem":
			_poly([Vector2(0.5, 0.05), Vector2(0.85, 0.35), Vector2(0.5, 0.95), Vector2(0.15, 0.35)], color)
			_poly([Vector2(0.5, 0.05), Vector2(0.65, 0.35), Vector2(0.5, 0.95), Vector2(0.35, 0.35)], color.lightened(0.35))
		"potion":
			_poly([Vector2(0.4, 0.06), Vector2(0.6, 0.06), Vector2(0.6, 0.32), Vector2(0.85, 0.55), Vector2(0.82, 0.86),
				Vector2(0.65, 0.96), Vector2(0.35, 0.96), Vector2(0.18, 0.86), Vector2(0.15, 0.55), Vector2(0.4, 0.32)],
				Color(0.85, 0.9, 0.95, 0.85))
			_poly([Vector2(0.2, 0.6), Vector2(0.8, 0.6), Vector2(0.78, 0.84), Vector2(0.63, 0.92), Vector2(0.37, 0.92), Vector2(0.22, 0.84)], color)
			_poly([Vector2(0.38, 0.0), Vector2(0.62, 0.0), Vector2(0.62, 0.1), Vector2(0.38, 0.1)], wood)
		"potion_big":
			_poly([Vector2(0.42, 0.04), Vector2(0.58, 0.04), Vector2(0.58, 0.22), Vector2(0.9, 0.42), Vector2(0.92, 0.84),
				Vector2(0.72, 0.97), Vector2(0.28, 0.97), Vector2(0.08, 0.84), Vector2(0.1, 0.42), Vector2(0.42, 0.22)],
				Color(0.85, 0.9, 0.95, 0.85))
			_poly([Vector2(0.12, 0.48), Vector2(0.88, 0.48), Vector2(0.88, 0.82), Vector2(0.7, 0.93), Vector2(0.3, 0.93), Vector2(0.12, 0.82)], color)
			_circle(Vector2(0.32, 0.62), 0.06, Color(1, 1, 1, 0.7))
			_poly([Vector2(0.38, 0.0), Vector2(0.62, 0.0), Vector2(0.62, 0.08), Vector2(0.38, 0.08)], gold)
		"elixir":
			_poly([Vector2(0.44, 0.04), Vector2(0.56, 0.04), Vector2(0.56, 0.3), Vector2(0.78, 0.94), Vector2(0.22, 0.94), Vector2(0.44, 0.3)],
				Color(0.85, 0.9, 0.95, 0.85))
			_poly([Vector2(0.33, 0.6), Vector2(0.67, 0.6), Vector2(0.76, 0.9), Vector2(0.24, 0.9)], color)
			_poly([Vector2(0.4, 0.0), Vector2(0.6, 0.0), Vector2(0.6, 0.07), Vector2(0.4, 0.07)], wood)
			_circle(Vector2(0.78, 0.2), 0.05, color.lightened(0.4))
			_circle(Vector2(0.2, 0.32), 0.04, color.lightened(0.4))
		"ore":
			_poly([Vector2(0.12, 0.62), Vector2(0.28, 0.28), Vector2(0.58, 0.14), Vector2(0.86, 0.34), Vector2(0.92, 0.68),
				Vector2(0.66, 0.9), Vector2(0.3, 0.88)], color.darkened(0.15))
			for d: Vector2 in [Vector2(0.38, 0.42), Vector2(0.62, 0.36), Vector2(0.52, 0.64), Vector2(0.74, 0.6), Vector2(0.3, 0.68)]:
				_circle(d, 0.055, Color("d8a070"))
			_line(Vector2(0.3, 0.3), Vector2(0.56, 0.18), color.lightened(0.3), 0.04)
		"log":
			for k in 3:
				var y := 0.25 + k * 0.24
				_poly([Vector2(0.1, y - 0.1), Vector2(0.86, y - 0.1), Vector2(0.86, y + 0.1), Vector2(0.1, y + 0.1)], color.darkened(0.1 * k))
				_circle(Vector2(0.88, y), 0.1, color.lightened(0.25))
				_circle(Vector2(0.88, y), 0.04, color.darkened(0.3))
		"leather":
			_poly([Vector2(0.15, 0.2), Vector2(0.35, 0.08), Vector2(0.65, 0.12), Vector2(0.88, 0.22), Vector2(0.82, 0.55),
				Vector2(0.92, 0.85), Vector2(0.6, 0.92), Vector2(0.3, 0.88), Vector2(0.08, 0.8), Vector2(0.18, 0.5)], color)
			_line(Vector2(0.22, 0.3), Vector2(0.8, 0.3), color.lightened(0.25), 0.03)
			_line(Vector2(0.2, 0.72), Vector2(0.82, 0.72), color.lightened(0.25), 0.03)
		"crystal":
			_poly([Vector2(0.5, 0.04), Vector2(0.68, 0.3), Vector2(0.62, 0.92), Vector2(0.38, 0.92), Vector2(0.32, 0.3)], color)
			_poly([Vector2(0.5, 0.04), Vector2(0.56, 0.3), Vector2(0.52, 0.92), Vector2(0.38, 0.92), Vector2(0.32, 0.3)], color.lightened(0.35))
			_poly([Vector2(0.18, 0.5), Vector2(0.3, 0.62), Vector2(0.3, 0.92), Vector2(0.16, 0.92), Vector2(0.1, 0.62)], color.darkened(0.15))
			_poly([Vector2(0.82, 0.45), Vector2(0.9, 0.6), Vector2(0.86, 0.92), Vector2(0.7, 0.92), Vector2(0.72, 0.58)], color.darkened(0.15))
		"ingot":
			_poly([Vector2(0.08, 0.72), Vector2(0.24, 0.5), Vector2(0.92, 0.5), Vector2(0.76, 0.72)], color.lightened(0.2))
			_poly([Vector2(0.08, 0.72), Vector2(0.76, 0.72), Vector2(0.76, 0.86), Vector2(0.08, 0.86)], color.darkened(0.15))
			_poly([Vector2(0.76, 0.72), Vector2(0.92, 0.5), Vector2(0.92, 0.64), Vector2(0.76, 0.86)], color.darkened(0.3))
			_poly([Vector2(0.18, 0.44), Vector2(0.32, 0.24), Vector2(0.86, 0.24), Vector2(0.72, 0.44)], color.lightened(0.35))
		"dust":
			_poly([Vector2(0.3, 0.32), Vector2(0.7, 0.32), Vector2(0.86, 0.6), Vector2(0.78, 0.92), Vector2(0.22, 0.92), Vector2(0.14, 0.6)], wood)
			_line(Vector2(0.3, 0.32), Vector2(0.7, 0.32), gold, 0.06)
			for d: Vector2 in [Vector2(0.38, 0.18), Vector2(0.5, 0.08), Vector2(0.62, 0.2), Vector2(0.46, 0.26), Vector2(0.58, 0.12)]:
				_circle(d, 0.04, color)
			_circle(Vector2(0.5, 0.62), 0.12, color)
		"relic":
			_poly([Vector2(0.5, 0.04), Vector2(0.62, 0.28), Vector2(0.9, 0.3), Vector2(0.68, 0.5), Vector2(0.76, 0.8),
				Vector2(0.5, 0.64), Vector2(0.24, 0.8), Vector2(0.32, 0.5), Vector2(0.1, 0.3), Vector2(0.38, 0.28)], color)
			_circle(Vector2(0.5, 0.42), 0.1, Color("ff5a3a"))
			_line(Vector2(0.3, 0.92), Vector2(0.7, 0.92), gold, 0.06)
		"essence":
			_circle(Vector2(0.5, 0.62), 0.32, Color(0.85, 0.9, 0.95, 0.85))
			_circle(Vector2(0.5, 0.64), 0.25, color)
			_circle(Vector2(0.42, 0.56), 0.07, Color(1, 1, 1, 0.85))
			_poly([Vector2(0.42, 0.06), Vector2(0.58, 0.06), Vector2(0.58, 0.32), Vector2(0.42, 0.32)], Color(0.85, 0.9, 0.95, 0.85))
			_poly([Vector2(0.4, 0.0), Vector2(0.6, 0.0), Vector2(0.6, 0.08), Vector2(0.4, 0.08)], wood)
		"fragment":
			_poly([Vector2(0.1, 0.4), Vector2(0.38, 0.12), Vector2(0.48, 0.42), Vector2(0.3, 0.6)], color)
			_poly([Vector2(0.52, 0.18), Vector2(0.9, 0.3), Vector2(0.72, 0.56)], color.lightened(0.2))
			_poly([Vector2(0.22, 0.7), Vector2(0.58, 0.58), Vector2(0.8, 0.88), Vector2(0.36, 0.94)], color.darkened(0.1))
			_line(Vector2(0.2, 0.36), Vector2(0.4, 0.2), Color(1, 1, 1, 0.7), 0.03)
		"scroll":
			_poly([Vector2(0.18, 0.18), Vector2(0.82, 0.18), Vector2(0.82, 0.84), Vector2(0.18, 0.84)], color)
			_circle(Vector2(0.18, 0.18), 0.09, color.darkened(0.25))
			_circle(Vector2(0.82, 0.84), 0.09, color.darkened(0.25))
			for y: float in [0.34, 0.48, 0.62]:
				_line(Vector2(0.3, y), Vector2(0.7, y), color.darkened(0.5), 0.03)
			_circle(Vector2(0.66, 0.74), 0.08, Color("c8402a"))
		"ear":
			_poly([Vector2(0.15, 0.85), Vector2(0.45, 0.4), Vector2(0.92, 0.06), Vector2(0.7, 0.55), Vector2(0.45, 0.9)], color)
			_line(Vector2(0.35, 0.72), Vector2(0.75, 0.25), color.darkened(0.35), 0.05)
		"pelt":
			_poly([Vector2(0.2, 0.1), Vector2(0.8, 0.1), Vector2(0.95, 0.3), Vector2(0.85, 0.6), Vector2(0.95, 0.9),
				Vector2(0.5, 0.8), Vector2(0.05, 0.9), Vector2(0.15, 0.6), Vector2(0.05, 0.3)], color)
			_line(Vector2(0.5, 0.15), Vector2(0.5, 0.75), color.darkened(0.3), 0.05)
		"tooth":
			_poly([Vector2(0.3, 0.08), Vector2(0.7, 0.08), Vector2(0.62, 0.5), Vector2(0.5, 0.95), Vector2(0.4, 0.5)], color)
		"bark":
			_poly([Vector2(0.15, 0.1), Vector2(0.85, 0.15), Vector2(0.9, 0.9), Vector2(0.1, 0.85)], color)
			for x: float in [0.32, 0.5, 0.68]:
				_line(Vector2(x, 0.18), Vector2(x + 0.04, 0.82), color.darkened(0.4), 0.05)
		"core":
			_circle(Vector2(0.5, 0.5), 0.4, color.darkened(0.45))
			_circle(Vector2(0.5, 0.5), 0.3, color)
			_circle(Vector2(0.42, 0.42), 0.08, Color(1, 1, 1, 0.8))
		"metal":
			_poly([Vector2(0.1, 0.55), Vector2(0.35, 0.2), Vector2(0.75, 0.15), Vector2(0.92, 0.45), Vector2(0.7, 0.85), Vector2(0.25, 0.85)], color)
			_line(Vector2(0.35, 0.3), Vector2(0.7, 0.7), color.lightened(0.3), 0.05)
			_circle(Vector2(0.6, 0.35), 0.06, Color("8a4a2a"))
		"backpack":
			# Phase 10: bag upgrades.
			_poly([Vector2(0.22, 0.28), Vector2(0.78, 0.28), Vector2(0.85, 0.9), Vector2(0.15, 0.9)], color)
			_poly([Vector2(0.3, 0.28), Vector2(0.38, 0.1), Vector2(0.62, 0.1), Vector2(0.7, 0.28)], color.darkened(0.25))
			_poly([Vector2(0.26, 0.5), Vector2(0.74, 0.5), Vector2(0.72, 0.78), Vector2(0.28, 0.78)], color.lightened(0.15))
			_line(Vector2(0.26, 0.5), Vector2(0.74, 0.5), color.darkened(0.4), 0.03)
			_circle(Vector2(0.5, 0.56), 0.05, Color("e0c070"))
		_:
			_poly([Vector2(0.2, 0.3), Vector2(0.8, 0.3), Vector2(0.88, 0.92), Vector2(0.12, 0.92)], color)
			_line(Vector2(0.35, 0.3), Vector2(0.5, 0.08), wood, 0.05)
			_line(Vector2(0.65, 0.3), Vector2(0.5, 0.08), wood, 0.05)
