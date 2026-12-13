extends RefCounted
## One kind of item (weapon, armour, potion, material or quest item).
## Built from the plain dictionaries in item_catalog.gd by item_registry.gd,
## so new items are added there without touching any game code.

const Category := {
	WEAPON = "vapen",
	SHIELD = "skjold",
	HELMET = "hjelm",
	CHEST = "brystpanser",
	LEGS = "bukser",
	BOOTS = "stovler",
	GLOVES = "hansker",
	ACCESSORY = "tilbehor",  # the amulet slot
	RING = "ring",
	HEALTH_POTION = "helsedrikk",
	MANA_POTION = "manadrikk",
	ELIXIR = "eliksir",
	MATERIAL = "materiale",
	RECIPE = "oppskrift",
	UPGRADE = "oppgradering",
	QUEST = "oppdrag",
}

## Category id -> Norwegian name (plural, as shown in the inventory).
const CATEGORY_NAMES := {
	"vapen": "Våpen",
	"skjold": "Skjold",
	"hjelm": "Hjelmer",
	"brystpanser": "Brystpanser",
	"bukser": "Bukser",
	"stovler": "Støvler",
	"hansker": "Hansker",
	"tilbehor": "Amuletter",
	"ring": "Ringer",
	"helsedrikk": "Helsedrikker",
	"manadrikk": "Manadrikker",
	"eliksir": "Eliksirer",
	"materiale": "Materialer",
	"oppskrift": "Oppskrifter",
	"oppgradering": "Oppgraderinger",
	"oppdrag": "Oppdragsgjenstander",
}

## The nine equipment slots, in display order. Slot id = category id.
## "tilbehor" is the amulet slot (kept under its old id for saves); rings have their own slot.
const EQUIP_SLOTS := ["vapen", "skjold", "hjelm", "brystpanser", "bukser", "stovler", "hansker", "tilbehor", "ring"]
const SLOT_NAMES := {
	"vapen": "Våpen",
	"skjold": "Skjold",
	"hjelm": "Hjelm",
	"brystpanser": "Brystpanser",
	"bukser": "Bukser",
	"stovler": "Støvler",
	"hansker": "Hansker",
	"tilbehor": "Amulett",
	"ring": "Ring",
}

## How many of one stackable item fit in one bag slot.
const STACK_LIMIT := 100

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY, MYTHIC }
const RARITY_NAMES := ["Vanlig", "Uvanlig", "Sjelden", "Episk", "Legendarisk", "Mytisk"]
const RARITY_COLORS := [
	Color("b9b4ab"), # grå
	Color("5fd35a"), # grønn
	Color("4a9dff"), # blå
	Color("b36bff"), # lilla
	Color("ff9a2e"), # oransje
	Color("ff4040"), # rød
]

## Stat keys an item can raise, with their Norwegian names.
const STAT_KEYS := ["max_health", "max_mana", "attack", "defense", "speed"]
const STAT_NAMES := {
	"max_health": "Helse",
	"max_mana": "Mana",
	"attack": "Angrep",
	"defense": "Forsvar",
	"speed": "Hastighet",
}

var id := ""
var display_name := ""
var description := ""
var category := ""
var rarity: int = Rarity.COMMON
var level_required := 1
## Class ids that may equip it (empty = every class).
var classes: Array[String] = []
## Short word for what kind of gear it is ("Tung rustning", "Stav" ...).
var gear_type := ""
## Stat key -> bonus added on top of the base stats while equipped.
var bonuses: Dictionary = {}
var max_stack := 1
## Exclusive wares: the price in gold coins (0 = bought with silver).
var gold_price := 0
## Consumables: "heal" or "mana", and the share of max restored.
var use_effect := ""
var use_percent := 0.0
var use_min := 0
## Gold value (for a later shop).
var value := 1
## Drawing used for the icon (item_icon.gd) and its main colour.
var icon := "bag"
var color := Color.WHITE
## Phase 6 gear (gear_catalog.gd): special effects, the set it belongs to,
## and "no_drop" for items that only come from bosses, chests and quests.
var effects: Dictionary = {}
var set_id := ""
var no_drop := false
## Phase 7: elixirs ("buff" = stat key, share and number of battles), recipe
## scrolls (the recipe id they teach) and upgrades at the smith: an upgraded
## piece is its own item "<base id>+N" (see upgrade_rules.gd) with
## `upgrade` = N and `base_id` = the plain item.
var buff := ""
var buff_pct := 0.0
var buff_battles := 0
var recipe := ""
var upgrade := 0
## Phase 10: bag upgrades (use "bag"): which step this bag is (1, 2, 3).
var bag_tier := 0
var base_id := ""

## Effect key -> Norwegian text ("%d" = percent).
const EFFECT_TEXTS := {
	"frost": "+%d %% frostskade",
	"crit": "+%d %% sjanse for kritisk treff",
	"magic": "+%d %% magisk skade",
	"lifesteal": "Leger %d %% av skaden du gjør",
	"defense_pct": "+%d %% forsvar",
	"resist": "-%d %% magisk skade mot deg",
}


static func from_dict(item_id: String, d: Dictionary) -> RefCounted:
	var item: RefCounted = (load("res://scripts/data/item_data.gd") as GDScript).new()
	item.id = item_id
	item.display_name = str(d.get("name", item_id))
	item.description = str(d.get("desc", ""))
	item.category = str(d.get("cat", "materiale"))
	item.rarity = clampi(int(d.get("rarity", 0)), 0, Rarity.MYTHIC)
	item.level_required = maxi(1, int(d.get("level", 1)))
	for c: Variant in d.get("classes", []):
		item.classes.append(str(c))
	item.gear_type = str(d.get("type", ""))
	item.bonuses = (d.get("stats", {}) as Dictionary).duplicate()
	# Everything that stacks at all stacks to STACK_LIMIT (a bag slot holds up to 100).
	item.max_stack = STACK_LIMIT if int(d.get("stack", 1)) > 1 else 1
	item.gold_price = int(d.get("gold_price", 0))
	item.use_effect = str(d.get("use", ""))
	item.use_percent = float(d.get("use_percent", 0.0))
	item.use_min = int(d.get("use_min", 0))
	item.value = int(d.get("value", 1))
	item.icon = str(d.get("icon", "bag"))
	item.color = Color(str(d.get("color", "ffffff")))
	item.effects = (d.get("effects", {}) as Dictionary).duplicate(true)
	item.set_id = str(d.get("set", ""))
	item.no_drop = bool(d.get("no_drop", false))
	item.buff = str(d.get("buff", ""))
	item.bag_tier = int(d.get("bag_tier", 0))
	item.buff_pct = float(d.get("buff_pct", 0.0))
	item.buff_battles = int(d.get("buff_battles", 0))
	item.recipe = str(d.get("recipe", ""))
	item.base_id = item_id
	return item


## The plain item an upgraded piece was made from (itself if not upgraded).
func plain_id() -> String:
	return base_id if base_id != "" else id


func is_equipment() -> bool:
	return category in EQUIP_SLOTS


func is_consumable() -> bool:
	return use_effect != ""


func is_quest_item() -> bool:
	return category == Category.QUEST


func is_stackable() -> bool:
	return max_stack > 1


func rarity_name() -> String:
	return RARITY_NAMES[rarity]


func rarity_color() -> Color:
	return RARITY_COLORS[rarity]


func category_name() -> String:
	if is_equipment():
		return SLOT_NAMES[category]
	return CATEGORY_NAMES.get(category, category)


func bonus(stat: String) -> int:
	return int(bonuses.get(stat, 0))


## "+6 Angrep  +1 Hastighet".
func bonus_text(separator: String = "  ") -> String:
	var parts: Array[String] = []
	for key: String in STAT_KEYS:
		var v := bonus(key)
		if v != 0:
			parts.append("%+d %s" % [v, STAT_NAMES[key]])
	return separator.join(parts)


## What a consumable does, e.g. "Gir tilbake 35 % helse".
## Effect lines in Norwegian ("+12 % frostskade", "+15 % skade mot Kjempe").
static func effect_texts(fx: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: String in ["frost", "magic", "crit", "lifesteal", "defense_pct", "resist"]:
		if float(fx.get(key, 0.0)) > 0.0:
			out.append(EFFECT_TEXTS[key] % roundi(float(fx[key]) * 100.0))
	# Phase 10: status effects on hit.
	var on_hit: Dictionary = fx.get("on_hit", {})
	var SE: GDScript = load("res://scripts/battle/status_effects.gd")
	for st: String in on_hit:
		out.append("%d %% sjanse for %s ved treff" % [roundi(float(on_hit[st]) * 100.0), SE.display_name(st).to_lower()])
	var vs: Dictionary = fx.get("vs", {})
	var names: Dictionary = (load("res://scripts/data/monster_catalog.gd") as GDScript).FAMILY_NAMES
	for fam: String in vs:
		out.append("+%d %% skade mot %s" % [roundi(float(vs[fam]) * 100.0), str(names.get(fam, fam))])
	return out


func use_text() -> String:
	match use_effect:
		"heal":
			return "Gir tilbake %d %% av helsen (minst %d)" % [roundi(use_percent * 100.0), use_min]
		"mana":
			return "Gir tilbake %d %% av manaen (minst %d)" % [roundi(use_percent * 100.0), use_min]
		"buff":
			return "+%d %% %s i de neste %d kampene" % [roundi(buff_pct * 100.0), str(STAT_NAMES.get(buff, buff)).to_lower(), buff_battles]
		"recipe":
			return "Lærer deg en ny oppskrift"
		"bag":
			return "Gir sekken din 10 plasser til (trinn %d av 4)" % bag_tier
	return ""
