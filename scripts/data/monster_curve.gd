extends RefCounted
## Standard monster strength per level, worked out from the heroes.
##
## The "reference hero" of a level is the average of the four classes at
## that level wearing a full set of Uvanlig gear of the same level
## (gear_budget.gd). A STANDARD monster of that level is made so that
##   - the hero needs about TURNS_TO_KILL turns to beat it, and
##   - it takes about DAMAGE_SHARE of the hero's health in that time.
## Each monster in monster_catalog.gd multiplies these numbers (hp, atk,
## def, spd) for its own character: a tanky golem, a fast wolf, a boss.
##
## Monsters from the catalogue use this curve at EVERY level (the level is
## set by the area, never by the player). The phase 1-5 monsters (.tres)
## keep their own hand-tuned numbers.

const ClassRegistry := preload("res://scripts/data/class_registry.gd")
const GearBudget := preload("res://scripts/data/gear_budget.gd")
const CharacterData := preload("res://scripts/core/character_data.gd")

const K := 30.0                 # = combat_rules.gd DEFENSE_CONSTANT
const TURNS_TO_KILL := 4.2
const DAMAGE_SHARE := 0.25
## Average power of what heroes deal per turn (skills, crits and multi-hits;
## measured with the balance run in tests/phase6_test.gd).
const HERO_POWER := 1.75
## Average power of a monster's attacks (mix of plain and special attacks).
const MONSTER_POWER := 0.95
## XP of a standard monster: the XP for its level divided by this, so about
## this many even fights fill a level (quests come on top).
const KILLS_PER_LEVEL := 12.0
## Gold of a standard monster: GOLD_BASE + GOLD_PER_LEVEL x level.
const GOLD_BASE := 2.0
const GOLD_PER_LEVEL := 1.4

static var _cache := {}


## The averaged reference hero at `level`: {max_health, attack, defense,
## speed, max_mana, damage_vs (callable-free: per-defense numbers below)}.
static func hero(level: int) -> Dictionary:
	var key := "h%d" % level
	if _cache.has(key):
		return _cache[key]
	var classes := ClassRegistry.get_all()
	var sum := {"max_health": 0.0, "attack": 0.0, "defense": 0.0, "speed": 0.0, "max_mana": 0.0,
		"phys": 0.0, "spell": 0.0}
	for cls: Resource in classes:
		var n := float(level - 1)
		var gear := GearBudget.full_set(str(cls.id), level, 1)
		var hp := float(cls.max_health) + float(cls.health_per_level) * n + float(gear["max_health"])
		var atk := float(cls.attack) + float(cls.attack_per_level) * n + float(gear["attack"])
		var def := float(cls.defense) + float(cls.defense_per_level) * n + float(gear["defense"])
		var spd := float(cls.speed) + float(cls.speed_per_level) * n + float(gear["speed"])
		var mana := float(cls.max_mana) + float(cls.mana_per_level) * n + float(gear["max_mana"])
		sum["max_health"] += hp
		sum["attack"] += atk
		sum["defense"] += def
		sum["speed"] += spd
		sum["max_mana"] += mana
		# Mages fight with spells (half the defense), the rest with weapons.
		if str(cls.id) == "magiker":
			sum["spell"] += atk * 0.5 + mana * 0.1
		else:
			sum["phys"] += atk
	var count := float(maxi(1, classes.size()))
	var out := {}
	for k: String in ["max_health", "attack", "defense", "speed", "max_mana"]:
		out[k] = sum[k] / count
	out["phys"] = sum["phys"] / maxf(1.0, count - 1.0)
	out["spell"] = sum["spell"]
	_cache[key] = out
	return out


## Average damage per turn the reference hero deals to a defense of `def`.
static func hero_damage(level: int, def: float) -> float:
	var h := hero(level)
	var phys: float = float(h["phys"]) * K / (K + def)
	var spell: float = float(h["spell"]) * K / (K + def * 0.5)
	return HERO_POWER * (phys * 0.75 + spell * 0.25)


## Stats of a standard monster at `level` (all multipliers 1.0).
static func standard(level: int) -> Dictionary:
	var key := "s%d" % level
	if _cache.has(key):
		return _cache[key]
	level = maxi(1, level)
	var h := hero(level)
	var def := 3.0 + 1.05 * level
	var hp := TURNS_TO_KILL * hero_damage(level, def)
	var per_hit: float = DAMAGE_SHARE * float(h["max_health"]) / TURNS_TO_KILL
	var atk: float = per_hit * (K + float(h["defense"])) / K / MONSTER_POWER
	var out := {
		"max_health": hp,
		"attack": atk,
		"defense": def,
		"speed": 5.0 + 0.32 * level,
		"xp": float(CharacterData.xp_required_for_level(level)) / KILLS_PER_LEVEL,
	}
	_cache[key] = out
	return out


## Stats for a catalogue monster at `level`; `m` holds hp/atk/def/spd/xp
## multipliers (missing = 1.0).
static func stats(level: int, m: Dictionary) -> Dictionary:
	var s := standard(level)
	return {
		"max_health": maxi(1, roundi(float(s["max_health"]) * float(m.get("hp", 1.0)))),
		"attack": maxi(1, roundi(float(s["attack"]) * float(m.get("atk", 1.0)))),
		"defense": maxi(0, roundi(float(s["defense"]) * float(m.get("def", 1.0)))),
		"speed": maxi(1, roundi(float(s["speed"]) * float(m.get("spd", 1.0)))),
		"xp": maxi(1, roundi(float(s["xp"]) * float(m.get("xp", 1.0)))),
	}


## Gold of a standard monster at `level` (catalogue loot multiplies this).
static func gold(level: int) -> float:
	return GOLD_BASE + GOLD_PER_LEVEL * float(level)
