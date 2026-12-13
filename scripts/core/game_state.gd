extends Node
## Session state (autoload "GameState"): the active character, story flags,
## saving/loading and whether a conversation is active.

const InputSetup := preload("res://scripts/core/input_setup.gd")
const CharacterData := preload("res://scripts/core/character_data.gd")
const ClassRegistry := preload("res://scripts/data/class_registry.gd")
const SaveSystem := preload("res://scripts/core/save_system.gd")

const AUTOSAVE_INTERVAL := 20.0
## Exploration gold: x the gold of one monster of the place's level.
const EXPLORE_GOLD := 5.0
const Crafting := preload("res://scripts/core/crafting.gd")
const TutorialState := preload("res://scripts/core/tutorial_state.gd")
const RunState := preload("res://scripts/core/run_state.gd")
const ArenaRun := preload("res://scripts/core/arena_run.gd")
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const WORLD_SCENE := "res://scenes/main.tscn"
const AREA_SCENE := "res://scenes/area.tscn"
const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const QuestRegistry := preload("res://scripts/data/quest_registry.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")
## Health and mana slowly return while exploring (share of max per second).
const REGEN_PER_SECOND := 0.01
## Monsters leave the player alone this long after a battle (milliseconds).
const BATTLE_GRACE_MSEC := 5000

signal stats_changed
signal character_changed
signal game_saved
## New attacks were learned but all four slots are full: the player chooses.
signal skill_choice_needed
## The bag, worn gear, gold or waiting rewards changed.
signal inventory_changed
## A quest was accepted, moved forward or handed in.
signal quests_changed

## The active character (CharacterData), or null before one is created/loaded.
var character: RefCounted = null
## Story/world flags, e.g. {"met_maren": true}.
var flags: Dictionary = {}
## Where the player should appear when Greenvale loads (null = default spawn).
var spawn_position: Variant = null
## The house or dungeon the player is in ("" = Greenvale).
var current_area := ""
## Location whose name banner the HUD showed last ("-" = none yet).
var last_banner_location := "-"
## Registered by the player so its position can be saved.
var player_node: Node3D = null
## True while a dialogue window is open. Movement is locked during dialogue.
var in_dialogue: bool = false

## Set before switching to the battle scene:
## {"monster_id", "level", "spawn_id", "return_position": Vector3}
var pending_battle: Dictionary = {}
var in_battle := false
## Spawn id -> Time.get_ticks_msec() when that monster was defeated.
var defeated_spawns: Dictionary = {}
## Phase 9.5: the active runs through dungeons and arenas (run_state.gd).
## Saved, so a run survives saving and loading.
var runs: Dictionary = {}
## Monsters do not aggro before this time (Time.get_ticks_msec()).
var monster_grace_until := 0

var _autosave_timer := 0.0
var _regen_timer := 0.0
var _regen_carry := 0.0


func _ready() -> void:
	InputSetup.register_default_actions()


func _process(delta: float) -> void:
	if character == null or not is_instance_valid(player_node):
		return
	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		save_game()
	_regen_timer += delta
	if _regen_timer >= 1.0:
		_regen_timer -= 1.0
		# No free healing between arena rooms: potions and skills only.
		if not in_arena():
			_regenerate()


## Restores a little health and mana per second outside battle.
func _regenerate() -> void:
	var c: RefCounted = character
	var max_hp: int = c.get_max_health()
	var max_mp: int = c.get_max_mana()
	if c.health >= max_hp and c.mana >= max_mp:
		return
	c.set_health(c.health + maxi(1, roundi(max_hp * REGEN_PER_SECOND)))
	c.set_mana(c.mana + maxi(1, roundi(max_mp * REGEN_PER_SECOND)))
	stats_changed.emit()


func _notification(what: int) -> void:
	# Save when the window closes or the browser tab loses focus.
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_PAUSED:
		if character != null and is_instance_valid(player_node):
			save_game()


# -----------------------------------------------------------------------------
# Character lifecycle
# -----------------------------------------------------------------------------

func has_character() -> bool:
	return character != null


func get_class_data() -> Resource:
	if character == null:
		return ClassRegistry.find(ClassRegistry.DEFAULT_CLASS_ID)
	return character.get_class_data()


## Creates a new level 1 character and saves it, replacing the previous save
## (which is kept as a backup copy).
func start_new_character(character_name: String, class_id: String) -> void:
	last_banner_location = "-"
	var cls := ClassRegistry.find_or_default(class_id)
	var data := CharacterData.new()
	data.setup_new(character_name, cls)
	character = data
	flags = {}
	runs = {}
	# Phase 8: a new character gets the tutorial (older saves never do).
	TutorialState.begin(flags)
	spawn_position = null
	current_area = ""
	in_dialogue = false
	SaveSystem.backup_current_save()
	save_game()
	character_changed.emit()
	stats_changed.emit()
	inventory_changed.emit()
	quests_changed.emit()


## Loads the saved character. Returns false if there is no valid save.
func load_saved_game() -> bool:
	last_banner_location = "-"
	var data := SaveSystem.load_game()
	if data.is_empty():
		return false
	var loaded := CharacterData.new()
	loaded.load_dict(data["character"])
	character = loaded
	flags = data.get("flags", {}) if typeof(data.get("flags")) == TYPE_DICTIONARY else {}
	spawn_position = null
	var pos: Variant = data.get("position")
	if typeof(pos) == TYPE_ARRAY and pos.size() == 3:
		spawn_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	current_area = str(data.get("area", ""))
	if current_area != "" and AreaRegistry.find(current_area) == null:
		current_area = ""
		spawn_position = null
	# Runs (phase 9.5; older saves have none): only the run of the place the
	# hero stands in can still be going.
	runs = RunState.sanitize(data.get("runs", {}))
	var here := RunState.root_of(current_area)
	for root: String in runs.keys():
		if root != here:
			RunState.finish(runs, root)
	_begin_run(here)
	# Recipes for quests handed in and bosses beaten before phase 7.
	character.sync_recipe_unlocks(flags)
	in_dialogue = false
	character_changed.emit()
	stats_changed.emit()
	inventory_changed.emit()
	quests_changed.emit()
	return true


## Short description of the saved game for the main menu, or {} if none.
func get_save_summary() -> Dictionary:
	var data := SaveSystem.load_game()
	if data.is_empty():
		return {}
	var c: Dictionary = data["character"]
	var cls := ClassRegistry.find_or_default(str(c.get("class_id", "")))
	return {
		"name": str(c.get("name", "?")),
		"class_name": cls.display_name,
		"class_id": cls.id,
		"level": int(c.get("level", 1)),
	}


func save_game() -> bool:
	if character == null:
		return false
	var data := {
		"character": character.to_dict(),
		"flags": flags,
		"area": current_area,
		"runs": runs,
	}
	if is_instance_valid(player_node) and player_node.is_inside_tree():
		var p := player_node.global_position
		data["position"] = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
	elif spawn_position is Vector3:
		var sp: Vector3 = spawn_position
		data["position"] = [sp.x, sp.y, sp.z]
	var ok := SaveSystem.save_game(data)
	if ok:
		game_saved.emit()
	return ok


# -----------------------------------------------------------------------------
# Stats, XP and flags
# -----------------------------------------------------------------------------

func add_xp(amount: int) -> void:
	if character == null:
		return
	var gained: int = character.add_xp(amount)
	_after_xp(gained)
	stats_changed.emit()
	save_game()


## Notifications and the attack choice after XP was added.
func _after_xp(levels_gained: int) -> void:
	if levels_gained > 0:
		Events.notification_requested.emit("Nivå opp! Du nådde nivå %d" % character.level)
		var cls: Resource = character.get_class_data()
		for id: String in character.recently_learned:
			Events.notification_requested.emit("Nytt angrep: %s" % cls.find_skill(id).display_name)
		# Phase 10: skill points and the path choice.
		Events.notification_requested.emit("+%d ferdighetspoeng (Meny > Mine angrep)" % levels_gained)
		if character.path_ready():
			Events.notification_requested.emit("Du kan nå velge retning! Åpne Meny > Mine angrep.")
		quests_changed.emit()  # new quests may be offered at the new level
	if not character.pending_skills.is_empty():
		skill_choice_needed.emit.call_deferred()


# -----------------------------------------------------------------------------
# Quests (rules in quest_log.gd, data in quest_catalog.gd)
# -----------------------------------------------------------------------------

func accept_quest(quest_id: String) -> bool:
	if character == null or not character.accept_quest(quest_id):
		return false
	var quest := QuestRegistry.find(quest_id)
	Events.notification_requested.emit("Nytt oppdrag: %s" % quest["title"])
	save_game()
	quests_changed.emit()
	return true


## Hands in a ready quest. Returns the reward report ({} if not allowed).
func turn_in_quest(quest_id: String) -> Dictionary:
	if character == null:
		return {}
	var report: Dictionary = character.turn_in_quest(quest_id)
	if report.is_empty():
		return {}
	Events.notification_requested.emit("Oppdrag fullført: %s" % QuestRegistry.find(quest_id)["title"])
	for name: String in character.recipe_names(report.get("recipes", [])):
		Events.notification_requested.emit("Ny oppskrift: %s" % name)
	if not report["pending"].is_empty():
		Events.notification_requested.emit("Inventaret er fullt! Belønningen venter på deg.")
	_after_xp(int(report["levels_gained"]))
	save_game()
	stats_changed.emit()
	inventory_changed.emit()
	quests_changed.emit()
	return report


## The player talked to an NPC: counts "talk" objectives.
func record_talk(npc_id: String) -> Array:
	if character == null:
		return []
	var changed: Array = character.quests.record_talk(npc_id)
	if not changed.is_empty():
		save_game()
		quests_changed.emit()
	return changed


# -----------------------------------------------------------------------------
# Items, gear and gold
# -----------------------------------------------------------------------------

func _items_changed(stats_too: bool = false) -> void:
	save_game()
	inventory_changed.emit()
	quests_changed.emit()  # collect objectives follow the bag
	if stats_too:
		stats_changed.emit()


func equip_item(index: int) -> String:
	var reason: String = character.equip_from_inventory(index)
	if reason == "":
		_items_changed(true)
	return reason


func unequip_item(slot: String) -> String:
	var reason: String = character.unequip_to_inventory(slot)
	if reason == "":
		_items_changed(true)
	return reason


func use_item(index: int) -> Dictionary:
	var result: Dictionary = character.use_item(index)
	if result["ok"]:
		_items_changed(true)
	return result


## Crafts a recipe at a station (phase 7) and saves at once.
func craft(recipe_id: String, max_level: int = 999) -> Dictionary:
	if character == null:
		return {"ok": false, "text": ""}
	var result: Dictionary = Crafting.craft(character, recipe_id, max_level)
	if result["ok"]:
		_items_changed(true)
	return result


## Upgrades a piece at the smith ({"bag": index} or {"slot": id}) and saves.
func upgrade_item(where: Dictionary) -> Dictionary:
	if character == null:
		return {"ok": false, "text": ""}
	var result: Dictionary = Crafting.upgrade(character, where)
	if result["ok"]:
		_items_changed(true)
	return result


## Throws away items (never quest items). Returns "" or the reason.
func discard_item(index: int, amount: int = 1) -> String:
	var reason: String = character.inventory.discard_block_reason(index)
	if reason != "":
		return reason
	character.inventory.remove_at(index, amount)
	_items_changed()
	return ""


## Picks up an item lying in the world. Returns false if the bag is full.
func pick_up_item(item_id: String, count: int, pickup_id: String) -> bool:
	if character == null or character.inventory.space_for(item_id) < count:
		Events.notification_requested.emit("Inventaret er fullt!")
		return false
	character.inventory.add(item_id, count)
	if pickup_id != "":
		set_flag("picked_" + pickup_id)
	var item: RefCounted = ItemRegistry.find(item_id)
	Events.notification_requested.emit("Funnet: %s%s" % [item.display_name, " x%d" % count if count > 1 else ""])
	_items_changed()
	return true


## Opens a chest of a place (chest_catalog.gd). Gives gold and items (what
## does not fit waits in pending_rewards, so nothing is lost), marks the
## chest opened and saves in the same step: the contents can never be taken
## twice. Returns {"gold", "items", "added", "pending"} or {} if it is shut.
## Phase 10: true in Greenvale and in town areas (the storage is open there).
func in_town() -> bool:
	if current_area == "":
		return true
	var area := AreaRegistry.find(current_area)
	return area != null and bool(area.is_town)


func open_chest(area_id: String, chest_id: String) -> Dictionary:
	var ChestCatalog := preload("res://scripts/data/chest_catalog.gd")
	var area := AreaRegistry.find(area_id)
	if character == null or area == null:
		return {}
	var chest: Dictionary = {}
	for c: Dictionary in area.chests:
		if str(c.get("id", "")) == chest_id:
			chest = c
	if chest.is_empty() or not ChestCatalog.is_available(area, chest, flags):
		return {}
	var flag := ChestCatalog.flag_of(chest_id)
	var is_boss := chest.has("boss")
	var opened: Variant = flags.get(flag)
	var times := 0 if opened == null else (1 if typeof(opened) == TYPE_BOOL else int(opened))
	var loot: Dictionary = ChestCatalog.roll(area, chest, character, times)
	flags[flag] = times + 1 if is_boss else true
	character.add_gold(int(loot["gold"]))
	var got: Dictionary = character.receive_items(loot["items"])
	save_game()
	var tier_name := str(ChestCatalog.info(str(chest.get("tier", ""))).get("name", "Kiste"))
	# Short lines (they must fit a phone screen): the gold, then each item.
	Events.notification_requested.emit("%s åpnet: %d sølv" % [tier_name, int(loot["gold"])])
	for pair: Array in loot["items"]:
		var item: RefCounted = ItemRegistry.find(str(pair[0]))
		Events.notification_requested.emit("Funnet: " + item.display_name + (" x%d" % int(pair[1]) if int(pair[1]) > 1 else ""))
	if not got["pending"].is_empty():
		Events.notification_requested.emit("Inventaret er fullt! Resten venter på deg.")
	inventory_changed.emit()
	stats_changed.emit()
	quests_changed.emit()
	return {"gold": int(loot["gold"]), "items": loot["items"], "added": got["added"], "pending": got["pending"]}


## Moves rewards that waited for room into the bag. Returns what was collected.
func collect_pending_rewards() -> Array:
	var got: Array = character.collect_pending_rewards()
	if not got.is_empty():
		_items_changed()
	return got


# -----------------------------------------------------------------------------
# Battles
# -----------------------------------------------------------------------------

## Leaves the world for the battle scene. `return_position` is where the
## player reappears afterwards (unless defeated).
## `group` (phase 9.5): companions fighting alongside, [[monster id, level], ...].
func start_battle(monster_id: String, level: int, spawn_id: String, return_position: Vector3,
		arena: String = "forest", group: Array = [], elite: bool = false) -> void:
	if in_battle or character == null:
		return
	in_battle = true
	in_dialogue = false
	pending_battle = {"monster_id": monster_id, "level": level, "spawn_id": spawn_id,
		"return_position": return_position, "arena": arena, "group": group.duplicate(true), "elite": elite}
	spawn_position = return_position
	save_game()
	await _fade_out(Color(0.02, 0.02, 0.03), 0.45)
	get_tree().change_scene_to_file(BATTLE_SCENE)


## Applies the result of a battle to the character and saves.
## outcome: "victory", "defeat" or "fled". Returns a report for the UI:
## {"xp", "levels_gained", "old_stats", "new_stats", "potions_found",
##  "potions_added", "gold", "loot_added", "loot_pending", "quests_progressed"}.
## `mana_potions_left` = -1 keeps the mana potions as they are.
## `used_items` (phase 7): {item id: count} of the potions drunk in battle,
## of every strength. When given, it replaces potions_left / mana_potions_left.
func finish_battle(outcome: String, player_health: int, player_mana: int, potions_left: int,
		rewards: Dictionary = {}, mana_potions_left: int = -1, used_items: Variant = null) -> Dictionary:
	var c: RefCounted = character
	var report := {"xp": 0, "levels_gained": 0, "potions_found": 0, "potions_added": 0,
		"gold": 0, "gold_coins": 0, "loot_added": [], "loot_pending": [], "quests_progressed": [],
		"old_stats": _stat_snapshot(), "new_stats": {}, "recipes": []}
	c.set_health(player_health)
	c.set_mana(player_mana)
	if typeof(used_items) == TYPE_DICTIONARY:
		for id: Variant in used_items:
			c.inventory.remove(str(id), mini(int(used_items[id]), c.inventory.count_of(str(id))))
	else:
		c.potions = clampi(potions_left, 0, c.MAX_POTIONS)
		if mana_potions_left >= 0:
			c.mana_potions = mini(mana_potions_left, c.mana_potions)
	# Every fight uses up one battle of each active elixir.
	c.tick_buffs()
	match outcome:
		"victory":
			var spawn := str(pending_battle.get("spawn_id", ""))
			defeated_spawns[spawn] = Time.get_ticks_msec()
			var run_root := RunState.root_of_spawn(spawn)
			if RunState.is_active(runs, run_root) and not RunState.clear(runs, run_root, spawn):
				# Already won in this run (should not happen): no second reward.
				rewards = {}
			# Every monster of the fight counts (a group gives one kill each).
			var kills: Array = rewards.get("kills", [])
			if kills.is_empty():
				kills = [str(pending_battle.get("monster_id", ""))]
			var progressed: Array = []
			for monster_id: String in kills:
				_record_boss(monster_id, str(pending_battle.get("spawn_id", "")))
				report["recipes"].append_array(c.learn_unlocked_by("boss", monster_id))
				for q: Variant in c.quests.record_kill(monster_id):
					if not progressed.has(q):
						progressed.append(q)
			report["quests_progressed"] = progressed
			note_tutorial("battle")
			report["xp"] = int(rewards.get("xp", 0))
			report["potions_found"] = int(rewards.get("potions", 0))
			report["potions_added"] = c.add_potions(report["potions_found"])
			report["gold"] = int(rewards.get("gold", 0))
			c.add_gold(report["gold"])
			report["gold_coins"] = int(rewards.get("gold_coins", 0))
			c.add_gold_coins(report["gold_coins"])
			var got: Dictionary = c.receive_items(rewards.get("items", []))
			report["loot_added"] = got["added"]
			report["loot_pending"] = got["pending"]
			report["levels_gained"] = c.add_xp(report["xp"])
			report["skills_learned"] = c.recently_learned.duplicate()
			report["skills_pending"] = c.pending_skills.duplicate()
			report["run_completed"] = _check_run_done(run_root)
		"defeat":
			# Nothing is lost except the fight: wake up in the village, half restored.
			c.set_health(maxi(1, roundi(c.get_max_health() * 0.5)))
			c.set_mana(maxi(c.mana, roundi(c.get_max_mana() * 0.5)))
			# Wake up in the nearest town (Frostheim up north, else Greenvale).
			# The run is lost: the place starts over on the next visit.
			_close_run(RunState.root_of(current_area), false)
			spawn_position = null
			current_area = AreaRegistry.home_town(current_area)
	report["new_stats"] = _stat_snapshot()
	monster_grace_until = Time.get_ticks_msec() + BATTLE_GRACE_MSEC
	save_game()
	stats_changed.emit()
	inventory_changed.emit()
	quests_changed.emit()
	return report


## True right after returning from a battle (the world fades in).
var returning_from_battle := false


func return_to_world() -> void:
	returning_from_battle = true
	in_battle = false
	pending_battle = {}
	await _fade_out(Color(0.02, 0.02, 0.03), 0.35)
	get_tree().change_scene_to_file(location_scene())


## The scene for where the player is: Greenvale or the current place.
func location_scene() -> String:
	return AREA_SCENE if current_area != "" else WORLD_SCENE


## Why the hero may not enter a place right now ("" = open).
func area_lock_reason(area_id: String) -> String:
	return AreaRegistry.lock_reason(AreaRegistry.find(area_id), character, flags)


## Goes through an entrance circle into a place (from Greenvale or from the
## place above it). Closed places only show why.
var _changing_location := false

func enter_area(area_id: String) -> void:
	var area := AreaRegistry.find(area_id)
	if _changing_location or area == null:
		return
	var reason := area_lock_reason(area_id)
	if reason != "":
		Events.notification_requested.emit("Låst: " + reason)
		return
	_changing_location = true
	_respawn_place(current_area)
	_switch_run(current_area, area_id)
	flags["unlocked_" + area_id] = true
	var first_visit: bool = not flags.has("visited_" + area_id)
	flags["visited_" + area_id] = true
	if first_visit and character != null:
		_exploration_reward(area)
	if character != null:
		for quest_id: String in character.quests.record_visit(area_id):
			var q: Dictionary = QuestRegistry.find(quest_id)
			Events.notification_requested.emit("Oppdrag: %s - %s" % [str(q.get("title", "")), str(AreaRegistry.find(area_id).display_name)])
		quests_changed.emit()
	current_area = area_id
	spawn_position = null  # the place puts the player at its entrance
	player_node = null  # do not save the old position with the new place
	save_game()
	await _fade_out(Color(0.02, 0.02, 0.03), 0.4)
	returning_from_battle = true  # fade in on arrival
	_changing_location = false
	get_tree().change_scene_to_file(AREA_SCENE)


## Leaving a place brings its monsters back at once (so you can train there):
## beaten spawns of that place are forgotten, bosses included. What a boss
## has given stays: "boss_<monster>", the kill count, quest progress and the
## chests already opened. "" = Greenvale (spawns that belong to no place).
func _respawn_place(place_id: String) -> void:
	var owned := {}
	for a: Resource in AreaRegistry.get_all():
		for e: Dictionary in a.encounters:
			owned[str(e["id"])] = str(a.id)
	for spawn_id: String in defeated_spawns.keys():
		if str(owned.get(spawn_id, "")) == place_id:
			defeated_spawns.erase(spawn_id)
	for key: String in flags.keys():
		if key.begins_with("boss_time_") and str(owned.get(key.trim_prefix("boss_time_"), "")) == place_id:
			flags.erase(key)


## Gold for finding a place with monsters for the first time (phase 7).
## Saved with the "visited_" flag in the same step, so it is given once.
func _exploration_reward(area: Resource) -> void:
	var r := AreaRegistry.own_level_range(area)
	if r.y <= 0:
		return
	var gold := roundi(preload("res://scripts/data/monster_curve.gd").gold(roundi((r.x + r.y) * 0.5)) * EXPLORE_GOLD)
	character.add_gold(gold)
	Events.notification_requested.emit("Utforsket: %s  +%d sølv" % [str(area.display_name), gold])


## Leaves the current place through its exit circle, back to the place it
## was entered from (Greenvale for the first ring of places).
func leave_area() -> void:
	if _changing_location:
		return
	var area := AreaRegistry.find(current_area)
	_changing_location = true
	_respawn_place(current_area)
	var from_area := current_area
	current_area = ""
	spawn_position = null
	if area:
		current_area = str(area.parent) if AreaRegistry.find(str(area.parent)) != null else ""
		var p: Vector2 = area.return_position
		spawn_position = Vector3(p.x, 0, p.y)
	_switch_run(from_area, current_area)
	player_node = null
	save_game()
	await _fade_out(Color(0.02, 0.02, 0.03), 0.4)
	returning_from_battle = true
	_changing_location = false
	get_tree().change_scene_to_file(location_scene())


## True if the monster of this spawn is alive (not defeated recently).
## Bosses are remembered in the save (real time), other monsters only for
## this session.
func is_spawn_available(spawn_id: String, respawn_seconds: float) -> bool:
	# Inside a run: a monster beaten in this run stays beaten until it ends.
	var run_root := RunState.root_of_spawn(spawn_id)
	if RunState.is_active(runs, run_root):
		return not RunState.is_cleared(runs, run_root, spawn_id)
	var boss_time: Variant = flags.get("boss_time_" + spawn_id)
	if boss_time != null and Time.get_unix_time_from_system() - float(boss_time) < respawn_seconds:
		return false
	if not defeated_spawns.has(spawn_id):
		return true
	return Time.get_ticks_msec() - int(defeated_spawns[spawn_id]) >= respawn_seconds * 1000.0


## Seconds until a beaten boss is back (0 = it is there).
func boss_respawn_left(spawn_id: String, respawn_seconds: float) -> float:
	var boss_time: Variant = flags.get("boss_time_" + spawn_id)
	if boss_time == null:
		return 0.0
	return maxf(0.0, respawn_seconds - (Time.get_unix_time_from_system() - float(boss_time)))


# -----------------------------------------------------------------------------
# Runs (phase 9.5, run_state.gd)
# -----------------------------------------------------------------------------

## Moving from one place to another: leaving a run place ends its run
## (completed or not), entering one starts a fresh run. Moving between the
## levels of the same place keeps the run.
func _switch_run(from_area: String, to_area: String) -> void:
	var old_root := RunState.root_of(from_area)
	var new_root := RunState.root_of(to_area)
	if old_root != "" and old_root != new_root:
		_close_run(old_root, true)
	_begin_run(new_root)


func _begin_run(root: String) -> void:
	if root == "":
		return
	var counter := int(flags.get("run_count", 0)) + 1
	if RunState.begin(runs, root, counter):
		flags["run_count"] = counter
		# A new run: every monster of the place is back (bosses too).
		for spawn: String in RunState.spawns_of(root):
			defeated_spawns.erase(spawn)
			flags.erase("boss_time_" + spawn)


## Ends a run. Leaving early (or falling) loses it; the next visit is fresh.
func _close_run(root: String, left: bool) -> void:
	if root == "" or not RunState.is_active(runs, root):
		return
	if left and not RunState.is_completed(runs, root):
		var p := RunState.progress(runs, root)
		if p.x > 0:
			Events.notification_requested.emit("Du forlot %s før alt var ryddet. Neste besøk starter på nytt." % _place_name(root))
	RunState.finish(runs, root)
	for spawn: String in RunState.spawns_of(root):
		defeated_spawns.erase(spawn)
		flags.erase("boss_time_" + spawn)


## After a won fight: the whole place cleared registers the run as done.
## (Arenas finish room by room instead, see arena_room_finished.)
func _check_run_done(root: String) -> bool:
	if root == "" or ArenaRun.is_arena(root):
		return false
	if not RunState.all_cleared(runs, root) or not RunState.complete(runs, root):
		return false
	flags["run_done_" + root] = int(flags.get("run_done_" + root, 0)) + 1
	Events.notification_requested.emit("%s er ryddet! (fullført %d gang%s)" % [_place_name(root),
		int(flags["run_done_" + root]), "" if int(flags["run_done_" + root]) == 1 else "er"])
	_record_clear(root)
	return true


## Quests that ask for a whole place (or arena) to be cleared move forward.
func _record_clear(root: String) -> void:
	if character == null:
		return
	for quest_id: String in character.quests.record_clear(root):
		var q: Dictionary = QuestRegistry.find(quest_id)
		Events.notification_requested.emit("Oppdrag: %s - %s ryddet" % [str(q.get("title", "")), _place_name(root)])
	quests_changed.emit()


## Fights won / fights in the run of the place the hero is in (0/0 = none).
func run_progress() -> Vector2i:
	var root := RunState.root_of(current_area)
	if not RunState.is_active(runs, root):
		return Vector2i.ZERO
	return RunState.progress(runs, root)


## Lines for the HUD tracker about the current run: [[text, colour], ...].
func run_lines() -> Array:
	var root := RunState.root_of(current_area)
	if not RunState.is_active(runs, root):
		return []
	if ArenaRun.is_arena(root):
		return ArenaRun.hud_lines(runs, root)
	var p := RunState.progress(runs, root)
	if RunState.is_completed(runs, root):
		return [[_place_name(root), Color("e9c46a")], ["  Ryddet! Gå ut for en ny runde.", Color("7dffb2")]]
	return [[_place_name(root), Color("e9c46a")], ["  %d / %d kamper vunnet" % [p.x, p.y], Color(1, 1, 1, 0.85)]]


# -----------------------------------------------------------------------------
# Arenas (phase 9.5, arena_run.gd)
# -----------------------------------------------------------------------------

func in_arena() -> bool:
	return ArenaRun.is_arena(current_area)


## The room the hero stands in: {index, total, floor, room, floors, rooms_in_floor, def, done}.
func arena_info() -> Dictionary:
	if not in_arena():
		return {}
	return ArenaRun.info(runs, current_area)


## A room without fights is done (chest opened, puzzle solved, lever found).
func arena_mark_done() -> void:
	if in_arena():
		ArenaRun.mark_done(runs, current_area)
		save_game()


## Called when the current room is done: floor and arena rewards (once per
## run). Returns a reward report for the panel ({} if nothing new).
func arena_room_finished() -> Dictionary:
	if not in_arena():
		return {}
	var done_before := int(flags.get("run_done_" + current_area, 0))
	var rep := ArenaRun.finish_room(runs, current_area, character, flags)
	if int(flags.get("run_done_" + current_area, 0)) > done_before:
		_record_clear(current_area)
	if not rep.is_empty():
		if int(rep.get("levels_gained", 0)) > 0:
			_after_xp(int(rep["levels_gained"]))
		save_game()
		stats_changed.emit()
		inventory_changed.emit()
		quests_changed.emit()
	return rep


## Through the gate to the next room (the scene is rebuilt for it).
func arena_advance() -> void:
	if not in_arena() or _changing_location or not ArenaRun.advance(runs, current_area):
		return
	_changing_location = true
	spawn_position = null
	player_node = null
	save_game()
	await _fade_out(Color(0.02, 0.02, 0.03), 0.35)
	returning_from_battle = true
	_changing_location = false
	get_tree().change_scene_to_file(AREA_SCENE)


func _place_name(root: String) -> String:
	var a := AreaRegistry.find(root)
	return str(a.display_name) if a != null else root


## A beaten boss: "boss_<monster>" stays true for ever (quests, boss chests,
## doors), "boss_time_<spawn>" holds when, for its return.
func _record_boss(monster_id: String, spawn_id: String) -> void:
	var m: Resource = preload("res://scripts/data/monster_registry.gd").find(monster_id)
	if m == null or not m.is_boss:
		return
	flags["boss_" + monster_id] = true
	flags["boss_count_" + monster_id] = int(flags.get("boss_count_" + monster_id, 0)) + 1
	if spawn_id != "" and spawn_id != "test":
		flags["boss_time_" + spawn_id] = Time.get_unix_time_from_system()


func _stat_snapshot() -> Dictionary:
	var snapshot: Dictionary = character.get_total_stats()
	snapshot["level"] = character.level
	return snapshot


## Fades the whole screen to a colour (used for scene transitions).
func _fade_out(color: Color, duration: float) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	var rect := ColorRect.new()
	rect.color = Color(color, 0.0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(rect)
	get_tree().root.add_child(layer)
	var tween := layer.create_tween()
	tween.tween_property(rect, "color:a", 1.0, duration)
	await tween.finished
	# The layer lives on the root: remove it once the next scene is showing
	# (that scene fades itself in with fade_in()).
	get_tree().create_timer(0.1).timeout.connect(layer.queue_free)


## Fades the screen in from black (called by a scene after a transition).
func fade_in(duration: float = 0.45) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 99
	var rect := ColorRect.new()
	rect.color = Color(0.02, 0.02, 0.03, 1.0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	get_tree().current_scene.add_child(layer)
	var tween := layer.create_tween()
	tween.tween_property(rect, "color:a", 0.0, duration).set_delay(0.05)
	tween.tween_callback(layer.queue_free)


## The player did something the tutorial waits for (tutorial_state.gd EVENTS).
func note_tutorial(event: String) -> void:
	TutorialState.record_event(flags, event)
	Events.tutorial_event.emit(event)


func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value


func get_flag(flag: String, default: Variant = false) -> Variant:
	return flags.get(flag, default)
