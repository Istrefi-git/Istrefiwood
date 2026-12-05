extends Node
## Session state (autoload "GameState"): the active character, story flags,
## saving/loading and whether a conversation is active.

const InputSetup := preload("res://scripts/core/input_setup.gd")
const CharacterData := preload("res://scripts/core/character_data.gd")
const ClassRegistry := preload("res://scripts/data/class_registry.gd")
const SaveSystem := preload("res://scripts/core/save_system.gd")

const AUTOSAVE_INTERVAL := 20.0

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

var _autosave_timer := 0.0


func _ready() -> void:
	InputSetup.register_default_actions()


func _process(delta: float) -> void:
	if character == null or not is_instance_valid(player_node):
		return
	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		save_game()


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


func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value


func get_flag(flag: String, default: Variant = false) -> Variant:
	return flags.get(flag, default)
