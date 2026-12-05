extends RefCounted
## Read access to the quest definitions in quest_catalog.gd.

const QuestCatalog := preload("res://scripts/data/quest_catalog.gd")


static func find(quest_id: String) -> Dictionary:
	return QuestCatalog.QUESTS.get(quest_id, {})


static func exists(quest_id: String) -> bool:
	return QuestCatalog.QUESTS.has(quest_id)


## All quest ids in catalog order.
static func all_ids() -> Array:
	return QuestCatalog.QUESTS.keys()


static func turn_in_npc(quest: Dictionary) -> String:
	return str(quest.get("turn_in", quest.get("giver", "")))


## Ids of the quests this NPC gives or takes back.
static func quests_for_npc(npc_id: String) -> Array:
	var out: Array = []
	for id: String in all_ids():
		var q := find(id)
		if str(q.get("giver", "")) == npc_id or turn_in_npc(q) == npc_id:
			out.append(id)
	return out


static func npc_name(npc_id: String) -> String:
	return str(QuestCatalog.NPC_NAMES.get(npc_id, npc_id))
