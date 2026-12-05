extends Node
## Session state (autoload "GameState"): the active character, story flags,
## saving/loading and whether a conversation is active.

const InputSetup := preload("res://scripts/core/input_setup.gd")
const CharacterData := preload("res://scripts/core/character_data.gd")
const ClassRegistry := preload("res://scripts/data/class_registry.gd")
const SaveSystem := preload("res://scripts/core/save_system.gd")

const AUTOSAVE_INTERVAL := 20.0
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const WORLD_SCENE := "res://scenes/main.tscn"
## Health and mana slowly return while exploring (share of max per second).
const REGEN_PER_SECOND := 0.01
## Monsters leave the player alone this long after a battle (milliseconds).
const BATTLE_GRACE_MSEC := 5000

signal stats_changed
signal character_changed
signal game_saved

## The active character (CharacterData), or null before one is created/loaded.
var character: RefCounted = null
## Story/world flags, e.g. {"met_maren": true}.
var flags: Dictionary = {}
## Where the player should appear when Greenvale loads (null = default spawn).
var spawn_position: Variant = null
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
		_regenerate()


## Restores a little health and mana per second outside battle.
func _regenerate() -> void:
	var c: RefCounted = character
	if c.health >= c.max_health and c.mana >= c.max_mana:
		return
	c.set_health(c.health + maxi(1, roundi(c.max_health * REGEN_PER_SECOND)))
	c.set_mana(c.mana + maxi(1, roundi(c.max_mana * REGEN_PER_SECOND)))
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
	var cls := ClassRegistry.find_or_default(class_id)
	var data := CharacterData.new()
	data.setup_new(character_name, cls)
	character = data
	flags = {}
	spawn_position = null
	in_dialogue = false
	SaveSystem.backup_current_save()
	save_game()
	character_changed.emit()
	stats_changed.emit()


## Loads the saved character. Returns false if there is no valid save.
func load_saved_game() -> bool:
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
	in_dialogue = false
	character_changed.emit()
	stats_changed.emit()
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
	if gained > 0:
		Events.notification_requested.emit("Nivå opp! Du nådde nivå %d" % character.level)
	stats_changed.emit()
	save_game()


# -----------------------------------------------------------------------------
# Battles
# -----------------------------------------------------------------------------

## Leaves the world for the battle scene. `return_position` is where the
## player reappears afterwards (unless defeated).
func start_battle(monster_id: String, level: int, spawn_id: String, return_position: Vector3) -> void:
	if in_battle or character == null:
		return
	in_battle = true
	in_dialogue = false
	pending_battle = {"monster_id": monster_id, "level": level, "spawn_id": spawn_id,
		"return_position": return_position}
	spawn_position = return_position
	save_game()
	await _fade_out(Color(0.02, 0.02, 0.03), 0.45)
	get_tree().change_scene_to_file(BATTLE_SCENE)


## Applies the result of a battle to the character and saves.
## outcome: "victory", "defeat" or "fled". Returns a report for the UI:
## {"xp", "levels_gained", "old_stats", "new_stats", "potions_found", "potions_added"}.
func finish_battle(outcome: String, player_health: int, player_mana: int, potions_left: int,
		rewards: Dictionary = {}) -> Dictionary:
	var c: RefCounted = character
	var report := {"xp": 0, "levels_gained": 0, "potions_found": 0, "potions_added": 0,
		"old_stats": _stat_snapshot(), "new_stats": {}}
	c.set_health(player_health)
	c.set_mana(player_mana)
	c.potions = clampi(potions_left, 0, c.MAX_POTIONS)
	match outcome:
		"victory":
			defeated_spawns[str(pending_battle.get("spawn_id", ""))] = Time.get_ticks_msec()
			report["xp"] = int(rewards.get("xp", 0))
			report["potions_found"] = int(rewards.get("potions", 0))
			report["potions_added"] = c.add_potions(report["potions_found"])
			report["levels_gained"] = c.add_xp(report["xp"])
		"defeat":
			# Nothing is lost except the fight: wake up in the village, half restored.
			c.set_health(maxi(1, roundi(c.max_health * 0.5)))
			c.set_mana(maxi(c.mana, roundi(c.max_mana * 0.5)))
			spawn_position = null
	report["new_stats"] = _stat_snapshot()
	monster_grace_until = Time.get_ticks_msec() + BATTLE_GRACE_MSEC
	save_game()
	stats_changed.emit()
	return report


## True right after returning from a battle (the world fades in).
var returning_from_battle := false


func return_to_world() -> void:
	returning_from_battle = true
	in_battle = false
	pending_battle = {}
	await _fade_out(Color(0.02, 0.02, 0.03), 0.35)
	get_tree().change_scene_to_file(WORLD_SCENE)


## True if the monster of this spawn is alive (not defeated recently).
func is_spawn_available(spawn_id: String, respawn_seconds: float) -> bool:
	if not defeated_spawns.has(spawn_id):
		return true
	return Time.get_ticks_msec() - int(defeated_spawns[spawn_id]) >= respawn_seconds * 1000.0


func _stat_snapshot() -> Dictionary:
	var c: RefCounted = character
	return {"level": c.level, "max_health": c.max_health, "max_mana": c.max_mana,
		"attack": c.attack, "defense": c.defense, "speed": c.speed}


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


func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value


func get_flag(flag: String, default: Variant = false) -> Variant:
	return flags.get(flag, default)
