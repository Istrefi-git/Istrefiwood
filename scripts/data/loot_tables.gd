extends RefCounted
## What each monster can drop. Pure data: loot.gd does the dice rolls.
##
## Per monster id:
##   gold:           [min, max] at the monster's base level
##   gold_per_level: extra gold per level above the base level
##   drops:          items rolled one by one: {item, chance (0..1),
##                   count: [min, max], quest: only while that quest is
##                   active and still needs the item}
##   gear_rolls:     each roll {chance, pool: [[item id, weight], ...]}
##                   gives at most one piece of gear from its pool. Gear the
##                   hero's class can use is three times as likely.
## Health potions still come from monster_data.gd (potion_drop_chance).
##
## Phase 6 monsters keep their loot in monster_catalog.gd ("loot"):
##   gold: x the standard gold of the level (monster_curve.gd)
##   drops: as above
##   gear: {chance, rarity: [weights Vanlig .. Mytisk]} - one piece of gear
##         near the monster's level (loot.gd picks it from all items).
##   gear_rolls: as above (named weapons, set pieces and rare gear).

const MonsterCatalog := preload("res://scripts/data/monster_catalog.gd")

const TABLES := {
	"goblin": {
		"gold": [3, 7],
		"gold_per_level": 1.0,
		"drops": [
			{"item": "goblinore", "chance": 0.6},
			{"item": "metallbit", "chance": 0.55, "quest": "forsyninger_til_smeden"},
			{"item": "manadrikk", "chance": 0.08},
		],
		"gear_rolls": [
			{"chance": 0.14, "pool": [
				["goblinkloyver", 10], ["vaktsverd", 8], ["eikekvist", 8], ["askebue", 8],
				["treskjold", 6], ["jernhjelm", 8], ["laerhette", 8], ["goblinbrynje", 9],
				["laerlingkappe", 6], ["lappebukser", 8], ["vandrerstovler", 8], ["arbeidshansker", 8],
				["goblintannkjede", 6],
				["staalbenskinner", 2], ["runebukser", 2], ["jegerbukser", 2], ["silkehansker", 2],
			]},
		],
	},
	"ulv": {
		"gold": [4, 9],
		"gold_per_level": 1.2,
		"drops": [
			{"item": "ulveskinn", "chance": 0.55},
			{"item": "ulvetann", "chance": 0.4},
			{"item": "manadrikk", "chance": 0.06},
		],
		"gear_rolls": [
			{"chance": 0.13, "pool": [
				["ulveskinnsvest", 10], ["jegerbukser", 10], ["bueskytterhansker", 10], ["seigtrebue", 8],
				["ulvehodehjelm", 8], ["ulvetannamulett", 8], ["vandrerstovler", 6],
				["ulvepotestovler", 2], ["ulvehylsbue", 1],
			]},
		],
	},
	"skogvokter": {
		"gold": [60, 90],
		"gold_per_level": 4.0,
		"drops": [
			{"item": "vokterkjerne", "chance": 1.0},
			{"item": "eldgammel_bark", "chance": 0.8, "count": [1, 3]},
			{"item": "manadrikk", "chance": 0.5, "count": [1, 2]},
		],
		"gear_rolls": [
			# Always one good piece of gear (uncommon or rare) ...
			{"chance": 1.0, "pool": [
				["jernstorsverd", 6], ["glodestav", 6], ["seigtrebue", 6], ["velsignet_langsverd", 6],
				["tarnskjold", 5], ["staalhjelm", 5], ["stjernehette", 5], ["jernbrynje", 5],
				["staalhansker", 4], ["jernstovler", 4],
				["manesolvstav", 3], ["ulvehylsbue", 3], ["morgenlys", 3], ["ulvebaneoks", 3],
				["barkskjold", 3], ["lundekappe", 3], ["ulvepotestovler", 3],
			]},
			# ... a fair chance of something epic ...
			{"chance": 0.3, "pool": [
				["rotklinge", 4], ["hjertestav", 4], ["vindsangbue", 4], ["hjertesteinsedd", 4],
				["barkrustning", 3], ["skyggejakke", 3], ["vokterring", 3],
			]},
			# ... and a very small chance of the legendary and mythic treasures.
			{"chance": 0.03, "pool": [["hjertesteinsplint", 1]]},
			{"chance": 0.005, "pool": [["evig_krone", 1]]},
		],
	},
}


static func find(monster_id: String) -> Dictionary:
	if TABLES.has(monster_id):
		return TABLES[monster_id]
	var m := MonsterCatalog.find(monster_id)
	if m.is_empty():
		return {}
	var loot: Dictionary = m.get("loot", {})
	return {"gold_mult": float(loot.get("gold", 1.0)), "drops": loot.get("drops", []),
		"gear": loot.get("gear", {}), "gear_rolls": loot.get("gear_rolls", [])}
