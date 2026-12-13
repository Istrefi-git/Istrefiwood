extends RefCounted
## Every shop in the game (opened from a villager whose npc.gd shop_id is
## one of these ids) and the rules for buying and selling. One shop window
## (shop_panel.gd) serves them all; only the data below differs.
##
## Per shop:
##   title, greeting   shown at the top of the shop window
##   slots, levels     tier gear (gear_catalog.gd) of these slots and levels
##                     for every class that has the slot. Tier gear shows up
##                     TIER_UNLOCK_GAP levels before it can be worn.
##   items             other wares by item id; [id, level] = shown from that
##                     hero level ("Låses opp på nivå X" before that)
##   rest              price of a room for the night (inn): full health/mana
##   station           "smed" (craft + upgrade) or "alkymist" (brew): adds
##                     the crafting tabs to the window (phase 7)
##   craft_max         the highest recipe level this master can make
## Ordinary shops never sell gear above MAX_GEAR_LEVEL, and never sell
## named, set or rare gear (those come from bosses, chests and quests).
## Greenvale (the first town) sells nothing above level 15.

const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const GearCatalog := preload("res://scripts/data/gear_catalog.gd")

## Phase 10: Askelandet's shops sell up to level 70.
const MAX_GEAR_LEVEL := 70
## Selling gives this share of the item's value.
const SELL_SHARE := 0.25

## Tier gear is listed (locked) this many levels before its level.
const TIER_UNLOCK_GAP := 4

const SHOPS := {
	# --- Greenvale (fase 7) ---
	"greenvale_vapen": {"title": "Torsteins våpen", "greeting": "Sverd, økser, staver og buer. Alt du trenger for skogen.",
		"items": ["goblinkloyver", "vaktsverd", "eikekvist", "askebue",
			["jernstorsverd", 3], ["velsignet_langsverd", 3], ["glodestav", 3], ["seigtrebue", 3]],
		"slots": ["vapen"], "levels": [10, 15]},
	"greenvale_rustning": {"title": "Ragnas rustninger", "greeting": "Hjelmer, brynjer og skjold. Sydd og smidd her i dalen.",
		"items": ["laerhette", "jernhjelm", "laerlingkappe", "lappebukser", "vandrerstovler", "arbeidshansker", "treskjold",
			["goblinbrynje", 2], ["stjernehette", 3], ["ulvehodehjelm", 3], ["ulveskinnsvest", 3], ["jernbrynje", 3],
			["staalbenskinner", 3], ["jegerbukser", 3], ["runebukser", 3], ["jernstovler", 3], ["bueskytterhansker", 3],
			["silkehansker", 3], ["tarnskjold", 3], ["staalhjelm", 4], ["staalhansker", 4], ["laersekk", 8]],
		"slots": ["hjelm", "brystpanser", "bukser", "stovler", "hansker", "skjold"], "levels": [10, 15]},
	"greenvale_alkymist": {"title": "Livs urtebod", "greeting": "Drikker og eliksirer, brygget av urtene i hagen min.",
		"items": ["helsedrikk", "manadrikk", ["styrkeeliksir", 5], ["jerneliksir", 5], ["vindeliksir", 5],
			["helsedrikk_stor", 10], ["manadrikk_stor", 10], ["helsedrikk_overlegen", 25], ["manadrikk_overlegen", 25]],
		"station": "alkymist", "craft_max": 20},
	"greenvale_smed": {"title": "Halvards smie", "greeting": "Jeg smir det du trenger, og gjør det du har sterkere.",
		"items": ["jernmalm", "treverk", "laer", ["oppskrift_smi_ulvebanerens_storsverd", 12]],
		"station": "smed", "craft_max": 25},
	# --- Frostheim ---
	"frostheim_vapen": {"title": "Ulfs våpen", "greeting": "Storsverd, staver, buer og hellige klinger.",
		"slots": ["vapen"], "levels": [20, 25, 30, 35, 40]},
	"frostheim_rustning": {"title": "Jernskjoldet", "greeting": "Rustninger for tunge og lette skuldre.",
		"items": [["laersekk", 8], ["reisesekk", 22]],
		"slots": ["hjelm", "brystpanser", "bukser", "stovler", "hansker", "skjold"], "levels": [20, 25, 30, 35, 40]},
	"frostheim_smed": {"title": "Brages smie", "greeting": "Skjold, ringer og amuletter. Jeg smir og oppgraderer også.",
		"items": ["jernmalm", "treverk", "laer", "forsterket_stal", ["oppskrift_brages_smiebok", 30]],
		"slots": ["skjold", "tilbehor", "ring"], "levels": [20, 25, 30, 35, 40], "station": "smed", "craft_max": 99},
	"frostheim_alkymist": {"title": "Solveigs urter", "greeting": "Drikker for kropp og sinn, og eliksirer for de modige.",
		"items": ["helsedrikk", "manadrikk", "helsedrikk_stor", "manadrikk_stor", "styrkeeliksir", "jerneliksir",
			"vindeliksir", ["helsedrikk_overlegen", 25], ["manadrikk_overlegen", 25], ["oppskrift_solveigs_eliksirbok", 20]],
		"station": "alkymist", "craft_max": 99},
	"frostheim_vertshus": {"title": "Den frosne hjort", "greeting": "Mat, drikke og en varm seng.",
		"items": ["helsedrikk"], "rest": 30},
	# --- Glødhavn (phase 10: Askelandet, level 45-70) ---
	"glodhavn_vapen": {"title": "Glohammeren", "greeting": "Våpen herdet i lava. Jeg smir og oppgraderer også.",
		"items": ["jernmalm", "forsterket_stal", "laer"],
		"slots": ["vapen"], "levels": [45, 50, 55, 60, 65, 70], "station": "smed", "craft_max": 99},
	"glodhavn_rustning": {"title": "Askeskjoldet", "greeting": "Rustninger som tåler ild og trolldom, og sekker for byttet ditt.",
		"items": [["reisesekk", 22], ["eventyrersekk", 42], ["mestersekk", 50]],
		"slots": ["hjelm", "brystpanser", "bukser", "stovler", "hansker", "skjold", "tilbehor", "ring"], "levels": [45, 50, 55, 60, 65, 70]},
	"glodhavn_alkymist": {"title": "Svovelkjelen", "greeting": "Drikker mot gift, brann og død.",
		"items": ["helsedrikk_stor", "manadrikk_stor", "helsedrikk_overlegen", "manadrikk_overlegen", "styrkeeliksir", "jerneliksir", "vindeliksir",
			["heltens_eliksir", 30]],
		"station": "alkymist", "craft_max": 99},
	"glodhavn_vertshus": {"title": "Den glødende gryte", "greeting": "Krydret stuing og en seng som ikke er full av aske.",
		"items": ["helsedrikk", "helsedrikk_stor"], "rest": 60},
}


static func exists(shop_id: String) -> bool:
	return SHOPS.has(shop_id)


static func info(shop_id: String) -> Dictionary:
	return SHOPS.get(shop_id, {})


## Item ids for sale, gear sorted by level then class.
static func wares(shop_id: String) -> Array[String]:
	var shop := info(shop_id)
	var out: Array[String] = []
	for entry: Variant in shop.get("items", []):
		var id := str(entry[0]) if typeof(entry) == TYPE_ARRAY else str(entry)
		if ItemRegistry.exists(id):
			out.append(id)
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


## The hero level a ware is offered from (1 = always).
static func unlock_level(shop_id: String, item_id: String) -> int:
	for entry: Variant in info(shop_id).get("items", []):
		if typeof(entry) == TYPE_ARRAY and str(entry[0]) == item_id:
			return int(entry[1])
		if str(entry) == item_id:
			return 1
	var item: RefCounted = ItemRegistry.find(item_id)
	if item != null and item.is_equipment():
		return maxi(1, item.level_required - TIER_UNLOCK_GAP)
	return 1


static func station(shop_id: String) -> String:
	return str(info(shop_id).get("station", ""))


static func craft_max(shop_id: String) -> int:
	return int(info(shop_id).get("craft_max", 99))


## Weapons and armour can also be bought with gold coins, at a steep price
## (about 8 coins at level 20, 26 at level 45, 48 at level 70).
const GOLD_GEAR_POWER := 1.4
const GOLD_GEAR_DIVISOR := 8.0


## The price in gold coins: fixed for exclusive wares, a formula for gear
## in the shops, 0 = cannot be bought with gold.
static func coin_price(item: RefCounted) -> int:
	if item.gold_price > 0:
		return item.gold_price
	if item.is_equipment():
		return maxi(3, ceili(pow(float(item.level_required), GOLD_GEAR_POWER) / GOLD_GEAR_DIVISOR))
	return 0


## The price in silver, or in gold coins when `with_gold` (or an exclusive ware).
static func price(item: RefCounted, with_gold: bool = false) -> int:
	if with_gold or item.gold_price > 0:
		return coin_price(item)
	return maxi(1, int(item.value))


## True when the ware is paid for with gold coins.
static func costs_gold(item: RefCounted, with_gold: bool = false) -> bool:
	return item != null and (with_gold or item.gold_price > 0)


static func can_afford(character: RefCounted, item: RefCounted, with_gold: bool = false) -> bool:
	if costs_gold(item, with_gold):
		return character.gold_coins >= price(item, with_gold)
	return character.gold >= price(item)


static func sell_price(item: RefCounted) -> int:
	if item == null or item.is_quest_item() or item.value <= 0 or item.gold_price > 0:
		return 0
	return maxi(1, roundi(item.value * SELL_SHARE))


## Why this cannot be bought now ("" = it can). `shop_id` adds the shop's
## level lock.
static func buy_block_reason(character: RefCounted, item_id: String, shop_id: String = "", with_gold: bool = false) -> String:
	var item: RefCounted = ItemRegistry.find(item_id)
	if item == null:
		return "Det finnes ikke."
	if shop_id != "" and character.level < unlock_level(shop_id, item_id):
		return "Låses opp på nivå %d." % unlock_level(shop_id, item_id)
	if item.category == "oppskrift" and character.knows_all_taught(item.recipe):
		return "Du kan allerede denne oppskriften."
	if with_gold and coin_price(item) <= 0:
		return "Dette kan bare kjøpes med sølv."
	if not can_afford(character, item, with_gold):
		return "Du har ikke nok gullmynter." if costs_gold(item, with_gold) else "Du har ikke nok sølv."
	if item_id == character.HEALTH_POTION_ID and character.potions >= character.MAX_POTIONS:
		return "Du kan ikke bære flere helsedrikker."
	if character.inventory.space_for(item_id) <= 0:
		return "Sekken er full."
	return ""


## Buys one. Returns "" or the reason it failed. Saves at once, so the
## purchase can never be undone or doubled by loading.
static func buy(character: RefCounted, item_id: String, shop_id: String = "", with_gold: bool = false) -> String:
	var reason := buy_block_reason(character, item_id, shop_id, with_gold)
	if reason != "":
		return reason
	var item: RefCounted = ItemRegistry.find(item_id)
	# Pay first (it can only fail if the gold is short, checked above), then
	# deliver; if the bag refuses after all, the gold goes straight back.
	var coins := costs_gold(item, with_gold)
	var cost := price(item, with_gold)
	var paid: bool = character.spend_gold_coins(cost) if coins else character.spend_gold(cost)
	if not paid:
		return "Du har ikke nok gullmynter." if coins else "Du har ikke nok sølv."
	if character.inventory.add(item_id, 1) != 1:
		if coins:
			character.add_gold_coins(cost)
		else:
			character.add_gold(cost)
		return "Sekken er full."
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
	if not character.spend_gold(cost):
		return "Du har ikke nok sølv."
	character.set_health(character.get_max_health())
	character.set_mana(character.get_max_mana())
	return ""
