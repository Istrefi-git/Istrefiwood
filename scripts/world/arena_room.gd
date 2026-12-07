extends Node3D
## One room of an arena run (phase 9.5). Reads where the hero is in the run
## (GameState.arena_info()) and fills the chamber with that room: its battle
## circles, a chest, a puzzle of rune stones or a hidden lever, plus a stone
## tablet with the room's text and the gate to the next room. The gate stays
## dark until the room is done. Rewards for finished floors and for the whole
## arena are handed out once per run (arena_run.gd).

const EncounterCircle := preload("res://scripts/world/encounter_circle.gd")
const ArenaInteract := preload("res://scripts/world/arena_interact.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")
const PropFactory := preload("res://scripts/world/prop_factory.gd")
const NP := preload("res://scripts/world/nordic_props.gd")

const GATE_SPOT := Vector2(0, -9.0)
const TABLET_SPOT := Vector2(-2.6, 7.6)
const PUZZLE_CENTRE := Vector2(0, -2.0)

var area: Resource
var _builder: Node3D
var _info: Dictionary = {}
var _gate: Node3D
var _stones: Array = []
var _pressed: Array = []


func setup(area_data: Resource, builder: Node3D) -> void:
	area = area_data
	_builder = builder


func _ready() -> void:
	_info = GameState.arena_info()
	if _info.is_empty():
		return
	var room: Dictionary = _info["def"]
	_place_tablet(room)
	match str(room.get("type", "")):
		"kiste":
			_place_chest(room)
		"mekanisme":
			_place_puzzle(room)
		"utforsk":
			_place_hidden(room)
	_place_fights()
	_place_gate()
	_refresh()
	if not GameState.spawn_position is Vector3:
		# Just walked in (not back from a battle): announce the room.
		_announce(room)


## Fights of the current room (positions and monsters from the place's encounters).
func _place_fights() -> void:
	var wanted: Array = _info["fights"]
	for e: Dictionary in area.encounters:
		if not wanted.has(str(e["id"])):
			continue
		var monster: Resource = MonsterRegistry.find(str(e["monster"]))
		if monster == null:
			continue
		var circle := Node3D.new()
		circle.set_script(EncounterCircle)
		circle.name = "Encounter_" + str(e["id"])
		circle.call("setup", monster, int(e["level"]), str(e["id"]), str(area.arena), e.get("group", []), bool(e.get("elite", false)))
		var p: Vector2 = e["position"]
		circle.position = Vector3(p.x, 0, p.y)
		add_child(circle)


func _place_gate() -> void:
	_gate = Node3D.new()
	_gate.set_script(ArenaInteract)
	_gate.name = "ArenaGate"
	var last: bool = _info["last"]
	_gate.call("setup", "gate", "Arenaen fullført" if last else "Neste rom", _on_gate)
	_gate.position = Vector3(GATE_SPOT.x, 0, GATE_SPOT.y)
	add_child(_gate)


func _place_tablet(room: Dictionary) -> void:
	var text := "Etasje %d - Rom %d: %s" % [int(_info["floor"]) + 1, int(_info["room"]) + 1, str(room.get("name", ""))]
	var sign := PropFactory.create_signpost(text)
	sign.position = Vector3(TABLET_SPOT.x, 0, TABLET_SPOT.y)
	sign.rotation_degrees.y = 20.0
	add_child(sign)


func _place_chest(room: Dictionary) -> void:
	var chest := Node3D.new()
	chest.set_script(ArenaInteract)
	chest.name = "ArenaChest"
	chest.call("setup", "chest", "Arenakiste", _on_chest.bind(room))
	chest.position = Vector3(0, 0, -2.5)
	add_child(chest)
	if _info["done"]:
		chest.call("open_lid")
		chest.call("set_enabled", false)


func _place_puzzle(room: Dictionary) -> void:
	var puzzle: Dictionary = room.get("puzzle", {})
	var names: Array = puzzle.get("stones", [])
	for i in names.size():
		var a := PI + TAU * float(i) / float(names.size()) + PI / names.size()
		var stone := Node3D.new()
		stone.set_script(ArenaInteract)
		stone.name = "Stone_" + str(names[i])
		stone.call("setup", "stone", str(names[i]), _on_stone.bind(str(names[i]), puzzle))
		stone.position = Vector3(PUZZLE_CENTRE.x + cos(a) * 4.2, 0, PUZZLE_CENTRE.y + sin(a) * 3.4)
		stone.rotation.y = -a - PI * 0.5
		add_child(stone)
		_stones.append(stone)
		if _info["done"]:
			stone.call("set_lit", true)
			stone.call("set_enabled", false)
	_place_clue(str(puzzle.get("clue", "")))


func _place_hidden(room: Dictionary) -> void:
	var hidden: Dictionary = room.get("hidden", {})
	var at: Vector2 = hidden.get("at", Vector2(-7, -6))
	# The landmark the clue speaks of, with the lever in its shadow.
	var column := _broken_column()
	column.position = Vector3(at.x + 0.9, 0, at.y + 0.6)
	add_child(column)
	var lever := Node3D.new()
	lever.set_script(ArenaInteract)
	lever.name = "HiddenLever"
	lever.call("setup", "lever", "Spak", _on_lever)
	lever.position = Vector3(at.x, 0, at.y)
	lever.rotation_degrees.y = 30.0
	add_child(lever)
	if _info["done"]:
		lever.call("pull")
		lever.call("set_enabled", false)
	_place_clue(str(hidden.get("clue", "")))


func _broken_column() -> Node3D:
	var n := Node3D.new()
	PropFactory.add_box(n, Vector3(0.9, 0.3, 0.9), Color("6e6a62"), Vector3(0, 0.15, 0))
	PropFactory.add_box(n, Vector3(0.6, 1.3, 0.6), Color("8a857a"), Vector3(0, 0.95, 0))
	var top := PropFactory.add_box(n, Vector3(0.6, 0.5, 0.6), Color("8a857a"), Vector3(0.5, 0.25, 0.6))
	top.rotation_degrees = Vector3(70, 20, 0)
	return n


## A stone tablet near the start with the clue of the room.
func _place_clue(text: String) -> void:
	if text == "":
		return
	var tablet := Node3D.new()
	tablet.position = Vector3(2.8, 0, 7.4)
	tablet.rotation_degrees.y = -20.0
	add_child(tablet)
	PropFactory.add_box(tablet, Vector3(1.4, 1.2, 0.25), Color("7a766c"), Vector3(0, 0.6, 0))
	var label := Label3D.new()
	label.text = "Tavle:\n" + text
	label.font_size = 30
	label.pixel_size = 0.01
	label.width = 520
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector3(0, 1.9, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color("f6e7c8")
	label.outline_size = 10
	label.outline_modulate = Color(0.08, 0.05, 0.03, 0.95)
	tablet.add_child(label)


func _announce(room: Dictionary) -> void:
	await get_tree().create_timer(0.7).timeout
	if not is_inside_tree():
		return
	Events.notification_requested.emit("Etasje %d · Rom %d: %s" % [int(_info["floor"]) + 1, int(_info["room"]) + 1, str(room.get("name", ""))])
	var text := str(room.get("text", ""))
	if text != "" and not GameState.in_dialogue:
		Events.dialogue_requested.emit(str(_info["floor_name"]), PackedStringArray([text]), self)


## Opens the gate once the room is done, and hands out floor / arena rewards.
func _refresh() -> void:
	_info = GameState.arena_info()
	var done: bool = _info.get("done", false)
	var last: bool = _info.get("last", false)
	_gate.call("set_enabled", done and not last)
	if not done:
		var room: Dictionary = _info["def"]
		var hint := "Låst - vinn kampene" if not (_info["fights"] as Array).is_empty() else "Låst"
		match str(room.get("type", "")):
			"kiste": hint = "Låst - åpne kisten"
			"mekanisme": hint = "Låst - løs gåten"
			"utforsk": hint = "Låst - finn spaken"
		_gate.call("set_subtitle", hint)
		return
	_gate.call("set_subtitle", "Gå gjennom ringen" if not last else "Gå ut gjennom inngangen")
	var report := GameState.arena_room_finished()
	if not report.is_empty():
		_show_report(report)


func _show_report(report: Dictionary) -> void:
	await get_tree().create_timer(0.9).timeout
	if is_inside_tree():
		Events.quest_reward_requested.emit(report)


func _on_gate(_node: Node3D) -> void:
	GameState.arena_advance()


func _on_chest(node: Node3D, room: Dictionary) -> void:
	if _info.get("done", false):
		return
	var root := str(area.id)
	var chest: Dictionary = room.get("chest", {})
	if GameState.RunState.give_once(GameState.runs, root, "chest_" + str(_info["key"])):
		var c: RefCounted = GameState.character
		var items: Array = (chest.get("items", []) as Array).duplicate(true)
		if int(chest.get("potions", 0)) > 0:
			items.append(["helsedrikk", int(chest["potions"])])
		c.add_gold(int(chest.get("gold", 0)))
		c.receive_items(items)
		Events.notification_requested.emit("Kisten: +%d gull%s" % [int(chest.get("gold", 0)),
			"" if items.is_empty() else " og %d gjenstand(er)" % items.size()])
	node.call("open_lid")
	node.call("set_enabled", false)
	GameState.arena_mark_done()
	_refresh()


func _on_stone(node: Node3D, stone_name: String, puzzle: Dictionary) -> void:
	if _info.get("done", false) or _pressed.has(stone_name):
		return
	var order: Array = puzzle.get("order", [])
	var expected := str(order[_pressed.size()]) if _pressed.size() < order.size() else ""
	if stone_name != expected:
		_pressed.clear()
		for s in _stones:
			s.call("set_lit", false)
		Events.notification_requested.emit("Steinene slukner. Det var feil rekkefølge - les tavlen igjen.")
		return
	_pressed.append(stone_name)
	node.call("set_lit", true)
	if _pressed.size() >= order.size():
		Events.notification_requested.emit("Steinene lyser! Porten åpner seg.")
		for s in _stones:
			s.call("set_enabled", false)
		GameState.arena_mark_done()
		_refresh()


func _on_lever(node: Node3D) -> void:
	if _info.get("done", false):
		return
	node.call("pull")
	node.call("set_enabled", false)
	Events.notification_requested.emit("Du trekker i spaken. Et sted i rommet går en lås opp.")
	GameState.arena_mark_done()
	_refresh()
