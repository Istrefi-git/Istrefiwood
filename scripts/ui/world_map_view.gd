extends Control
## The drawn world map (phase 8): land, sea, mountains, forests, rivers,
## lakes, roads, every place as a marker, the player's marker, and fog over
## the places not found yet. Zoom with the mouse wheel, pinch, the +/- keys
## or buttons; pan by dragging (mouse or finger) or with the arrow keys; tap
## or click a place to select it.

signal place_selected(id: String)

const Catalog := preload("res://scripts/data/world_map_catalog.gd")
const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const AreaData := preload("res://scripts/data/area_data.gd")
const Discovery := preload("res://scripts/core/discovery.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")

const ZOOM_MIN := 0.85
const ZOOM_MAX := 3.2
const SEA := Color("3d6f8e")
const SEA_DEEP := Color("2e5670")
const LAND := Color("e8d6a8")
const LAND_EDGE := Color("b89a62")
const INK := Color("4a3420")
const ROAD := Color("8a6a3e")
const RIVER := Color("4f8fb8")

var zoom := 1.0
## Map point shown in the middle of the view.
var center := Catalog.SIZE * 0.5
var selected := ""
## The place the player is in, and the chain of places above it.
var here_path: Array = []

var _flags: Dictionary = {}
var _character: RefCounted = null
var _time := 0.0
var _touches := {}
var _pinch_start := 0.0
var _pinch_zoom := 1.0
var _dragging := false
var _drag_moved := 0.0
var _press_pos := Vector2.ZERO
var _trees: Array = []


func setup(flags: Dictionary, current_area: String, character: RefCounted) -> void:
	_flags = flags
	_character = character
	here_path = Discovery.path_to(current_area)
	selected = current_area if Catalog.PLACES.has(current_area) else (here_path.back() if not here_path.is_empty() and Catalog.PLACES.has(here_path.back()) else "")
	# Start with the whole world in view, nudged towards the player.
	center = Catalog.SIZE * 0.5 + (place_pos(here_marker()) - Catalog.SIZE * 0.5) * 0.15
	zoom = 1.0
	_build_trees()
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()  # the player's marker pulses


# -----------------------------------------------------------------------------
# Places
# -----------------------------------------------------------------------------

func place_pos(id: String) -> Vector2:
	return Catalog.PLACES.get(id, Catalog.PLACES[""])


## The marker the player stands at: the deepest place on the map in the chain.
func here_marker() -> String:
	for i in range(here_path.size() - 1, -1, -1):
		if Catalog.PLACES.has(here_path[i]):
			return str(here_path[i])
	return ""


## Main places (Greenvale and the lands around it) vs places inside them.
func is_region(id: String) -> bool:
	if id == "":
		return true
	var area: Resource = AreaRegistry.find(id)
	return area != null and (area.kind == AreaData.Kind.WILDS or area.kind == AreaData.Kind.TOWN)


func is_discovered(id: String) -> bool:
	return Discovery.is_discovered(id, _flags, here_path.back() if not here_path.is_empty() else "")


## Is the marker drawn at all? Places inside an undiscovered land stay hidden.
func is_visible_place(id: String) -> bool:
	if is_region(id):
		return true
	var area: Resource = AreaRegistry.find(id)
	return area != null and is_discovered(str(area.parent))


func has_boss(id: String) -> bool:
	var area: Resource = AreaRegistry.find(id)
	if area == null:
		return false
	for e: Dictionary in area.encounters:
		var m: Resource = MonsterRegistry.find(str(e["monster"]))
		if m != null and m.is_boss:
			return true
	return false


# -----------------------------------------------------------------------------
# View transform
# -----------------------------------------------------------------------------

func _scale() -> float:
	var fit := minf(size.x / Catalog.SIZE.x, size.y / Catalog.SIZE.y)
	return maxf(0.05, fit * zoom)


func to_screen(p: Vector2) -> Vector2:
	return (p - center) * _scale() + size * 0.5


func to_map(p: Vector2) -> Vector2:
	return (p - size * 0.5) / _scale() + center


func set_zoom(z: float, around_screen: Variant = null) -> void:
	var pivot: Vector2 = around_screen if around_screen is Vector2 else size * 0.5
	var before := to_map(pivot)
	zoom = clampf(z, ZOOM_MIN, ZOOM_MAX)
	var after := to_map(pivot)
	center += before - after
	_clamp_center()
	queue_redraw()


func pan_by_screen(delta: Vector2) -> void:
	center -= delta / _scale()
	_clamp_center()
	queue_redraw()


func _clamp_center() -> void:
	center.x = clampf(center.x, 0.0, Catalog.SIZE.x)
	center.y = clampf(center.y, 0.0, Catalog.SIZE.y)


func focus(id: String) -> void:
	center = place_pos(id)
	_clamp_center()
	queue_redraw()


# -----------------------------------------------------------------------------
# Input
# -----------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
		if _touches.size() == 2:
			var pts: Array = _touches.values()
			_pinch_start = maxf(1.0, (pts[0] as Vector2).distance_to(pts[1]))
			_pinch_zoom = zoom
			_drag_moved = 99.0  # a pinch is never a tap
		accept_event()
		return
	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() >= 2:
			var pts2: Array = _touches.values()
			var d := (pts2[0] as Vector2).distance_to(pts2[1])
			set_zoom(_pinch_zoom * d / _pinch_start, ((pts2[0] as Vector2) + (pts2[1] as Vector2)) * 0.5)
		accept_event()
		return
	if event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		set_zoom(zoom * mg.factor, mg.position)
		accept_event()
		return
	if event is InputEventPanGesture:
		pan_by_screen(-(event as InputEventPanGesture).delta * 12.0)
		accept_event()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if mb.pressed:
					set_zoom(zoom * 1.15, mb.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				if mb.pressed:
					set_zoom(zoom / 1.15, mb.position)
			MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_dragging = true
					_drag_moved = 0.0 if _touches.size() < 2 else 99.0
					_press_pos = mb.position
				else:
					if _dragging and _drag_moved < 12.0:
						_tap(mb.position)
					_dragging = false
		accept_event()
		return
	if event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		if _touches.size() >= 2:
			return
		_drag_moved += mm.relative.length()
		if _drag_moved >= 12.0:
			pan_by_screen(mm.relative)
		accept_event()


## The place under a tap (big targets, so fingers hit them easily).
func place_at(screen: Vector2) -> Variant:
	var best: Variant = null
	var best_d := 1e9
	var reach := maxf(26.0, 14.0 * _scale())
	for id: String in Catalog.PLACES:
		if not is_visible_place(id):
			continue
		var d := to_screen(place_pos(id)).distance_to(screen)
		var r := reach * (1.25 if is_region(id) else 1.0)
		if d < r and d < best_d:
			best = id
			best_d = d
	return best


func _tap(screen: Vector2) -> void:
	var hit: Variant = place_at(screen)
	if hit == null:
		return
	selected = str(hit)
	place_selected.emit(selected)
	queue_redraw()


# -----------------------------------------------------------------------------
# Drawing
# -----------------------------------------------------------------------------

func _build_trees() -> void:
	_trees.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8080
	for f: Array in Catalog.FORESTS:
		var c: Vector2 = f[0]
		var r := float(f[1])
		var n := int(r * r / 110.0)
		for i in n:
			var a := rng.randf() * TAU
			var d := sqrt(rng.randf()) * r
			var p := c + Vector2(cos(a), sin(a) * 0.75) * d
			_trees.append([p, rng.randf_range(6.5, 10.0), str(f[2]), rng.randf()])
	_trees.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).y < (b[0] as Vector2).y)


func _draw() -> void:
	var s := _scale()
	draw_rect(Rect2(Vector2.ZERO, size), SEA_DEEP)
	# Sea waves.
	var font := get_theme_default_font()
	_draw_land(s)
	for lake: Array in Catalog.LAKES:
		_ellipse(to_screen(lake[0]), (lake[1] as Vector2) * s, Color("cfe6f2") if lake[2] == "ice" else RIVER, 18)
		_ellipse(to_screen(lake[0]), (lake[1] as Vector2) * s * 0.7, Color("e8f4fa") if lake[2] == "ice" else RIVER.lightened(0.15), 18)
	for river: Array in Catalog.RIVERS:
		var pts := PackedVector2Array()
		for p: Vector2 in river:
			pts.append(to_screen(p))
		draw_polyline(pts, RIVER, maxf(2.0, 4.0 * s), true)
	for road: Array in Catalog.ROADS:
		_dashed(road, s)
	for m: Array in Catalog.MOUNTAINS:
		_mountain(to_screen(m[0]), float(m[1]) * s)
	for v: Array in Catalog.VOLCANOES:
		_volcano(to_screen(v[0]), float(v[1]) * s)
	for t: Array in _trees:
		_tree(to_screen(t[0]), float(t[1]) * s, str(t[2]))
	_draw_fog(s)
	# Places: regions last so their names sit on top.
	for id: String in Catalog.PLACES:
		if not is_region(id) and is_visible_place(id):
			_marker(id, s, font)
	for id: String in Catalog.PLACES:
		if is_region(id):
			_marker(id, s, font)
	_player_marker(s, font)
	# Compass rose.
	_compass(Vector2(size.x - 46, size.y - 52), font)


func _draw_land(s: float) -> void:
	var pts := PackedVector2Array()
	for p: Vector2 in Catalog.COAST:
		pts.append(to_screen(p))
	# Shallow water band, then the land.
	var shallow := PackedVector2Array()
	var mid := to_screen(Catalog.SIZE * 0.5)
	for p: Vector2 in pts:
		shallow.append(mid + (p - mid) * 1.035)
	draw_colored_polygon(shallow, SEA)
	draw_colored_polygon(pts, LAND)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, LAND_EDGE, maxf(2.0, 3.0 * s), true)
	# Soft colour regions: snow in the north, green around Greenvale.
	_ellipse(to_screen(Vector2(470, 90)), Vector2(260, 95) * s, Color(1, 1, 1, 0.42), 28)
	_ellipse(to_screen(Vector2(560, 520)), Vector2(240, 140) * s, Color(0.55, 0.75, 0.38, 0.28), 28)
	_ellipse(to_screen(Vector2(228, 290)), Vector2(140, 110) * s, Color(0.35, 0.28, 0.45, 0.28), 28)
	_ellipse(to_screen(Vector2(760, 270)), Vector2(110, 90) * s, Color(0.75, 0.62, 0.45, 0.3), 28)
	# Phase 10: the grey ash lands of Askelandet.
	_ellipse(to_screen(Vector2(1050, 230)), Vector2(190, 200) * s, Color(0.32, 0.28, 0.26, 0.38), 28)


func _ellipse(c: Vector2, r: Vector2, color: Color, segments: int) -> void:
	var pts := PackedVector2Array()
	for i in segments:
		var a := TAU * i / segments
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, color)


func _dashed(road: Array, s: float) -> void:
	for i in road.size() - 1:
		var a := to_screen(road[i])
		var b := to_screen(road[i + 1])
		var length := a.distance_to(b)
		var dash := maxf(5.0, 8.0 * s)
		var n := int(length / (dash * 1.8))
		for k in n:
			var t0 := float(k) / n
			var t1 := t0 + dash / maxf(1.0, length)
			draw_line(a.lerp(b, t0), a.lerp(b, minf(1.0, t1)), ROAD, maxf(2.0, 3.0 * s), true)


func _mountain(c: Vector2, h: float) -> void:
	var w := h * 1.1
	var peak := c + Vector2(0, -h * 0.75)
	var left := c + Vector2(-w * 0.6, h * 0.25)
	var right := c + Vector2(w * 0.6, h * 0.25)
	draw_colored_polygon(PackedVector2Array([left, peak, right]), Color("9a9488"))
	draw_colored_polygon(PackedVector2Array([peak, right, c + Vector2(w * 0.05, h * 0.25)]), Color("6f6a62"))
	var cap := 0.38
	draw_colored_polygon(PackedVector2Array([peak, peak.lerp(left, cap), peak.lerp(c + Vector2(0, h * 0.25), cap * 0.55), peak.lerp(right, cap)]), Color("f4f6fa"))
	draw_polyline(PackedVector2Array([left, peak, right]), INK.lightened(0.2), maxf(1.0, h * 0.04), true)


## Phase 10: a dark cone with a glowing crater and a wisp of smoke.
func _volcano(c: Vector2, h: float) -> void:
	var w := h * 1.25
	var top := c + Vector2(0, -h * 0.75)
	var left := c + Vector2(-w * 0.6, h * 0.25)
	var right := c + Vector2(w * 0.6, h * 0.25)
	var tl := top + Vector2(-w * 0.12, 0)
	var tr := top + Vector2(w * 0.12, 0)
	draw_colored_polygon(PackedVector2Array([left, tl, tr, right]), Color("4a403a"))
	draw_colored_polygon(PackedVector2Array([top, tr, right, c + Vector2(w * 0.05, h * 0.25)]), Color("2e2826"))
	draw_colored_polygon(PackedVector2Array([tl, tr, top + Vector2(w * 0.05, h * 0.08), top + Vector2(-w * 0.05, h * 0.08)]), Color("ff6a1a"))
	draw_line(top + Vector2(-w * 0.03, h * 0.05), top + Vector2(-w * 0.05, h * 0.4), Color("ff8a2a"), maxf(1.0, h * 0.05))
	draw_circle(top + Vector2(w * 0.05, -h * 0.25), h * 0.16, Color(0.4, 0.38, 0.38, 0.55))
	draw_circle(top + Vector2(w * 0.16, -h * 0.45), h * 0.12, Color(0.4, 0.38, 0.38, 0.4))
	draw_polyline(PackedVector2Array([left, tl, tr, right]), INK.lightened(0.2), maxf(1.0, h * 0.04), true)


func _tree(c: Vector2, h: float, kind: String) -> void:
	match kind:
		"ash":
			draw_line(c, c + Vector2(0, -h * 1.0), Color("2a2422"), maxf(1.0, h * 0.14))
			draw_line(c + Vector2(0, -h * 0.6), c + Vector2(-h * 0.3, -h * 0.9), Color("2a2422"), maxf(1.0, h * 0.09))
			draw_line(c + Vector2(0, -h * 0.5), c + Vector2(h * 0.28, -h * 0.8), Color("2a2422"), maxf(1.0, h * 0.09))
		"dark":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.45, 0), c + Vector2(0, -h * 1.2), c + Vector2(h * 0.45, 0)]), Color("3a3450"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -h * 1.2), c + Vector2(h * 0.45, 0), c + Vector2(0, 0)]), Color("2a2440"))
		"snow":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.42, 0), c + Vector2(0, -h * 1.15), c + Vector2(h * 0.42, 0)]), Color("4a6a5a"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.2, -h * 0.6), c + Vector2(0, -h * 1.15), c + Vector2(h * 0.2, -h * 0.6)]), Color("f0f4f8"))
		_:
			draw_line(c, c + Vector2(0, -h * 0.4), Color("6a4a2a"), maxf(1.0, h * 0.18))
			draw_circle(c + Vector2(0, -h * 0.7), h * 0.45, Color("5a8a3a"))
			draw_circle(c + Vector2(-h * 0.12, -h * 0.82), h * 0.22, Color("74a44a"))


## Undiscovered lands lie under drifting dark clouds.
func _draw_fog(s: float) -> void:
	for id: String in Catalog.PLACES:
		if not is_region(id) or is_discovered(id):
			continue
		var c := to_screen(place_pos(id))
		for k in 7:
			var a := TAU * k / 7.0 + _time * 0.05
			var r := (34.0 + 10.0 * sin(k * 1.7)) * s
			draw_circle(c + Vector2(cos(a), sin(a) * 0.6) * 42.0 * s, r, Color(0.16, 0.13, 0.12, 0.55))
		draw_circle(c, 52.0 * s, Color(0.12, 0.1, 0.09, 0.6))


func _label(font: Font, text: String, at: Vector2, font_size: int, color: Color, outline: Color = Color(0.1, 0.07, 0.04, 0.9)) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var p := at - Vector2(w * 0.5, 0)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(3, font_size / 4), outline)
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _marker(id: String, s: float, font: Font) -> void:
	var c := to_screen(place_pos(id))
	if c.x < -80 or c.y < -80 or c.x > size.x + 80 or c.y > size.y + 80:
		return
	var region := is_region(id)
	var found := is_discovered(id)
	var area: Resource = AreaRegistry.find(id)
	var r := clampf((15.0 if region else 9.0) * s, 16.0 if region else 11.0, 30.0 if region else 20.0)
	var fill := Color("e0b04a")
	if not region:
		fill = Color("b04a3a") if has_boss(id) else (Color("6a5a8a") if area != null and not area.encounters.is_empty() else Color("4a8a5a"))
	if not found:
		fill = Color(0.35, 0.32, 0.3)
	if id == selected:
		draw_circle(c, r + 7.0, Color(1, 0.95, 0.7, 0.55 + 0.25 * sin(_time * 4.0)))
	draw_circle(c, r + 2.5, INK)
	draw_circle(c, r, fill)
	_glyph(id, c, r, found)
	if Discovery.lock_reason(id, _character, _flags) != "":
		_lock(c + Vector2(r * 0.8, -r * 0.8), r * 0.55)
	# Names: always for the lands, for the places inside when zoomed in or selected.
	var show_name := region or zoom >= 1.7 or id == selected
	if not show_name:
		return
	var title := _place_name(id) if found or region else "?"
	if not found and region:
		title = "Ukjent land"
	var fs := int(clampf((17.0 if region else 12.0) * s, 15.0 if region else 13.0, 30.0 if region else 20.0))
	_label(font, title, c + Vector2(0, r + fs + 4.0), fs, Color("fff2cf") if found else Color(0.8, 0.78, 0.74))


func _place_name(id: String) -> String:
	if id == "":
		return str(Catalog.GREENVALE["name"])
	var area: Resource = AreaRegistry.find(id)
	return str(area.display_name) if area != null else id


## A tiny picture inside each marker.
func _glyph(id: String, c: Vector2, r: float, found: bool) -> void:
	var ink := Color(0.15, 0.1, 0.06) if found else Color(0.6, 0.58, 0.55)
	if not found:
		draw_string(get_theme_default_font(), c + Vector2(-r * 0.28, r * 0.38), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 1.1), ink)
		return
	var area: Resource = AreaRegistry.find(id)
	var kind: int = -1 if area == null else int(area.kind)
	if id == "" or kind == AreaData.Kind.TOWN:
		for dx: float in [-0.35, 0.3]:
			var b := c + Vector2(dx * r, r * 0.35)
			draw_rect(Rect2(b + Vector2(-r * 0.22, -r * 0.4), Vector2(r * 0.44, r * 0.4)), Color("f6e7c8"))
			draw_colored_polygon(PackedVector2Array([b + Vector2(-r * 0.3, -r * 0.4), b + Vector2(0, -r * 0.75), b + Vector2(r * 0.3, -r * 0.4)]), Color("8a2f2a"))
		return
	if kind == AreaData.Kind.WILDS or kind == AreaData.Kind.GROVE:
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.5, r * 0.45), c + Vector2(0, -r * 0.6), c + Vector2(r * 0.5, r * 0.45)]), Color("2f5a2a"))
		return
	if has_boss(id):
		draw_circle(c + Vector2(0, -r * 0.08), r * 0.45, Color("f2ead8"))
		draw_rect(Rect2(c + Vector2(-r * 0.22, r * 0.25), Vector2(r * 0.44, r * 0.22)), Color("f2ead8"))
		draw_circle(c + Vector2(-r * 0.17, -r * 0.1), r * 0.12, ink)
		draw_circle(c + Vector2(r * 0.17, -r * 0.1), r * 0.12, ink)
		return
	# Combat places: crossed swords.
	var w := maxf(1.5, r * 0.16)
	draw_line(c + Vector2(-r * 0.5, r * 0.5), c + Vector2(r * 0.5, -r * 0.5), Color("f2ead8"), w)
	draw_line(c + Vector2(r * 0.5, r * 0.5), c + Vector2(-r * 0.5, -r * 0.5), Color("f2ead8"), w)


func _lock(c: Vector2, r: float) -> void:
	draw_arc(c + Vector2(0, -r * 0.3), r * 0.45, PI, TAU, 10, INK, maxf(1.5, r * 0.25))
	draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.3), Vector2(r * 1.2, r * 0.9)), Color("c9a24a"))


func _player_marker(s: float, font: Font) -> void:
	var c := to_screen(place_pos(here_marker()))
	var pulse := 0.5 + 0.5 * sin(_time * 3.5)
	draw_arc(c, 24.0 + 10.0 * pulse, 0, TAU, 32, Color(1, 0.3, 0.2, 0.9 - 0.6 * pulse), 3.0)
	# A small figure with a red banner.
	var top := c + Vector2(0, -34)
	draw_line(top + Vector2(0, 0), top + Vector2(0, 22), INK, 2.5)
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(14, 5), top + Vector2(0, 10)]), Color("d6413a"))
	# A small dark tag so the text reads over any other label.
	var tag_size := font.get_string_size("DU ER HER", HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	var tag_at := top + Vector2(0, -12)
	draw_rect(Rect2(tag_at - Vector2(tag_size.x * 0.5 + 6, tag_size.y * 0.8 + 1), tag_size + Vector2(12, 3)), Color(0.45, 0.1, 0.08, 0.92))
	_label(font, "DU ER HER", tag_at, 13, Color("ffe6dc"))


func _compass(c: Vector2, font: Font) -> void:
	draw_circle(c, 26, Color(0.95, 0.88, 0.7, 0.85))
	draw_arc(c, 26, 0, TAU, 24, INK, 2.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -22), c + Vector2(6, 0), c + Vector2(-6, 0)]), Color("b0402a"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, 22), c + Vector2(6, 0), c + Vector2(-6, 0)]), INK)
	_label(font, "N", c + Vector2(0, -30), 14, Color("fff2cf"))
