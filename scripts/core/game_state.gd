extends Node
## Session state for the player character (autoload "GameState").
## Holds the stats shown in the HUD and whether a conversation is active.

const InputSetup := preload("res://scripts/core/input_setup.gd")

signal stats_changed

var player_name: String = "Rowan"
var player_title: String = "Wandering Adventurer"
var level: int = 1
var max_health: int = 100
var health: int = 100
var xp: int = 0
var xp_to_next_level: int = 100

## True while a dialogue window is open. Movement is locked during dialogue.
var in_dialogue: bool = false


func _ready() -> void:
	InputSetup.register_default_actions()


func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_to_next_level:
		xp -= xp_to_next_level
		level += 1
		xp_to_next_level = int(round(xp_to_next_level * 1.5))
		max_health += 10
		health = max_health
		Events.notification_requested.emit("Level up! You reached level %d" % level)
	stats_changed.emit()


func set_health(value: int) -> void:
	health = clampi(value, 0, max_health)
	stats_changed.emit()
