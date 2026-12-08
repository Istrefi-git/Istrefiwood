extends Node3D
## Scene for every place behind an entrance circle (GameState.current_area):
## houses, dungeons, towns and the wilds. Builds the place from its AreaData
## with the builder for its theme, then adds the exit, the entrances to the
## places inside it, villagers, battle circles, items, chests and signs, and
## connects player, camera and HUD like main.gd does for Greenvale.

const AreaRegistry := preload("res://scripts/data/area_registry.gd")
const AreaEntrance := preload("res://scripts/world/area_entrance.gd")
const EncounterCircle := preload("res://scripts/world/encounter_circle.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")
const WorldPickup := preload("res://scripts/world/world_pickup.gd")
const PropFactory := preload("res://scripts/world/prop_factory.gd")
const NpcScene := preload("res://scenes/npc/npc.tscn")

## Theme -> builder script. Places without a theme use area_builder.gd.
const BUILDERS := {
	"": "res://scripts/world/area_builder.gd",
	"frostheim": "res://scripts/world/region_builder.gd",
	"skyggeskog": "res://scripts/world/wilds_builder.gd",
	"frostfjell": "res://scripts/world/wilds_builder.gd",
	"ruiner": "res://scripts/world/wilds_builder.gd",
	"utmark": "res://scripts/world/wilds_builder.gd",
	"frost_interior": "res://scripts/world/interior_builder.gd",
	"green_interior": "res://scripts/world/interior_builder.gd",
	"gruve": "res://scripts/world/dungeon_builder.gd",
	"tempel": "res://scripts/world/dungeon_builder.gd",
	"isgrotte": "res://scripts/world/dungeon_builder.gd",
	"leir": "res://scripts/world/dungeon_builder.gd",
	"hule": "res://scripts/world/dungeon_builder.gd",
	"skyggehule": "res://scripts/world/dungeon_builder.gd",
	"ruin": "res://scripts/world/dungeon_builder.gd",
	"rotkammer": "res://scripts/world/dungeon_builder.gd",
	"arena": "res://scripts/world/dungeon_builder.gd",
	# Phase 10: Askelandet
	"glodhavn": "res://scripts/world/region_builder.gd",
	"aske": "res://scripts/world/wilds_builder.gd",
	"ildfjell": "res://scripts/world/wilds_builder.gd",
	"lavagrotte": "res://scripts/world/dungeon_builder.gd",
	"obsidian": "res://scripts/world/dungeon_builder.gd",
}
const CHEST_SCRIPT := "res://scripts/world/chest.gd"

@onready var _player: CharacterBody3D = $Player
@onready var _camera: Camera3D = $IsoCamera


func _ready() -> void:
	if not GameState.has_character() and not GameState.load_saved_game():
		GameState.start_new_character("Testhelt", "kriger")
	var area: Resource = AreaRegistry.find(GameState.current_area)
	if area == null:
		# Nothing to show here: back to the village.
		GameState.current_area = ""
		get_tree().change_scene_to_file.call_deferred(GameState.WORLD_SCENE)
		return

	var builder := Node3D.new()
	builder.name = "Area"
	builder.set_script(load(BUILDERS.get(str(area.theme), BUILDERS[""])))
	add_child(builder)
	move_child(builder, 0)
	builder.call("build", area)

	var exit := Node3D.new()
	exit.set_script(AreaEntrance)
	exit.name = "Exit"
	exit.call("setup", area, true)
	_put(exit, area.exit_position)

	for child: Resource in AreaRegistry.children_of(str(area.id)):
		var entrance := Node3D.new()
		entrance.set_script(AreaEntrance)
		entrance.name = "Entrance_" + str(child.id)
		entrance.call("setup", child, false)
		_put(entrance, child.entrance_position)

	# Arenas show one room at a time (arena_room.gd places its fights).
	var arena_room: Node3D = null
	if area.layout.get("arena") is Dictionary:
		arena_room = Node3D.new()
		arena_room.name = "ArenaRoom"
		arena_room.set_script(load("res://scripts/world/arena_room.gd"))
		arena_room.call("setup", area, builder)
		add_child(arena_room)
	for e: Dictionary in ([] if arena_room != null else area.encounters):
		var monster: Resource = MonsterRegistry.find(str(e["monster"]))
		if monster == null:
			push_warning("Ukjent monster i %s: %s" % [area.id, e["monster"]])
			continue
		var circle := Node3D.new()
		circle.set_script(EncounterCircle)
		circle.name = "Encounter_" + str(e["id"])
		circle.call("setup", monster, int(e["level"]), str(e["id"]), str(area.arena), e.get("group", []), bool(e.get("elite", false)))
		_put(circle, e["position"])

	for pk: Dictionary in area.pickups:
		var pickup := Node3D.new()
		pickup.set_script(WorldPickup)
		pickup.name = "Pickup_" + str(pk.get("id", ""))
		pickup.call("setup", pk)
		_put(pickup, pk["position"])

	for n: Dictionary in area.npcs:
		_add_npc(n)

	if ResourceLoader.exists(CHEST_SCRIPT):
		for c: Dictionary in area.chests:
			var chest := Node3D.new()
			chest.set_script(load(CHEST_SCRIPT))
			chest.name = "Chest_" + str(c.get("id", ""))
			chest.call("setup", c)
			_put(chest, c["position"], float(c.get("rot", 0.0)))

	if builder.has_method("register_hidden"):
		for n in get_children():
			if n is Node3D and n != builder and n != _player and n != _camera:
				builder.call("register_hidden", n)

	var spawn: Vector3 = builder.call("get_player_spawn")
	if GameState.spawn_position is Vector3:
		spawn = GameState.spawn_position
	_player.global_position = spawn
	_player.camera = _camera
	_camera.target = _player
	_camera.call("set_base_distance", float(area.camera_distance))

	if GameState.returning_from_battle:
		GameState.returning_from_battle = false
		GameState.fade_in(0.5)
	_boss_intro(area)


## A boss room introduces its boss when the hero walks in while it is there
## (layout "intro", combat_area_catalog.gd). Shown through the normal
## dialogue box. Not after a battle (the hero is already inside).
func _boss_intro(area: Resource) -> void:
	var intro: Dictionary = area.layout.get("intro", {})
	if intro.is_empty() or GameState.spawn_position is Vector3:
		return
	var monster_id := ""
	for e: Dictionary in area.encounters:
		if str(e["id"]) == str(intro.get("encounter", "")):
			monster_id = str(e["monster"])
	var monster: Resource = MonsterRegistry.find(monster_id)
	if monster == null or not GameState.is_spawn_available(str(intro["encounter"]), monster.respawn_seconds):
		return
	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree() or GameState.in_dialogue:
		return
	Events.dialogue_requested.emit(str(intro.get("speaker", monster.display_name)), PackedStringArray(intro.get("lines", [])), self)


func _put(node: Node3D, p: Vector2, rot_deg: float = 0.0) -> void:
	node.position = Vector3(p.x, 0, p.y)
	node.rotation_degrees.y = rot_deg
	add_child(node)


## A villager from the place's data (quests are found by npc_id).
func _add_npc(n: Dictionary) -> void:
	var npc: Node3D = NpcScene.instantiate()
	npc.name = "NPC_" + str(n.get("id", ""))
	npc.set("display_name", str(n.get("name", "Reisende")))
	npc.set("npc_id", str(n.get("id", "")))
	npc.set("look", str(n.get("look", "bonde")))
	# Phase 9.5: talking gives no XP (only a rare story moment, "story_xp").
	npc.set("xp_reward", int(n.get("story_xp", 0)))
	npc.set("first_lines", PackedStringArray(n.get("first", [])))
	npc.set("repeat_lines", PackedStringArray(n.get("lines", ["Hei, reisende."])))
	if n.has("shop"):
		npc.set("shop_id", str(n["shop"]))
	_put(npc, n["position"], float(n.get("rot", 0.0)))
