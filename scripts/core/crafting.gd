extends RefCounted
## Crafting and upgrading (phase 7): the checks and the trades themselves.
## The windows (craft_view.gd, upgrade_view.gd) only call these. Every
## function checks everything first and changes nothing unless all of it
## can be done; the caller saves right after a successful trade, so a trade
## can never be undone or repeated by loading.

const CraftCatalog := preload("res://scripts/data/craft_catalog.gd")
const UpgradeRules := preload("res://scripts/data/upgrade_rules.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")


# -----------------------------------------------------------------------------
# Crafting
# -----------------------------------------------------------------------------

## The materials of a recipe with what the hero has:
## [{"id", "need", "have"}, ...] in the recipe's order.
static func material_status(character: RefCounted, materials: Dictionary) -> Array:
	var out: Array = []
	for id: String in materials:
		out.append({"id": id, "need": int(materials[id]), "have": character.inventory.count_of(id)})
	return out


## Why the recipe is not known yet ("" = known).
static func lock_text(character: RefCounted, recipe_id: String) -> String:
	if character.knows_recipe(recipe_id):
		return ""
	var u: Dictionary = CraftCatalog.find(recipe_id).get("unlock", {})
	match str(u.get("type", "")):
		"quest":
			var q: Dictionary = load("res://scripts/data/quest_registry.gd").find(str(u["quest"]))
			return "Lær den: fullfør oppdraget «%s»." % str(q.get("title", u["quest"]))
		"boss":
			var m: Dictionary = load("res://scripts/data/monster_catalog.gd").find(str(u["monster"]))
			var who := str(m.get("name", "")) if not m.is_empty() else ""
			if who == "":
				var res: Resource = load("res://scripts/data/monster_registry.gd").find(str(u["monster"]))
				who = res.display_name if res != null else str(u["monster"])
			return "Lær den: beseir %s." % who
		"chest":
			return "Lær den: finn oppskriften i en kiste."
		"shop":
			var shop: Dictionary = load("res://scripts/data/shop_catalog.gd").info(str(u.get("shop", "")))
			if u.has("book"):
				return "Lær den: kjøp «%s» hos %s." % [str(CraftCatalog.BOOKS[u["book"]]["name"]), str(shop.get("title", "en butikk"))]
			return "Lær den: kjøp oppskriften hos %s." % str(shop.get("title", "en butikk"))
	return "Du kan ikke denne oppskriften ennå."


## Why this cannot be crafted right now ("" = it can). `max_level`: the
## highest recipe level the station's master can make.
static func craft_block_reason(character: RefCounted, recipe_id: String, max_level: int = 999) -> String:
	var rec := CraftCatalog.find(recipe_id)
	if rec.is_empty():
		return "Oppskriften finnes ikke."
	if not character.knows_recipe(recipe_id):
		return lock_text(character, recipe_id)
	if int(rec["level"]) > max_level:
		return "Dette er for avansert for denne mesteren. Prøv en smie lenger nord."
	if character.level < int(rec["level"]):
		return "Krever nivå %d (du er nivå %d)." % [int(rec["level"]), character.level]
	var missing: Array[String] = []
	for m: Dictionary in material_status(character, rec["materials"]):
		if int(m["have"]) < int(m["need"]):
			var item: RefCounted = ItemRegistry.find(str(m["id"]))
			missing.append("%d %s" % [int(m["need"]) - int(m["have"]), item.display_name if item != null else m["id"]])
	if not missing.is_empty():
		return "Mangler: " + ", ".join(missing) + "."
	if character.gold < int(rec["gold"]):
		return "Du har ikke nok gull (%d trengs)." % int(rec["gold"])
	if not _fits_after(character, rec):
		return "Sekken er full. Gjør plass først."
	return ""


## Would the result fit in the bag once the materials are taken?
static func _fits_after(character: RefCounted, rec: Dictionary) -> bool:
	var result := str(rec["result"])
	if character.inventory.space_for(result) >= int(rec["count"]):
		return true
	# Using up a whole stack of materials frees a slot.
	var freed := 0
	for id: String in rec["materials"]:
		var need := int(rec["materials"][id])
		var stacks := 0
		var total := 0
		for e: Dictionary in character.inventory.entries:
			if e["id"] == id:
				stacks += 1
				total += int(e["count"])
		if total == need:
			freed += stacks
	var item: RefCounted = ItemRegistry.find(result)
	return freed * item.max_stack + character.inventory.space_for(result) >= int(rec["count"])


## Crafts once. Returns {"ok": bool, "text": message, "item": result id, "count"}.
static func craft(character: RefCounted, recipe_id: String, max_level: int = 999) -> Dictionary:
	var reason := craft_block_reason(character, recipe_id, max_level)
	if reason != "":
		return {"ok": false, "text": reason}
	var rec := CraftCatalog.find(recipe_id)
	if not character.spend_gold(int(rec["gold"])):
		return {"ok": false, "text": "Du har ikke nok gull."}
	for id: String in rec["materials"]:
		character.inventory.remove(id, int(rec["materials"][id]))
	var result := str(rec["result"])
	var count := int(rec["count"])
	var added: int = character.inventory.add(result, count)
	if added < count:
		# Cannot happen after the checks above; never lose what was paid for.
		character.receive_items([[result, count - added]])
	var item: RefCounted = ItemRegistry.find(result)
	var text := "Du laget: %s" % item.display_name if count == 1 else "Du laget: %d x %s" % [count, item.display_name]
	return {"ok": true, "text": text, "item": result, "count": count}


# -----------------------------------------------------------------------------
# Upgrading
# -----------------------------------------------------------------------------

## The piece at `where`: {"bag": index} or {"slot": slot id}. Null if none.
static func item_at(character: RefCounted, where: Dictionary) -> RefCounted:
	if where.has("slot"):
		return character.equipment.item_in(str(where["slot"]))
	return character.inventory.item_at(int(where.get("bag", -1)))


## Why the piece cannot be upgraded now ("" = it can).
static func upgrade_block_reason(character: RefCounted, where: Dictionary) -> String:
	var item := item_at(character, where)
	if item == null:
		return "Velg noe å oppgradere."
	var next := UpgradeRules.next_step(item)
	if not next["ok"]:
		return str(next["reason"])
	var missing: Array[String] = []
	for m: Dictionary in material_status(character, next["materials"]):
		if int(m["have"]) < int(m["need"]):
			var mat: RefCounted = ItemRegistry.find(str(m["id"]))
			missing.append("%d %s" % [int(m["need"]) - int(m["have"]), mat.display_name])
	if not missing.is_empty():
		return "Mangler: " + ", ".join(missing) + "."
	if character.gold < int(next["gold"]):
		return "Du har ikke nok gull (%d trengs)." % int(next["gold"])
	return ""


## Upgrades the piece one step. It always succeeds when allowed: the piece
## stays where it is (bag slot or worn) and becomes "+N".
## Returns {"ok", "text", "item": new id}.
static func upgrade(character: RefCounted, where: Dictionary) -> Dictionary:
	var reason := upgrade_block_reason(character, where)
	if reason != "":
		return {"ok": false, "text": reason}
	var item := item_at(character, where)
	var next := UpgradeRules.next_step(item)
	var new_id := UpgradeRules.id_for(item.plain_id(), int(next["step"]))
	if not ItemRegistry.exists(new_id) or not character.spend_gold(int(next["gold"])):
		return {"ok": false, "text": "Oppgraderingen kunne ikke gjøres."}
	# Materials first, then the piece: if a material came before the piece in
	# the bag, the piece's index moves, so find it again by id afterwards.
	var old_id: String = item.id
	var bag_index := int(where.get("bag", -1))
	for id: String in next["materials"]:
		character.inventory.remove(id, int(next["materials"][id]))
	if where.has("slot"):
		character.equipment.slots[str(where["slot"])] = new_id
	else:
		if bag_index >= character.inventory.entries.size() or str(character.inventory.entries[bag_index]["id"]) != old_id:
			bag_index = -1
			for i in character.inventory.entries.size():
				if str(character.inventory.entries[i]["id"]) == old_id:
					bag_index = i
					break
		character.inventory.entries[bag_index]["id"] = new_id
	character._clamp_to_totals()
	var made: RefCounted = ItemRegistry.find(new_id)
	return {"ok": true, "text": "Oppgradert: %s" % made.display_name, "item": new_id}
