extends CanvasLayer
## WorldMapManager window (phase 8): the illustrated world map with an info
## box for the chosen place. Opened from the map button in the HUD or with
## M; closed with «Lukk», Esc or M. Movement is paused while it is open.
## All facts in the info box come from the game's area data.

signal closed

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const MapView := preload("res://scripts/ui/world_map_view.gd")
const ArenaRun := preload("res://scripts/core/arena_run.gd")
const Catalog := preload("res://scripts/data/world_map_catalog.gd")
const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const AreaData := preload("res://scripts/data/area_data.gd")
const Discovery := preload("res://scripts/core/discovery.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")

const DIFFICULTY_NAMES := ["Lett", "Jevn", "Krevende", "Farlig"]

var view: Control
var _info: VBoxContainer
var _count: Label
var _was_in_dialogue := false
var _closing := false


func _ready() -> void:
	layer = 30
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	var panel := PanelContainer.new()
	var style := UIStyle.panel(Color(0.1, 0.075, 0.06, 0.98), UIStyle.GOLD, 14, 3)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 8
	panel.offset_top = 8
	panel.offset_right = -8
	panel.offset_bottom = -8
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	box.add_child(header)
	header.add_child(UIStyle.make_label("Verdenskart", 28, UIStyle.GOLD, 6))
	_count = UIStyle.make_label("", 15, UIStyle.PARCHMENT, 3)
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_count)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var minus := UIStyle.make_button("−", false, 24, Vector2(52, 44))
	minus.pressed.connect(func() -> void: view.call("set_zoom", view.zoom / 1.3))
	header.add_child(minus)
	var plus := UIStyle.make_button("+", false, 24, Vector2(52, 44))
	plus.pressed.connect(func() -> void: view.call("set_zoom", view.zoom * 1.3))
	header.add_child(plus)
	var me := UIStyle.make_button("Min posisjon", false, 16, Vector2(130, 44))
	me.pressed.connect(func() -> void:
		var here: String = view.call("here_marker")
		view.call("focus", here)
		_select(here))
	header.add_child(me)
	var close_btn := UIStyle.make_button("Lukk", true, 18, Vector2(96, 44))
	close_btn.pressed.connect(close)
	header.add_child(close_btn)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIStyle.panel(Color("2e5670"), UIStyle.GOLD_DARK, 8, 2))
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(frame)
	view = Control.new()
	view.set_script(MapView)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(view)
	view.call("setup", GameState.flags, GameState.current_area, GameState.character)
	view.connect("place_selected", _select)

	var side := PanelContainer.new()
	var side_style := UIStyle.panel(Color(0.14, 0.105, 0.08, 0.96), UIStyle.GOLD_DARK, 10, 2)
	side_style.content_margin_left = 12
	side_style.content_margin_right = 12
	side_style.content_margin_top = 10
	side_style.content_margin_bottom = 10
	side.add_theme_stylebox_override("panel", side_style)
	side.custom_minimum_size = Vector2(250 if ScreenScale.compact else 300, 0)
	body.add_child(side)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	_info = VBoxContainer.new()
	_info.add_theme_constant_override("separation", 6)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_info)

	var ids: Array = Catalog.PLACES.keys()
	_count.text = "Oppdaget: %d av %d steder" % [Discovery.count_discovered(ids, GameState.flags, GameState.current_area), ids.size()]
	_select(str(view.selected))
	_was_in_dialogue = GameState.in_dialogue
	GameState.in_dialogue = true
	GameState.note_tutorial("map")


func close() -> void:
	if _closing:
		return
	_closing = true
	GameState.in_dialogue = _was_in_dialogue
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	var key := (event as InputEventKey).physical_keycode
	match key:
		KEY_ESCAPE, KEY_M:
			if not event.is_echo():
				close()
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			view.call("set_zoom", view.zoom * 1.2)
		KEY_MINUS, KEY_KP_SUBTRACT:
			view.call("set_zoom", view.zoom / 1.2)
		KEY_LEFT, KEY_A:
			view.call("pan_by_screen", Vector2(60, 0))
		KEY_RIGHT, KEY_D:
			view.call("pan_by_screen", Vector2(-60, 0))
		KEY_UP, KEY_W:
			view.call("pan_by_screen", Vector2(0, 60))
		KEY_DOWN, KEY_S:
			view.call("pan_by_screen", Vector2(0, -60))
		_:
			return
	get_viewport().set_input_as_handled()


# -----------------------------------------------------------------------------
# Info box
# -----------------------------------------------------------------------------

func _select(id: String) -> void:
	view.selected = id
	for child in _info.get_children():
		_info.remove_child(child)
		child.queue_free()
	var found: bool = view.call("is_discovered", id)
	var here: bool = id == "" and GameState.current_area == "" or id in view.here_path
	var area: Resource = AreaRegistry.find(id)
	var title: String = view.call("_place_name", id)
	if not found:
		title = "Ukjent sted" if area != null and not bool(view.call("is_region", id)) else title
	_add(title, 22, UIStyle.GOLD)
	var type_text := str(Catalog.GREENVALE["type"]) if id == "" else str(Catalog.KIND_NAMES.get(int(area.kind), "Sted"))
	if area != null and area.kind == AreaData.Kind.DUNGEON and _has_boss(area):
		type_text = "Bossrom" if area.encounters.size() == 1 else "Dungeon med boss"
	if area != null and ArenaRun.is_arena(id):
		var adef: Dictionary = ArenaRun.def_of(id)
		type_text = "Arena · %d etasjer" % (adef.get("floors", []) as Array).size()
	var parent_text := ""
	if area != null:
		parent_text = "  ·  i " + AreaRegistry.name_of(str(area.parent))
	_add(type_text + parent_text, 14, Color(1, 1, 1, 0.75))
	if here:
		_add("Du er her" if id == view.call("here_marker") else "Du er her inne", 16, Color("ff9a7a"))
	var lock := Discovery.lock_reason(id, GameState.character, GameState.flags)
	if lock != "":
		_add("Låst: " + lock, 15, Color("ff6b5b"))
	if not found:
		_add("Du har ikke vært her ennå. Dra dit for å utforske stedet.", 15, UIStyle.PARCHMENT)
		var r0 := AreaRegistry.level_range(area) if area != null else Vector2i.ZERO
		if r0.y > 0:
			_add("Anbefalt nivå: " + AreaRegistry.level_text(area).trim_prefix("Nivå "), 15, UIStyle.PARCHMENT)
		return
	var desc := str(Catalog.GREENVALE["desc"]) if id == "" else _clean(str(area.subtitle))
	_add(desc, 15, UIStyle.PARCHMENT)
	# Levels and how hard it is for this hero.
	var r := AreaRegistry.level_range(area) if area != null else Vector2i.ZERO
	if area != null and r.y <= 0 and area.layout.has("levels"):
		_add("Anbefalt nivå: " + str(area.layout["levels"]).trim_prefix("Nivå "), 15, UIStyle.PARCHMENT)
	if r.y > 0:
		_add("Anbefalt nivå: " + AreaRegistry.level_text(area).trim_prefix("Nivå "), 15, UIStyle.PARCHMENT)
		if GameState.character != null:
			var d := CombatRules.difficulty(r.y, GameState.character.level)
			_add("Vanskelighetsgrad: " + DIFFICULTY_NAMES[int(d)], 15, CombatRules.DIFFICULTY_COLORS[d])
		if AreaRegistry.own_level_range(area).y <= 0:
			_add("Selve området er trygt. Monstrene holder til i kampområdene.", 14, Color("7dffb2"))
	else:
		_add("Trygt område: ingen monstre", 15, Color("7dffb2"))
	# Important places and combat places inside.
	var important: Array = []
	var combat: Array = []
	var lands: Array = []
	if id == "":
		important.append_array(Catalog.GREENVALE["important"])
	for child in AreaRegistry.children_of(id):
		var name_text := str(child.display_name)
		# Houses and shops of a known place are known; lands and combat
		# places stay a mystery until the player has been there.
		var secret: bool = AreaRegistry.level_range(child).y > 0 or bool(view.call("is_region", str(child.id)))
		if secret and not bool(view.call("is_discovered", str(child.id))):
			name_text = "??? (ikke funnet)"
		if bool(view.call("is_region", str(child.id))):
			lands.append("%s  %s" % [name_text, AreaRegistry.level_text(child)])
		elif AreaRegistry.level_range(child).y > 0:
			var tag := "  (boss)" if _has_boss(child) else ""
			combat.append("%s  %s%s" % [name_text, AreaRegistry.level_text(child), tag])
		else:
			important.append(name_text)
	if not important.is_empty():
		_add("Viktige steder", 16, UIStyle.GOLD)
		for line: String in important:
			_add("•  " + line, 14, UIStyle.PARCHMENT)
	if not combat.is_empty():
		_add("Kampområder og dungeons", 16, UIStyle.GOLD)
		for line: String in combat:
			_add("•  " + line, 14, UIStyle.PARCHMENT)
	if not lands.is_empty():
		_add("Veier herfra", 16, UIStyle.GOLD)
		for line: String in lands:
			_add("•  " + line, 14, UIStyle.PARCHMENT)
	# Who lives here.
	if area != null and not area.encounters.is_empty():
		var names := {}
		for e: Dictionary in area.encounters:
			var m: Resource = MonsterRegistry.find(str(e["monster"]))
			if m != null:
				names[str(m.display_name)] = true
		_add("Monstre", 16, UIStyle.GOLD)
		_add(", ".join(PackedStringArray(names.keys())), 14, UIStyle.PARCHMENT)


func _has_boss(area: Resource) -> bool:
	for e: Dictionary in area.encounters:
		var m: Resource = MonsterRegistry.find(str(e["monster"]))
		if m != null and m.is_boss:
			return true
	return false


func _clean(text: String) -> String:
	var t := text.strip_edges().trim_prefix("~").trim_suffix("~").strip_edges()
	return t.substr(0, 1).to_upper() + t.substr(1) + ("." if not t.ends_with(".") else "")


func _add(text: String, font_size: int, color: Color) -> Label:
	var label := UIStyle.make_label(text, font_size, color, 3)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(220 if ScreenScale.compact else 270, 0)
	_info.add_child(label)
	return label
