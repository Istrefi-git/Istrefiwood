extends RefCounted
## Central list of all monster types: the hand-made phase 1-5 monsters
## (.tres files) and the phase 6 monsters from monster_catalog.gd.

const MonsterData := preload("res://scripts/data/monster_data.gd")
const MonsterAction := preload("res://scripts/data/monster_action.gd")
const MonsterCatalog := preload("res://scripts/data/monster_catalog.gd")
const MonsterCurve := preload("res://scripts/data/monster_curve.gd")

const MONSTER_PATHS := [
	"res://data/monsters/goblin.tres",
	"res://data/monsters/ulv.tres",
	"res://data/monsters/skogvokter.tres",
]
## Families of the old monsters (gear effects "extra damage vs ...").
const OLD_FAMILIES := {"goblin": "goblin", "ulv": "beist", "skogvokter": "and"}

static var _all: Array[Resource] = []
static var _by_id: Dictionary = {}


static func get_all() -> Array[Resource]:
	if _all.is_empty():
		for path: String in MONSTER_PATHS:
			var res := load(path)
			if res:
				if str(res.family) == "":
					res.family = OLD_FAMILIES.get(str(res.id), "")
				_all.append(res)
		var catalog := MonsterCatalog.all()
		for id: String in catalog:
			_all.append(_from_dict(catalog[id]))
		for m in _all:
			_by_id[str(m.id)] = m
	return _all


static func find(id: String) -> Resource:
	get_all()
	return _by_id.get(id, null)


## Phase 10: element -> [status, chance] for attacks without their own status.
const ELEMENT_STATUS := {"gift": ["gift", 0.3], "frost": ["frost", 0.25], "ild": ["brann", 0.25]}


static func _from_dict(d: Dictionary) -> Resource:
	var m: Resource = MonsterData.new()
	m.id = str(d["id"])
	m.display_name = str(d["name"])
	m.description = str(d.get("desc", ""))
	m.is_boss = bool(d.get("boss", false))
	m.model = MonsterData.Model.get(str(d.get("model", "GOBLIN")), MonsterData.Model.GOBLIN)
	m.family = str(d.get("family", ""))
	m.look = d.get("look", {})
	m.model_scale = float(d.get("scale", 1.0))
	m.use_curve = true
	m.curve_mult = d.get("mult", {})
	m.boss_rules = d.get("boss_rules", {})
	var loot: Dictionary = d.get("loot", {})
	m.gold_mult = float(loot.get("gold", 1.0))
	var potion: Array = d.get("potion", [0.25, 1])
	m.potion_drop_chance = float(potion[0])
	m.potion_drop_count = int(potion[1])
	m.respawn_seconds = float(d.get("respawn", 600.0 if m.is_boss else 60.0))
	# base_level only matters for the old linear growth; keep it sensible.
	m.base_level = 1
	var s := MonsterCurve.stats(20, m.curve_mult)
	m.max_health = s["max_health"]
	m.attack = s["attack"]
	m.defense = s["defense"]
	m.speed = s["speed"]
	m.xp_reward = s["xp"]
	var actions: Array[Resource] = []
	for a: Dictionary in d.get("actions", []):
		actions.append(_action(a))
	m.actions = actions
	return m


static func _action(a: Dictionary) -> Resource:
	var r: Resource = MonsterAction.new()
	r.id = str(a["id"])
	r.display_name = str(a["name"])
	r.message = str(a["msg"])
	r.power = float(a["power"])
	r.style = str(a["style"])
	r.hits = int(a.get("hits", 1))
	r.accuracy = float(a.get("acc", 0.95 if not a.has("charge") else 1.0))
	r.crit_bonus = float(a.get("crit", 0.0))
	r.weight = float(a.get("weight", 10.0))
	r.enrage_weight = float(a.get("enrage", 0.0))
	r.cooldown = int(a.get("cd", 0))
	r.min_round = int(a.get("min_round", 1))
	if a.has("charge"):
		r.charge = true
		r.charge_message = str(a["charge"])
	r.heal_self_percent = float(a.get("heal", 0.0))
	r.magic = bool(a.get("magic", false))
	r.element = str(a.get("element", ""))
	r.aoe = bool(a.get("aoe", false))
	r.pierce = float(a.get("pierce", 0.0))
	# Phase 10: status effects. Written as "status": [id, chance(, turns)];
	# poison and frost attacks without one get a small default chance.
	var st: Variant = a.get("status", null)
	if st is Array and (st as Array).size() >= 2:
		r.status = str(st[0])
		r.status_chance = float(st[1])
		r.status_turns = int(st[2]) if (st as Array).size() > 2 else 0
	elif ELEMENT_STATUS.has(r.element):
		r.status = str(ELEMENT_STATUS[r.element][0])
		r.status_chance = float(ELEMENT_STATUS[r.element][1])
	return r
