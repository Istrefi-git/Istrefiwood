extends RefCounted
## The shops of Frostheim (opened from a villager whose npc.gd shop_id is
## one of these ids) and the rules for buying and selling.
##
## Per shop:
##   title, greeting   shown at the top of the shop window
##   slots, levels     tier gear (gear_catalog.gd) of these slots and levels
##                     for every class that has the slot
##   items             other wares by item id (potions ...)
##   rest              price of a room for the night (inn): full health/mana
## Ordinary shops never sell gear above MAX_GEAR_LEVEL, and never sell
## named, set or rare gear (those come from bosses, chests and quests).

const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const GearCatalog := preload("res://scripts/data/gear_catalog.gd")

const MAX_GEAR_LEVEL := 40
## Selling gives this share of the item's value.
const SELL_SHARE := 0.25

const SHOPS := {
	"frostheim_vapen": {"title": "Ulfs våpen", "greeting": "Storsverd, staver, buer og hellige klinger.",
		"slots": ["vapen"], "levels": [20, 25, 30, 35, 40]},
	"frostheim_rustning": {"title": "Jernskjoldet", "greeting": "Rustninger for tunge og lette skuldre.",
		"slots": ["hjelm", "brystpanser", "bukser", "stovler", "hansker"], "levels": [20, 25, 30, 35, 40]},
	"frostheim_smed": {"title": "Brages smie", "greeting": "Skjold, ringer og amuletter. Og jeg kjøper malm.",
		"slots": ["skjold", "tilbehor"], "levels": [20, 25, 30, 35, 40]},
	"frostheim_alkymist": {"title": "Solveigs urter", "greeting": "Drikker for kropp og sinn.",
		"items": ["helsedrikk", "manadrikk"]},
	"frostheim_vertshus": {"title": "Den frosne hjort", "greeting": "Mat, drikke og en varm seng.",
		"items": ["helsedrikk"], "rest": 30},
}


static func exists(shop_id: String) -> bool:
	return SHOPS.has(shop_id)


static func info(shop_id: String) -> Dictionary:
	return SHOPS.get(shop_id, {})


## Item ids for sale, gear sorted by level then class.
static func wares(shop_id: String) -> Array[String]:
	var shop := info(shop_id)
	var out: Array[String] = []
	for id: Variant in shop.get("items", []):
		if ItemRegistry.exists(str(id)):
			out.append(str(id))
	for level: Variant in shop.get("levels", []):
		if int(level) > MAX_GEAR_LEVEL:
			continue
		for class_id: String in GearCatalog.CLASS_GEAR:
			for slot: Variant in shop.get("slots", []):
				var id := "%s_%s_%d" % [class_id, slot, int(level)]
				var item: RefCounted = ItemRegistry.find(id)
				if item != null and not item.no_drop and item.level_required <= MAX_GEAR_LEVEL:
					out.append(id)
	return out


static func price(item: RefCounted) -> int:
	return maxi(1, int(item.value))


static func sell_price(item: RefCounted) -> int:
	if item == null or item.is_quest_item() or item.value <= 0:
		return 0
	return maxi(1, roundi(item.value * SELL_SHARE))


## Why this cannot be bought now ("" = it can).
static func buy_block_reason(character: RefCounted, item_id: String) -> String:
	var item: RefCounted = ItemRegistry.find(item_id)
	if item == null:
		return "Det finnes ikke."
	if character.gold < price(item):
		return "Du har ikke nok gull."
	if item_id == character.HEALTH_POTION_ID and character.potions >= character.MAX_POTIONS:
		return "Du kan ikke bære flere helsedrikker."
	if character.inventory.space_for(item_id) <= 0:
		return "Sekken er full."
	return ""


## Buys one. Returns "" or the reason it failed. Saves at once, so the
## purchase can never be undone or doubled by loading.
static func buy(character: RefCounted, item_id: String) -> String:
	var reason := buy_block_reason(character, item_id)
	if reason != "":
		return reason
	var item: RefCounted = ItemRegistry.find(item_id)
	if character.inventory.add(item_id, 1) != 1:
		return "Sekken er full."
	character.add_gold(-price(item))
	return ""


## Sells one from the bag slot `index`. Returns the gold earned (0 = not sold).
static func sell(character: RefCounted, index: int) -> int:
	var item: RefCounted = character.inventory.item_at(index)
	var gold := sell_price(item)
	if gold <= 0:
		return 0
	if character.inventory.remove_at(index, 1) != 1:
		return 0
	character.add_gold(gold)
	return gold


## A room at the inn: full health and mana. Returns "" or why not.
static func rest(character: RefCounted, shop_id: String) -> String:
	var cost := int(info(shop_id).get("rest", 0))
	if cost <= 0:
		return "Her er det ingen senger."
	if character.health >= character.get_max_health() and character.mana >= character.get_max_mana():
		return "Du er allerede uthvilt."
	if character.gold < cost:
		return "Du har ikke nok gull."
	character.add_gold(-cost)
	character.set_health(character.get_max_health())
	character.set_mana(character.get_max_mana())
	return ""
