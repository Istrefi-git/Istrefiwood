extends RefCounted
## How strong gear is at a given level and rarity. Used two ways:
##  - monster_curve.gd balances monsters against a hero wearing a full set
##    of "Uvanlig" gear of their own level (the reference hero);
##  - the gear catalogue for levels 10-40 (gear_catalog.gd) takes its stats
##    from the same numbers, so shops, drops and monsters stay in step.
##
## A FULL SET (all slots) of a class's gear at level L and rarity r gives
##   stat = PROFILE[class][stat] * (L + 3) * RARITY_MULT[r]
## and SLOT_SHARE says how that total is spread over the slots.

## Per class: gear stat per (level + 3) for a full set of "Uvanlig" gear.
## Fitted to the hand-made Greenvale gear of phase 4-5 (levels 1-7).
const PROFILE := {
	"kriger": {"attack": 1.5, "defense": 2.5, "max_health": 9.0, "max_mana": 0.6, "speed": 0.04},
	"paladin": {"attack": 1.25, "defense": 3.3, "max_health": 10.0, "max_mana": 1.2, "speed": 0.0},
	"magiker": {"attack": 1.5, "defense": 0.85, "max_health": 3.0, "max_mana": 11.0, "speed": 0.08},
	"jeger": {"attack": 1.8, "defense": 1.4, "max_health": 2.6, "max_mana": 1.0, "speed": 0.3},
}

## Vanlig, Uvanlig, Sjelden, Episk, Legendarisk, Mytisk.
const RARITY_MULT := [0.85, 1.0, 1.15, 1.32, 1.5, 1.7]

## Share of each stat a slot carries (each column sums to about 1).
const SLOT_SHARE := {
	"vapen":       {"attack": 0.52, "defense": 0.0,  "max_health": 0.05, "max_mana": 0.3,  "speed": 0.15},
	"skjold":      {"attack": 0.0,  "defense": 0.16, "max_health": 0.12, "max_mana": 0.06, "speed": 0.0},
	"hjelm":       {"attack": 0.04, "defense": 0.14, "max_health": 0.14, "max_mana": 0.14, "speed": 0.0},
	"brystpanser": {"attack": 0.0,  "defense": 0.28, "max_health": 0.28, "max_mana": 0.16, "speed": 0.0},
	"bukser":      {"attack": 0.0,  "defense": 0.18, "max_health": 0.16, "max_mana": 0.1,  "speed": 0.1},
	"stovler":     {"attack": 0.0,  "defense": 0.1,  "max_health": 0.07, "max_mana": 0.04, "speed": 0.5},
	"hansker":     {"attack": 0.22, "defense": 0.1,  "max_health": 0.05, "max_mana": 0.06, "speed": 0.1},
	# The accessory share is split between the amulet and the ring.
	"tilbehor":    {"attack": 0.11, "defense": 0.02, "max_health": 0.065, "max_mana": 0.07, "speed": 0.075},
	"ring":        {"attack": 0.11, "defense": 0.02, "max_health": 0.065, "max_mana": 0.07, "speed": 0.075},
}

const STATS := ["attack", "defense", "max_health", "max_mana", "speed"]


## Total gear bonus of a full set for `class_id` at `level` and `rarity`.
static func full_set(class_id: String, level: int, rarity: int = 1) -> Dictionary:
	var profile: Dictionary = PROFILE.get(class_id, PROFILE["kriger"])
	var mult: float = RARITY_MULT[clampi(rarity, 0, RARITY_MULT.size() - 1)]
	var out := {}
	for s: String in STATS:
		out[s] = float(profile[s]) * float(level + 3) * mult
	return out


## Stats of one piece of gear (unrounded shares are rounded here; stats
## below 1 are dropped). `focus` multiplies single stats for named items.
static func piece(class_id: String, slot: String, level: int, rarity: int, focus: Dictionary = {}) -> Dictionary:
	var total := full_set(class_id, level, rarity)
	var share: Dictionary = SLOT_SHARE.get(slot, SLOT_SHARE["tilbehor"])
	# Shields only exist for paladins: their share of the set goes to the rest.
	var shield_fix := 1.0
	if class_id != "paladin" and slot != "skjold":
		shield_fix = 1.0 / maxf(0.1, 1.0 - 0.16 * 0.6)
	var out := {}
	for s: String in STATS:
		var v := float(total[s]) * float(share[s]) * shield_fix * float(focus.get(s, 1.0))
		var r := roundi(v)
		if r >= 1:
			out[s] = r
	return out
