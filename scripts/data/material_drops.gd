extends RefCounted
## Crafting materials from monsters and chests (phase 7). Pure data: change
## a chance here and the game follows. loot.gd rolls these on top of each
## monster's own loot table, chest_catalog.gd on top of each chest.
##
## Each drop: {item, chance (0..1), count [min, max] (default 1),
##             min_level (the monster's level must be at least this)}.
## Not every kill gives materials: every drop is rolled on its own.

## By monster family (monster_catalog.gd FAMILY_NAMES).
const BY_FAMILY := {
	"goblin": [
		{"item": "treverk", "chance": 0.15},
		{"item": "laer", "chance": 0.1},
		{"item": "forsterket_stal", "chance": 0.04, "min_level": 15},
	],
	"beist": [
		{"item": "laer", "chance": 0.2},
		{"item": "mystisk_skinn", "chance": 0.04, "min_level": 20},
	],
	"menneske": [
		{"item": "laer", "chance": 0.2},
		{"item": "jernmalm", "chance": 0.15},
		{"item": "treverk", "chance": 0.15},
		{"item": "forsterket_stal", "chance": 0.05, "min_level": 12},
	],
	"vandod": [
		{"item": "forsterket_stal", "chance": 0.1},
		{"item": "gammelt_runestov", "chance": 0.1},
		{"item": "mystisk_skinn", "chance": 0.04},
	],
	"and": [
		{"item": "magisk_krystall", "chance": 0.15},
		{"item": "gammelt_runestov", "chance": 0.1},
		{"item": "magisk_essens", "chance": 0.015, "min_level": 30},
	],
	"konstrukt": [
		{"item": "jernmalm", "chance": 0.3, "count": [1, 2]},
		{"item": "magisk_krystall", "chance": 0.12},
		{"item": "eldgammel_krystall", "chance": 0.02, "min_level": 30},
	],
	"kjempe": [
		{"item": "laer", "chance": 0.3, "count": [1, 2]},
		{"item": "jernmalm", "chance": 0.2},
		{"item": "mystisk_skinn", "chance": 0.07},
	],
	"drage": [
		{"item": "mystisk_skinn", "chance": 0.35},
		{"item": "magisk_krystall", "chance": 0.35},
		{"item": "eldgammel_krystall", "chance": 0.08},
	],
}

## Extra drops for single monsters (wolves give pelts and teeth, the mine
## gives ore, magic users give crystals).
const BY_MONSTER := {
	"ulv": [{"item": "laer", "chance": 0.15}],
	"skyggeulv": [{"item": "ulveskinn", "chance": 0.35}, {"item": "ulvetann", "chance": 0.25}],
	"frostulv": [{"item": "ulveskinn", "chance": 0.35}],
	"goblin": [{"item": "treverk", "chance": 0.2}, {"item": "jernmalm", "chance": 0.08}],
	"goblinsjaman": [{"item": "magisk_krystall", "chance": 0.2}],
	"skogsand": [{"item": "magisk_krystall", "chance": 0.1}],
	"mork_magiker": [{"item": "magisk_krystall", "chance": 0.2}, {"item": "gammelt_runestov", "chance": 0.12}],
	"skyggeprest": [{"item": "magisk_krystall", "chance": 0.15}, {"item": "gammelt_runestov", "chance": 0.1}],
	"magisk_konstrukt": [{"item": "magisk_krystall", "chance": 0.2}],
	"gravand": [{"item": "gammelt_runestov", "chance": 0.12}],
	"gruvegoblin": [{"item": "jernmalm", "chance": 0.5, "count": [1, 2]}],
	"mork_gruvearbeider": [{"item": "jernmalm", "chance": 0.5, "count": [1, 2]}, {"item": "forsterket_stal", "chance": 0.08}],
	"steinmonster": [{"item": "jernmalm", "chance": 0.5, "count": [1, 3]}],
	"grotteedderkopp": [{"item": "laer", "chance": 0.15}],
}

## Bosses: always a relic, plus rare materials by their level.
const BOSS := [
	{"item": "bossrelikvie", "chance": 1.0},
	{"item": "magisk_krystall", "chance": 1.0, "count": [1, 3]},
	{"item": "forsterket_stal", "chance": 0.8, "count": [1, 2]},
	{"item": "magisk_essens", "chance": 0.5, "min_level": 20},
	{"item": "eldgammel_krystall", "chance": 0.5, "min_level": 20},
	{"item": "legendariske_metallfragmenter", "chance": 0.7, "count": [1, 2], "min_level": 35},
]

## Chests by kind: rolled like the drops above (the chest's level counts).
const CHEST := {
	"vanlig": [
		{"item": "jernmalm", "chance": 0.4, "count": [1, 3]},
		{"item": "treverk", "chance": 0.35, "count": [1, 3]},
		{"item": "laer", "chance": 0.35, "count": [1, 2]},
	],
	"sjelden": [
		{"item": "jernmalm", "chance": 0.5, "count": [2, 4]},
		{"item": "forsterket_stal", "chance": 0.35, "count": [1, 2]},
		{"item": "magisk_krystall", "chance": 0.3},
	],
	"magisk": [
		{"item": "magisk_krystall", "chance": 0.8, "count": [1, 3]},
		{"item": "gammelt_runestov", "chance": 0.5, "count": [1, 2]},
		{"item": "magisk_essens", "chance": 0.2, "min_level": 20},
	],
	"skjult": [
		{"item": "mystisk_skinn", "chance": 0.5, "count": [1, 2]},
		{"item": "magisk_krystall", "chance": 0.5, "count": [1, 2]},
		{"item": "eldgammel_krystall", "chance": 0.2, "min_level": 20},
	],
	"dungeon": [
		{"item": "forsterket_stal", "chance": 0.6, "count": [1, 3]},
		{"item": "gammelt_runestov", "chance": 0.5, "count": [1, 2]},
		{"item": "mystisk_skinn", "chance": 0.3},
	],
	"boss": [
		{"item": "bossrelikvie", "chance": 0.6},
		{"item": "eldgammel_krystall", "chance": 0.5, "min_level": 20},
		{"item": "magisk_essens", "chance": 0.5, "min_level": 20},
		{"item": "legendariske_metallfragmenter", "chance": 0.6, "count": [1, 2], "min_level": 35},
	],
}
## Chance that a chest of these kinds holds a recipe scroll (one the hero
## does not know yet, at most a few levels above the chest).
const CHEST_SCROLL := {"magisk": 0.35, "skjult": 0.5, "dungeon": 0.3, "boss": 0.6}


## The material drops of one monster.
static func for_monster(monster_id: String, family: String, is_boss: bool) -> Array:
	var out: Array = []
	out.append_array(BY_FAMILY.get(family, []))
	out.append_array(BY_MONSTER.get(monster_id, []))
	if is_boss:
		out.append_array(BOSS)
	return out


## Rolls a list of drops for something of `level` into `items` ([[id, n]]).
static func roll_into(items: Array, drops: Array, level: int, rng: RandomNumberGenerator) -> void:
	for d: Dictionary in drops:
		if level < int(d.get("min_level", 0)):
			continue
		if rng.randf() >= float(d.get("chance", 0.0)):
			continue
		var c: Array = d.get("count", [1, 1])
		var n := rng.randi_range(int(c[0]), int(c[1]))
		if n <= 0:
			continue
		var found := false
		for pair: Array in items:
			if pair[0] == d["item"]:
				pair[1] += n
				found = true
		if not found:
			items.append([str(d["item"]), n])
