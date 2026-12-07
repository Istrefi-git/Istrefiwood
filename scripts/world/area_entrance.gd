extends "res://scripts/world/circle_node.gd"
## A gold rune circle that leads into a place (a house, a dungeon, a town or
## the wilds), or back out to the place it was entered from. Shows the place's
## name and its monster levels, coloured by difficulty compared with the
## player. Doors of houses get a smaller white-gold circle. A closed place
## shows what it requires and turns grey until the hero qualifies.
## Phase 9.5: a house, cave or dungeon with fights inside has a red circle at
## its door and says how many fights wait there (not what waits in them).

const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const CombatRules := preload("res://scripts/battle/combat_rules.gd")

const COLOR_DOOR := Color("ffeec2")
const COLOR_LOCKED := Color("ff6b5b")

var area: Resource
var is_exit := false

var _level_label: Label3D
var _lock_label: Label3D
var _locked := false
var _check_timer := 0.0


func setup(area_data: Resource, exit: bool) -> void:
	area = area_data
	is_exit = exit
	var small: bool = area.door and not exit
	trigger_radius = 0.65 if small else 0.85
	interact_radius = 1.9 if small else 2.3
	interact_verb = "GÅ UT" if exit else "GÅ INN"
	display_name = "Til " + _parent_name() if exit else _title()


func _title() -> String:
	return str(area.entrance_label) if str(area.entrance_label) != "" else str(area.display_name)


func _parent_name() -> String:
	return AreaRegistry.name_of(str(area.parent))


func _ready() -> void:
	var small: bool = area.door and not is_exit
	var circle_color: Color = COLOR_DOOR if small else RuneCircle.COLOR_PORTAL
	if _has_fights() and not is_exit:
		circle_color = RuneCircle.COLOR_BATTLE
	_build_circle(circle_color, 0.9 if small else 1.35)
	if is_exit:
		_make_label(("TIL " + _parent_name()).to_upper(), 56, 1.7, Color("f6e7c8"))
		return
	var title_y := 1.9 if small else 2.6
	_make_label(_title().to_upper(), 52 if small else 60, title_y, Color("f6e7c8"))
	# A town names its own range ("levels"); other places show the levels
	# of the monsters inside them (and in the caves inside them).
	var text := str(area.layout.get("levels", ""))
	if text == "":
		text = AreaRegistry.level_text(area)
	if text != "":
		_level_label = _make_label(text, 50, title_y - 0.9, Color.WHITE)
	_lock_label = _make_label("", 40, title_y + 0.85, COLOR_LOCKED)
	_refresh()
	GameState.stats_changed.connect(_refresh)
	GameState.quests_changed.connect(_refresh)


## True if fights wait inside this very place (not only deeper in).
func _has_fights() -> bool:
	return not area.encounters.is_empty()


func _refresh() -> void:
	if GameState.character == null or not is_instance_valid(_lock_label):
		return
	var reason := GameState.area_lock_reason(str(area.id))
	_locked = reason != ""
	var tag := ""
	if _has_fights():
		var n: int = area.encounters.size()
		tag = "1 KAMP" if n == 1 else "%d KAMPER" % n
		if _has_boss():
			tag = "BOSSROM" if n == 1 else tag + " · BOSS"
	var arena: Variant = area.layout.get("arena")
	if arena is Dictionary:
		# Arenas (phase 9.5): floors x rooms, and how often it was cleared.
		var floors: Array = (arena as Dictionary).get("floors", [])
		var done := int(GameState.flags.get("run_done_" + str(area.id), 0))
		tag = "ARENA · %d ETASJER" % floors.size() + ("  ·  FULLFØRT %dx" % done if done > 0 else "")
	_lock_label.text = ("LÅST – " + reason.trim_suffix(".")).to_upper() if _locked else tag
	if circle:
		circle.call("set_active", not _locked)
	if _level_label != null:
		var levels := AreaRegistry.level_range(area)
		var top := int(area.layout.get("level_max", levels.y))
		# Coloured by the toughest monster inside.
		_level_label.modulate = CombatRules.difficulty_color(top, GameState.character.level) if top > 0 else Color.WHITE


## True if a boss waits in this place (its own battle circles).
func _has_boss() -> bool:
	for e: Dictionary in area.encounters:
		var m: Resource = preload("res://scripts/data/monster_registry.gd").find(str(e["monster"]))
		if m != null and m.is_boss:
			return true
	return false


func _process(delta: float) -> void:
	super._process(delta)
	if is_exit:
		return
	_check_timer += delta
	if _check_timer > 2.0:
		_check_timer = 0.0
		_refresh()


func _trigger() -> void:
	if is_exit:
		GameState.leave_area()
		return
	var reason := GameState.area_lock_reason(str(area.id))
	if reason != "":
		# Closed: say why, and wait until the hero has stepped out again.
		Events.notification_requested.emit("Låst: " + reason)
		_triggered = false
		_armed = false
		return
	GameState.enter_area(area.id)
