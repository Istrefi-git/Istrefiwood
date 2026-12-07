extends RefCounted
## The rules of an arena run (phase 9.5). The run itself is a run_state.gd
## run; an arena adds which room the hero is in and which rooms are done:
##   runs[arena]["arena"] = {"index": room number (all floors in a row),
##                           "done": {room key: true}}
## A room with fights is done when every fight in it is won in this run; a
## room without fights when its chest, puzzle or hidden lever is used.
## Rewards: monsters pay in battle as usual; finishing a floor gives a little
## gold and a potion, finishing the arena gives XP, gold and items, all once
## per run. The first completion pays most; later runs pay less (no limits).

const RunState := preload("res://scripts/core/run_state.gd")
const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const ArenaCatalog := preload("res://scripts/data/arena_catalog.gd")
const MonsterCurve := preload("res://scripts/data/monster_curve.gd")

const TYPE_NAMES := {
	"kamp": "Kamp", "gruppe": "Gruppe", "flere": "Flere kamper", "elite": "Elite",
	"boss": "Boss", "kiste": "Kiste", "mekanisme": "Mekanisme", "utforsk": "Utforsk", "tom": "Pust i bakken",
}


static func is_arena(area_id: String) -> bool:
	var area := AreaRegistry.find(area_id)
	return area != null and area.layout.get("arena") is Dictionary


static func def_of(area_id: String) -> Dictionary:
	var area := AreaRegistry.find(area_id)
	return area.layout.get("arena", {}) if area != null else {}


## Every room in order: [{floor, room, key, def}].
static func rooms(area_id: String) -> Array:
	var out: Array = []
	var floors: Array = def_of(area_id).get("floors", [])
	for f in floors.size():
		var list: Array = floors[f]["rooms"]
		for r in list.size():
			out.append({"floor": f, "room": r, "key": "%d_%d" % [f, r], "def": list[r]})
	return out


static func _state(runs: Dictionary, root: String) -> Dictionary:
	if not RunState.is_active(runs, root):
		return {}
	var run: Dictionary = runs[root]
	if typeof(run.get("arena")) != TYPE_DICTIONARY:
		run["arena"] = {"index": 0, "done": {}}
	var st: Dictionary = run["arena"]
	if typeof(st.get("done")) != TYPE_DICTIONARY:
		st["done"] = {}
	st["index"] = clampi(int(st.get("index", 0)), 0, maxi(0, rooms(root).size() - 1))
	return st


## Battle circle ids of a room.
static func room_fights(root: String, index: int) -> Array:
	var all := rooms(root)
	if index < 0 or index >= all.size():
		return []
	var out: Array = []
	var fights: Array = all[index]["def"].get("fights", [])
	for k in fights.size():
		out.append(ArenaCatalog.fight_id(root, int(all[index]["floor"]), int(all[index]["room"]), k))
	return out


static func is_room_done(runs: Dictionary, root: String, index: int) -> bool:
	var st := _state(runs, root)
	if st.is_empty():
		return false
	var all := rooms(root)
	if index < 0 or index >= all.size():
		return false
	var fights := room_fights(root, index)
	if fights.is_empty():
		return (st["done"] as Dictionary).has(all[index]["key"])
	for f: String in fights:
		if not RunState.is_cleared(runs, root, f):
			return false
	return true


static func info(runs: Dictionary, root: String) -> Dictionary:
	var st := _state(runs, root)
	if st.is_empty():
		return {}
	var all := rooms(root)
	var i: int = st["index"]
	var room: Dictionary = all[i]
	var floors: Array = def_of(root).get("floors", [])
	return {"index": i, "total": all.size(), "floor": room["floor"], "room": room["room"],
		"floors": floors.size(), "rooms_in_floor": (floors[room["floor"]]["rooms"] as Array).size(),
		"floor_name": str(floors[room["floor"]].get("name", "")), "key": room["key"],
		"def": room["def"], "done": is_room_done(runs, root, i), "fights": room_fights(root, i),
		"last": i == all.size() - 1}


static func mark_done(runs: Dictionary, root: String) -> void:
	var st := _state(runs, root)
	if st.is_empty():
		return
	var all := rooms(root)
	(st["done"] as Dictionary)[all[st["index"]]["key"]] = true


## Moves on to the next room. Only from a finished room; never past the end.
static func advance(runs: Dictionary, root: String) -> bool:
	var st := _state(runs, root)
	if st.is_empty():
		return false
	var i: int = st["index"]
	if not is_room_done(runs, root, i) or i >= rooms(root).size() - 1:
		return false
	st["index"] = i + 1
	return true


## Floor and arena rewards for the current (finished) room, once per run.
## Returns a report for reward_panel.gd, or {} if there was nothing new.
static func finish_room(runs: Dictionary, root: String, character: RefCounted, flags: Dictionary) -> Dictionary:
	var inf := info(runs, root)
	if inf.is_empty() or not inf["done"] or character == null:
		return {}
	var def := def_of(root)
	var level := int(def.get("level", 5))
	var gold := 0
	var xp := 0
	var items: Array = []
	var notes: Array = []
	var heading := ""
	var title := ""
	var room_in_floor: int = inf["room"]
	if room_in_floor == int(inf["rooms_in_floor"]) - 1 and RunState.give_once(runs, root, "floor_%d" % int(inf["floor"])):
		gold += roundi(MonsterCurve.gold(level) * (2.0 + float(inf["floor"])))
		items.append(["helsedrikk", 1])
		heading = "ETASJE FULLFØRT!"
		title = "%s - etasje %d av %d" % [str(inf["floor_name"]), int(inf["floor"]) + 1, int(inf["floors"])]
	if inf["last"] and RunState.give_once(runs, root, "complete"):
		var count := int(flags.get("run_done_" + root, 0))
		var share := float(def.get("first_xp", 1.0)) if count == 0 else float(def.get("repeat_xp", 0.3))
		var need: int = load("res://scripts/core/character_data.gd").xp_required_for_level(level)
		xp += roundi(need * share / 5.0) * 5
		gold += int(def.get("gold", 0)) if count == 0 else roundi(int(def.get("gold", 0)) * 0.4)
		if count == 0:
			items.append_array(def.get("items", []))
		else:
			items.append(["arenamerke", 1])
		flags["run_done_" + root] = count + 1
		RunState.complete(runs, root)
		heading = "ARENAEN FULLFØRT!"
		var area := AreaRegistry.find(root)
		title = str(area.display_name) if area != null else root
		notes.append("Første fullføring!" if count == 0 else "Fullført %d ganger. Arenaen kan tas igjen når du vil." % (count + 1))
	if heading == "":
		return {}
	character.add_gold(gold)
	var got: Dictionary = character.receive_items(items)
	var levels: int = character.add_xp(xp)
	return {"heading": heading, "title": title, "xp": xp, "gold": gold, "items": got["added"],
		"pending": got["pending"], "levels_gained": levels, "notes": notes}


## The HUD tracker: arena, floor and room, a row of rooms, what comes next.
static func hud_lines(runs: Dictionary, root: String) -> Array:
	var inf := info(runs, root)
	if inf.is_empty():
		return []
	var area := AreaRegistry.find(root)
	var lines: Array = [[str(area.display_name), Color("e9c46a")]]
	lines.append(["  Etasje %d/%d  ·  Rom %d/%d" % [int(inf["floor"]) + 1, int(inf["floors"]),
		int(inf["room"]) + 1, int(inf["rooms_in_floor"])], Color(1, 1, 1, 0.9)])
	var row := "  "
	var first := int(inf["index"]) - int(inf["room"])
	for r in int(inf["rooms_in_floor"]):
		var i := first + r
		if is_room_done(runs, root, i):
			row += "✓ "
		elif i == int(inf["index"]):
			row += "▶ "
		else:
			row += "○ "
	lines.append([row, Color("7dffb2")])
	var cur: Dictionary = inf["def"]
	lines.append(["  Nå: %s (%s)" % [str(cur.get("name", "")), TYPE_NAMES.get(str(cur.get("type", "")), "")], Color(1, 1, 1, 0.85)])
	if RunState.is_completed(runs, root):
		lines.append(["  Arenaen er fullført!", Color("7dffb2")])
	elif not inf["last"]:
		var nxt: Dictionary = rooms(root)[int(inf["index"]) + 1]["def"]
		lines.append(["  Neste: %s" % TYPE_NAMES.get(str(nxt.get("type", "")), ""), Color(1, 1, 1, 0.6)])
	var left: int = int(inf["total"]) - int(inf["index"]) - (1 if inf["done"] else 0)
	lines.append(["  %d rom igjen" % left, Color(1, 1, 1, 0.6)])
	return lines
