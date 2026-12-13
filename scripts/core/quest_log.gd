extends RefCounted
## The hero's quests: which are active or completed and the progress of
## each objective. Quest definitions live in quest_catalog.gd; this only
## keeps state and applies the rules. Owned and saved by character_data.gd.
##
## Status of a quest (status()):
##   "locked"     not offered yet (level too low or an earlier quest missing)
##   "available"  the giver offers it                 -> yellow "!"
##   "active"     accepted, objectives not done       -> grey "?"
##   "ready"      all objectives done, hand it in     -> green "?"
##   "completed"  handed in (can never be handed in again)

const QuestRegistry := preload("res://scripts/data/quest_registry.gd")

## Quest id -> {"state": "active" | "completed", "progress": [int per objective]}.
var states: Dictionary = {}


func status(quest_id: String, character: RefCounted) -> String:
	var quest := QuestRegistry.find(quest_id)
	if quest.is_empty():
		return "locked"
	if states.has(quest_id):
		if states[quest_id]["state"] == "completed":
			return "completed"
		return "ready" if _objectives_done(quest_id, character) else "active"
	if character.level < int(quest.get("min_level", 1)):
		return "locked"
	for req: String in quest.get("requires", []):
		if status(req, character) != "completed":
			return "locked"
	return "available"


func is_active(quest_id: String) -> bool:
	return states.has(quest_id) and states[quest_id]["state"] == "active"


func is_completed(quest_id: String) -> bool:
	return states.has(quest_id) and states[quest_id]["state"] == "completed"


## Accepts an offered quest. Returns false if it is not available.
func accept(quest_id: String, character: RefCounted) -> bool:
	if status(quest_id, character) != "available":
		return false
	var count: int = QuestRegistry.find(quest_id)["objectives"].size()
	var progress: Array = []
	progress.resize(count)
	progress.fill(0)
	states[quest_id] = {"state": "active", "progress": progress}
	return true


## Progress of one objective (kills and talks are counted; collected items
## are whatever is in the bag right now, up to the amount needed).
func objective_progress(quest_id: String, index: int, character: RefCounted) -> int:
	var quest := QuestRegistry.find(quest_id)
	var objective: Dictionary = quest["objectives"][index]
	var needed := objective_needed(objective)
	if is_completed(quest_id):
		return needed
	if not states.has(quest_id):
		return 0
	if objective["type"] == "collect":
		return mini(needed, character.inventory.count_of(str(objective["item"])))
	return mini(needed, int(states[quest_id]["progress"][index]))


static func objective_needed(objective: Dictionary) -> int:
	return 1 if objective["type"] in ["talk", "visit"] else maxi(1, int(objective.get("count", 1)))


func _objectives_done(quest_id: String, character: RefCounted) -> bool:
	var objectives: Array = QuestRegistry.find(quest_id)["objectives"]
	for i in objectives.size():
		if objective_progress(quest_id, i, character) < objective_needed(objectives[i]):
			return false
	return true


## A monster was beaten. Returns the ids of quests that moved forward.
func record_kill(monster_id: String) -> Array:
	return _count("kill", "monster", monster_id)


## The hero talked to an NPC. Returns the ids of quests that moved forward.
func record_talk(npc_id: String) -> Array:
	return _count("talk", "npc", npc_id)


## The hero entered a place (area id). Returns the quests that moved forward.
func record_visit(area_id: String) -> Array:
	return _count("visit", "area", area_id)


## The hero cleared a whole place (every fight of a dungeon, cave or house
## in one run, or every room of an arena). `area_id` is the place's run root
## (run_state.gd). Returns the quests that moved forward.
func record_clear(area_id: String) -> Array:
	return _count("clear", "area", area_id)


func _count(type: String, key: String, value: String) -> Array:
	var changed: Array = []
	for quest_id: String in states.keys():
		if not is_active(quest_id):
			continue
		var objectives: Array = QuestRegistry.find(quest_id)["objectives"]
		var progress: Array = states[quest_id]["progress"]
		for i in objectives.size():
			var o: Dictionary = objectives[i]
			if o["type"] == type and str(o[key]) == value and int(progress[i]) < objective_needed(o):
				progress[i] = int(progress[i]) + 1
				if not quest_id in changed:
					changed.append(quest_id)
	return changed


## True if an active quest still needs more of this item (used so quest
## items only drop or appear while they are useful).
func needs_item(item_id: String, character: RefCounted) -> bool:
	for quest_id: String in states.keys():
		if not is_active(quest_id):
			continue
		var objectives: Array = QuestRegistry.find(quest_id)["objectives"]
		for i in objectives.size():
			var o: Dictionary = objectives[i]
			if o["type"] == "collect" and str(o["item"]) == item_id \
					and objective_progress(quest_id, i, character) < objective_needed(o):
				return true
	return false


## The rewards of a quest for this character's class:
## {"xp", "gold", "items": [[id, count], ...]}.
static func rewards_for(quest_id: String, class_id: String) -> Dictionary:
	var q: Dictionary = QuestRegistry.find(quest_id)
	var r: Dictionary = q.get("rewards", {})
	var items: Array = []
	for pair: Array in r.get("items", []):
		items.append([str(pair[0]), int(pair[1])])
	var by_class: Dictionary = r.get("class_items", {})
	if by_class.has(class_id):
		items.append([str(by_class[class_id]), 1])
	return {"xp": quest_xp(quest_id), "gold": int(r.get("gold", 0)), "gold_coins": int(r.get("gold_coins", 0)), "items": items}


## Phase 9.5: quest XP follows the quest's level and kind ("tier"), as a
## share of the XP the hero needs for the next level at that level:
##   enkel 0.45, flertrinn 0.7, vanskelig 1.0, kjede (a link of a chain)
##   0.55, kjede_slutt (the end of a chain: the bonus) 1.2, hoved (main
##   story) 1.5. A monster of the same level gives 1/12, so even a simple
##   quest is worth several fights. Quests without a tier keep their fixed XP.
const XP_TIERS := {"enkel": 0.45, "flertrinn": 0.7, "vanskelig": 1.0, "kjede": 0.55,
	"kjede_slutt": 1.2, "hoved": 1.5}
const TIER_NAMES := {"enkel": "Enkelt oppdrag", "flertrinn": "Oppdrag i flere trinn",
	"vanskelig": "Vanskelig oppdrag", "kjede": "Del av en oppdragskjede",
	"kjede_slutt": "Slutten på en oppdragskjede", "hoved": "Hovedoppdrag"}


static func quest_tier(quest_id: String) -> String:
	var q: Dictionary = QuestRegistry.find(quest_id)
	return str(q.get("tier", ""))


static func quest_xp(quest_id: String) -> int:
	var q: Dictionary = QuestRegistry.find(quest_id)
	var tier := quest_tier(quest_id)
	if not XP_TIERS.has(tier):
		return int(q.get("rewards", {}).get("xp", 0))
	var level := maxi(1, int(q.get("level", 1)))
	var need: int = load("res://scripts/core/character_data.gd").xp_required_for_level(level)
	return maxi(10, roundi(need * float(XP_TIERS[tier]) / 5.0) * 5)


## Marks a ready quest as completed and takes the collected items. Returns
## false (and changes nothing) unless the quest is ready, so a quest can
## never be handed in twice. Rewards are given by character_data.gd.
func complete(quest_id: String, character: RefCounted) -> bool:
	if status(quest_id, character) != "ready":
		return false
	for o: Dictionary in QuestRegistry.find(quest_id)["objectives"]:
		if o["type"] == "collect":
			character.inventory.remove(str(o["item"]), objective_needed(o))
	states[quest_id]["state"] = "completed"
	return true


func ids_with_status(wanted: String, character: RefCounted) -> Array:
	var out: Array = []
	for id: String in QuestRegistry.all_ids():
		var s := status(id, character)
		if s == wanted or (wanted == "active" and s == "ready"):
			out.append(id)
	return out


func to_dict() -> Dictionary:
	return states.duplicate(true)


func load_dict(data: Variant) -> void:
	states = {}
	if typeof(data) != TYPE_DICTIONARY:
		return
	for quest_id: String in data.keys():
		var quest := QuestRegistry.find(quest_id)
		var s: Variant = data[quest_id]
		if quest.is_empty() or typeof(s) != TYPE_DICTIONARY:
			continue
		var state := "completed" if str(s.get("state", "")) == "completed" else "active"
		var count: int = quest["objectives"].size()
		var progress: Array = []
		var saved: Variant = s.get("progress", [])
		for i in count:
			var v := 0
			if typeof(saved) == TYPE_ARRAY and i < saved.size():
				v = clampi(int(saved[i]), 0, objective_needed(quest["objectives"][i]))
			progress.append(v)
		states[quest_id] = {"state": state, "progress": progress}
