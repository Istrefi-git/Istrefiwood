extends Node3D
## A villager the player can talk to. Villagers can give and take back
## quests (quest_catalog.gd, matched by npc_id); the marker above the head
## follows the quest state:
##   yellow "!"  a new quest is offered
##   grey "?"    a quest from here is in progress
##   green "?"   a quest can be handed in here
##
## Interactable contract (used by the player):
##   * member `interact_radius: float`
##   * method `interact(player: Node3D)`
##   * the node is in the "interactable" group
##   * its click/tap collider carries meta "interactable" pointing back to this node

const QuestRegistry := preload("res://scripts/data/quest_registry.gd")
const ShopCatalog := preload("res://scripts/data/shop_catalog.gd")

const MARKER_Y := 3.15
const COLOR_NEW := Color(1, 0.84, 0.2, 1)
const COLOR_ACTIVE := Color(0.72, 0.72, 0.72, 0.95)
const COLOR_READY := Color(0.4, 1.0, 0.35, 1)

@export var display_name := "Eldste Maren"
## Used for the saved "met_<id>" flag and to find this villager's quests.
@export var npc_id := "maren"
## Look preset of the model (see elder_model.gd PRESETS).
@export var look := "maren"
@export var interact_radius := 2.6
## Shop opened from the conversation (shop_catalog.gd, "" = none).
@export var shop_id := ""
## XP for the very first conversation (only if first_lines are given).
@export var xp_reward := 0
## Said the first time (leave empty for no special first meeting).
@export var first_lines := PackedStringArray([
	"Å, et nytt ansikt i Greenvale! Velkommen, reisende. Veien må ha vært lang.",
	"En {klasse}, ser jeg! Det er lenge siden en slik helt har gått gjennom porten vår.",
	"Jeg er Maren, vokter av Hjertesteinen - krystallen du ser lyse på torget.",
	"I tre hundre år har lyset dens holdt dalen vår grønn, mens landene bak fjellene ble grå.",
	"I det siste har den imidlertid flimret om natten ... og bladene i Everfall-skogen faller uten stans.",
	"Men det er en bekymring for en annen dag. Hvil, utforsk og føl deg hjemme, {navn}.",
])
## Said when there is nothing quest-related to talk about.
@export var repeat_lines := PackedStringArray([
	"Velkommen tilbake, {navn}. Hjertesteinen durer stille i dag. Kan du høre den?",
	"Gamle Brannoc på Den gylne kjelen lager landsbyens beste honningte. Slå gjerne innom.",
])

var _has_talked := false
var _talk_target: Node3D = null
var _rest_yaw := 0.0
var _time := 0.0
## What happens when the current conversation closes:
## {"type": "first" | "turn_in" | "offer" | "none", "quest": id}
var _pending: Dictionary = {}
var _choice := -1

@onready var _visual: Node3D = $Visual # elder_model.gd (human character model)
@onready var _marker: Label3D = $QuestMarker
@onready var _name_label: Label3D = $NameLabel
@onready var _body: StaticBody3D = $Body


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("npc")
	_body.set_meta("interactable", self)
	_name_label.text = display_name
	_visual.call("apply_preset", look)
	_rest_yaw = _visual.rotation.y
	Events.dialogue_finished.connect(_on_dialogue_finished)
	Events.dialogue_choice_made.connect(_on_choice_made)
	GameState.quests_changed.connect(update_marker)
	GameState.stats_changed.connect(update_marker)
	_has_talked = first_lines.is_empty() or GameState.get_flag("met_" + npc_id)
	update_marker()


# -----------------------------------------------------------------------------
# Conversation
# -----------------------------------------------------------------------------

func interact(player: Node3D) -> void:
	_talk_target = player
	_choice = -1
	var c: RefCounted = GameState.character
	if not _has_talked:
		# A "talk" objective counts already the first time you meet them.
		var first := PackedStringArray(first_lines)
		if c != null:
			for quest_id: String in GameState.record_talk(npc_id):
				first.append_array(PackedStringArray(QuestRegistry.find(quest_id).get("talk_lines", {}).get(npc_id, [])))
		_say(first, {"type": "first"})
		return
	if c == null:
		_say(repeat_lines, {"type": "none"})
		return

	# 1. A "talk" objective is done by coming here.
	var lines := PackedStringArray()
	for quest_id: String in GameState.record_talk(npc_id):
		var talk: Dictionary = QuestRegistry.find(quest_id).get("talk_lines", {})
		lines.append_array(PackedStringArray(talk.get(npc_id, [])))

	# 2. A quest is ready to be handed in here.
	var ready := _quest_with_status("ready", true)
	if ready != "":
		lines.append_array(PackedStringArray(QuestRegistry.find(ready).get("complete", ["Takk for hjelpen!"])))
		_say(lines, {"type": "turn_in", "quest": ready})
		return

	# 3. A new quest is offered.
	var offer := _quest_with_status("available", false)
	if offer != "":
		lines.append_array(PackedStringArray(QuestRegistry.find(offer).get("offer", [])))
		_say(lines, {"type": "offer", "quest": offer}, PackedStringArray(["Godta oppdraget", "Ikke nå"]))
		return

	# 4. A quest from here is still going on.
	var active := _quest_with_status("active", false)
	if active == "":
		active = _quest_with_status("active", true)
	if active != "":
		lines.append_array(PackedStringArray(QuestRegistry.find(active).get("progress", [])))
	if lines.is_empty():
		lines = repeat_lines
	if shop_id != "" and ShopCatalog.exists(shop_id):
		_say(lines, {"type": "shop"}, PackedStringArray(["Handle", "Ha det"]))
		return
	_say(lines, {"type": "none"})


func _say(lines: PackedStringArray, pending: Dictionary, choices: PackedStringArray = PackedStringArray()) -> void:
	_pending = pending
	if choices.is_empty():
		Events.dialogue_requested.emit(display_name, _personalise(lines), self)
	else:
		Events.dialogue_choice_requested.emit(display_name, _personalise(lines), choices, self)


## A quest of this villager with the given status. `as_turn_in`: look at
## quests handed in here instead of quests given here.
func _quest_with_status(wanted: String, as_turn_in: bool) -> String:
	var c: RefCounted = GameState.character
	for quest_id: String in QuestRegistry.quests_for_npc(npc_id):
		var q := QuestRegistry.find(quest_id)
		var here := QuestRegistry.turn_in_npc(q) == npc_id if as_turn_in else str(q.get("giver", "")) == npc_id
		if here and c.quest_status(quest_id) == wanted:
			return quest_id
	return ""


## Replaces {navn} and {klasse} with the player's name and class.
func _personalise(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	var player_name := "reisende"
	var class_name_lower := "eventyrer"
	if GameState.character != null:
		player_name = GameState.character.character_name
		class_name_lower = GameState.get_class_data().display_name.to_lower()
	for line in lines:
		out.append(line.replace("{navn}", player_name).replace("{klasse}", class_name_lower))
	return out


func _on_choice_made(source: Node, index: int) -> void:
	if source == self:
		_choice = index


func _on_dialogue_finished(source: Node) -> void:
	if source != self:
		return
	_talk_target = null
	var pending := _pending
	_pending = {}
	match str(pending.get("type", "")):
		"first":
			_has_talked = true
			GameState.set_flag("met_" + npc_id)
			# Phase 9.5: no XP for talking; only a rare story moment gives a little.
			if xp_reward > 0:
				GameState.add_xp(xp_reward)
				Events.notification_requested.emit("+%d XP  -  %s" % [xp_reward, display_name])
		"turn_in":
			var report := GameState.turn_in_quest(str(pending["quest"]))
			if not report.is_empty():
				Events.quest_reward_requested.emit(report)
		"shop":
			if _choice == 0:
				Events.shop_requested.emit(shop_id, display_name)
		"offer":
			var quest_id := str(pending["quest"])
			if _choice == 0 and GameState.accept_quest(quest_id):
				var accept: Array = QuestRegistry.find(quest_id).get("accept", [])
				if not accept.is_empty():
					_say_later(PackedStringArray(accept))
	update_marker()


## Opens a follow-up line once the closing conversation is gone.
func _say_later(lines: PackedStringArray) -> void:
	await get_tree().process_frame
	if not GameState.in_dialogue:
		_say(lines, {"type": "none"})


# -----------------------------------------------------------------------------
# Marker
# -----------------------------------------------------------------------------

## "!", "?" or "" with its colour, from the quests here and the first meeting.
func marker_state() -> String:
	var c: RefCounted = GameState.character
	if c != null:
		if _quest_with_status("ready", true) != "" or _has_talk_objective(c):
			return "ready"
		if _quest_with_status("available", false) != "":
			return "new"
		if _quest_with_status("active", false) != "" or _quest_with_status("active", true) != "":
			return "active"
	if not _has_talked:
		return "new"
	return "met" if not first_lines.is_empty() else ""


## An active quest wants the hero to come and talk here.
func _has_talk_objective(c: RefCounted) -> bool:
	for quest_id: String in c.quests.states.keys():
		if not c.quests.is_active(quest_id):
			continue
		var objectives: Array = QuestRegistry.find(quest_id)["objectives"]
		for i in objectives.size():
			var o: Dictionary = objectives[i]
			if o["type"] == "talk" and str(o["npc"]) == npc_id and c.quests.objective_progress(quest_id, i, c) < 1:
				return true
	return false


func update_marker() -> void:
	if _marker == null:
		return
	var state := marker_state()
	_marker.visible = state != ""
	match state:
		"new":
			_marker.text = "!"
			_marker.modulate = COLOR_NEW
			_marker.font_size = 140
		"active":
			_marker.text = "?"
			_marker.modulate = COLOR_ACTIVE
			_marker.font_size = 120
		"ready":
			_marker.text = "?"
			_marker.modulate = COLOR_READY
			_marker.font_size = 140
		"met":
			_marker.text = "..."
			_marker.modulate = Color(0.85, 0.9, 1.0, 0.8)
			_marker.font_size = 72


func _process(delta: float) -> void:
	_time += delta
	_visual.call("animate", delta, 0.0)
	_marker.position.y = MARKER_Y + sin(_time * 3.0) * 0.08

	# Turn to face the player while talking, then ease back to the resting pose.
	var desired_yaw := _rest_yaw
	if _talk_target and GameState.in_dialogue:
		var to_player := _talk_target.global_position - global_position
		desired_yaw = atan2(to_player.x, to_player.z) - rotation.y
	_visual.rotation.y = lerp_angle(_visual.rotation.y, desired_yaw, 1.0 - exp(-6.0 * delta))
