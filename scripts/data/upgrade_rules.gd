extends RefCounted
## Upgrades at the smith (phase 7): gear goes from +0 to +10.
##
## An upgraded piece is its own item with the id "<plain id>+N"
## (e.g. "kriger_vapen_25+3"). item_registry.gd builds it on demand from the
## plain item with make(), so the bag, the equipment slots, saving, the
## comparisons and the sell price all work without knowing about upgrades.
##
## Steps:   +1..3 small,  +4..6 bigger,  +7..9 strong,  +10 the maximum.
## Every stat of the piece grows by FACTOR[N]; the main stat (attack on
## weapons, defense on armour and shields) gains at least MAIN_MIN[N], so
## even weak starting gear feels every step (1 per step at +1..6, 2 at
## +7..9, 3 for +10).
## An upgrade ALWAYS succeeds: nothing is ever destroyed, lost or lowered.

const ItemData := preload("res://scripts/data/item_data.gd")

const MAX_UPGRADE := 10
## Total growth of every stat at +N (share of the plain item's stat).
const FACTOR := [0.0, 0.03, 0.06, 0.09, 0.15, 0.21, 0.27, 0.36, 0.45, 0.54, 0.72]
## Smallest total gain of the main stat at +N.
const MAIN_MIN := [0, 1, 2, 3, 4, 5, 6, 8, 10, 12, 15]
## Gold of one step: GOLD_BASE + level x GOLD_PER_LEVEL + value x GOLD_VALUE_SHARE,
## times GOLD_MULT[step].
const GOLD_BASE := 20.0
const GOLD_PER_LEVEL := 3.0
const GOLD_VALUE_SHARE := 0.05
const GOLD_MULT := [0.0, 0.6, 0.8, 1.0, 1.5, 2.0, 2.5, 4.0, 5.0, 6.5, 10.0]
## Value (and so the sell price) grows by this share of the plain value per step.
const VALUE_PER_STEP := 0.25
## Name of each band, shown in the smith's window.
const BAND_NAMES := ["", "Lett", "Lett", "Lett", "Sterkere", "Sterkere", "Sterkere", "Kraftig", "Kraftig", "Kraftig", "Mester"]


## "kriger_vapen_25+3" -> ["kriger_vapen_25", 3]; plain ids give [id, 0].
static func split_id(item_id: String) -> Array:
	var at := item_id.rfind("+")
	if at <= 0:
		return [item_id, 0]
	var tail := item_id.substr(at + 1)
	if not tail.is_valid_int():
		return [item_id, 0]
	return [item_id.substr(0, at), int(tail)]


static func id_for(plain_id: String, level: int) -> String:
	return plain_id if level <= 0 else "%s+%d" % [plain_id, level]


static func can_upgrade_item(item: RefCounted) -> bool:
	return item != null and item.is_equipment()


## The main stat of a piece: attack for weapons, defense for the rest
## (accessories: whatever they give most of).
static func main_stat(item: RefCounted) -> String:
	if item.category == "vapen":
		return "attack"
	if item.category == "tilbehor" or item.category == "ring":
		var best := "attack"
		var best_v := -1
		for key: String in ["attack", "defense"]:
			if item.bonus(key) > best_v:
				best = key
				best_v = item.bonus(key)
		return best
	return "defense"


## The bonuses of `plain` at upgrade level `level`.
static func upgraded_bonuses(plain: RefCounted, level: int) -> Dictionary:
	var n := clampi(level, 0, MAX_UPGRADE)
	var out := {}
	for key: String in ItemData.STAT_KEYS:
		var v: int = plain.bonus(key)
		if v != 0:
			out[key] = v + roundi(v * FACTOR[n])
	if n > 0:
		var main: String = main_stat(plain)
		var gained: int = int(out.get(main, 0)) - int(plain.bonus(main))
		if gained < MAIN_MIN[n]:
			out[main] = int(plain.bonus(main)) + MAIN_MIN[n]
	return out


## A new item object for `plain` at +level (item_registry.gd caches it).
static func make(plain: RefCounted, level: int) -> RefCounted:
	var item: RefCounted = (load("res://scripts/data/item_data.gd") as GDScript).new()
	for prop: String in ["display_name", "description", "category", "rarity", "level_required", "gear_type",
			"max_stack", "use_effect", "use_percent", "use_min", "icon", "color", "set_id", "no_drop"]:
		item.set(prop, plain.get(prop))
	item.classes = plain.classes.duplicate()
	item.effects = plain.effects.duplicate(true)
	item.id = id_for(plain.id, level)
	item.base_id = plain.id
	item.upgrade = level
	item.display_name = "%s +%d" % [plain.display_name, level]
	item.bonuses = upgraded_bonuses(plain, level)
	item.value = roundi(plain.value * (1.0 + VALUE_PER_STEP * level))
	return item


# -----------------------------------------------------------------------------
# Costs
# -----------------------------------------------------------------------------

## Gold for going from +(step-1) to +step.
static func gold_cost(plain: RefCounted, step: int) -> int:
	var s := clampi(step, 1, MAX_UPGRADE)
	var base: float = GOLD_BASE + GOLD_PER_LEVEL * plain.level_required + GOLD_VALUE_SHARE * plain.value
	return maxi(10, roundi(base * GOLD_MULT[s] / 5.0) * 5)


## The basic material of a piece: iron for weapons and heavy armour, leather
## for light armour and cloth, wood for bows and staves.
static func basic_material(plain: RefCounted) -> String:
	if plain.category == "vapen" and plain.icon in ["bow", "staff"]:
		return "treverk"
	var heavy: bool = plain.classes.is_empty() or "kriger" in plain.classes or "paladin" in plain.classes
	if plain.category == "vapen" or plain.category == "skjold" or heavy:
		return "jernmalm"
	return "laer"


## Materials for going from +(step-1) to +step: {item id: count}.
static func material_cost(plain: RefCounted, step: int) -> Dictionary:
	var s := clampi(step, 1, MAX_UPGRADE)
	var extra: int = int(plain.level_required) / 15 # 0 .. 2: better gear wants a little more
	var out := {}
	if s <= 3:
		out[basic_material(plain)] = 2 + s + extra
	elif s <= 6:
		out["forsterket_stal"] = s - 3 + extra
		out[basic_material(plain)] = 3 + extra
	elif s <= 9:
		out["magisk_krystall"] = s - 5 + extra
		out["gammelt_runestov"] = s - 6 + extra
	else:
		out["legendariske_metallfragmenter"] = 3 + extra
		out["magisk_essens"] = 2
		out["eldgammel_krystall"] = 1
	return out


## Everything about the next step of `item` (a plain or upgraded piece):
## {"ok": can it be upgraded at all, "step", "gold", "materials", "reason"}.
static func next_step(item: RefCounted) -> Dictionary:
	if not can_upgrade_item(item):
		return {"ok": false, "reason": "Bare våpen, rustning og tilbehør kan oppgraderes."}
	if item.upgrade >= MAX_UPGRADE:
		return {"ok": false, "reason": "Denne er allerede +%d - det høyeste som finnes." % MAX_UPGRADE}
	var plain: RefCounted = load("res://scripts/data/item_registry.gd").find(item.plain_id())
	var step: int = item.upgrade + 1
	return {"ok": true, "step": step, "gold": gold_cost(plain, step), "materials": material_cost(plain, step),
		"reason": ""}
