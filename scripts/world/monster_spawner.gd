extends Node3D
## Places the monsters of an area (spawn_table.gd) and brings defeated ones
## back after their respawn time.

const WorldMonster := preload("res://scripts/monsters/world_monster.gd")
const MonsterRegistry := preload("res://scripts/data/monster_registry.gd")

@export var spawn_table: Resource

var _alive: Dictionary = {}
var _check_timer := 0.0


func _ready() -> void:
	if spawn_table == null:
		spawn_table = load("res://data/areas/greenvale_monsters.tres")
	_spawn_available()


func _process(delta: float) -> void:
	_check_timer += delta
	if _check_timer >= 1.0:
		_check_timer = 0.0
		_spawn_available()


func _spawn_available() -> void:
	for entry: Dictionary in spawn_table.spawns:
		var id := str(entry["id"])
		if _alive.has(id) and is_instance_valid(_alive[id]):
			continue
		var monster := MonsterRegistry.find(str(entry["monster"]))
		if monster == null:
			push_warning("Ukjent monster: %s" % entry["monster"])
			continue
		if not GameState.is_spawn_available(id, monster.respawn_seconds):
			continue
		var node := Node3D.new()
		node.set_script(WorldMonster)
		node.call("setup", monster, int(entry["level"]), id)
		var p: Vector2 = entry["position"]
		node.position = Vector3(p.x, 0, p.y)
		add_child(node)
		_alive[id] = node
