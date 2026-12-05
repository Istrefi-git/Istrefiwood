extends RefCounted
## Gear for levels 10-40 (phase 6), built from gear_budget.gd so that shops,
## drops and the monster curve agree on how strong gear is.
##
##  - TIER gear: every class gets a full "Uvanlig" set (all its slots) at
##    levels 10, 15, 20, 25, 30, 35 and 40. Levels 10-20 belong to Greenvale
##    and Ravnedalen (dropped by monsters), 20-40 are sold in Frostheim.
##    Ids: "<class>_<slot>_<level>", e.g. "kriger_vapen_25".
##  - NAMED weapons: three per class (levels 25, 35 and 40) with effects.
##  - SETS: one per class at level 35 (weapon, helmet, chest, gloves) and
##    "Gruveherrens arv" from the mine. Wearing several pieces gives bonuses.
##  - RARE pieces: a few accessories and gloves with effects.
## Named, set and rare items are "no_drop": they only come from the bosses,
## chests and quests that hand them out (see monster_catalog.gd loot).
##
## Effects ("effects" on items and set bonuses), all shares of 1.0:
##   frost        extra frost damage on every hit
##   crit         extra chance of a critical hit
##   magic        extra damage with magic attacks
##   lifesteal    heals this share of the damage you deal
##   defense_pct  extra defense (share of your total defense)
##   vs           {family: share} extra damage against a monster family

const GearBudget := preload("res://scripts/data/gear_budget.gd")

const TIER_LEVELS := [10, 15, 20, 25, 30, 35, 40]

## Per tier: the name that goes in front ("Ravnedalens stridshjelm"), the
## colour of the icons and a line for the description.
const TIERS := {
	10: {"word": "Ravnedalens", "color": "8a9a7a",
		"desc": "Smidd av folk i Ravnedalen, der goblinene og røverne aldri sover."},
	15: {"word": "Skumringens", "color": "7a86b8",
		"desc": "Laget for dem som vandrer i dalen når sola går ned og ulvene våkner."},
	20: {"word": "Grensevaktens", "color": "b0a28a",
		"desc": "Båret av vaktene på veien mellom Greenvale og Frostheim."},
	25: {"word": "Skyggeskogens", "color": "6a8a6a",
		"desc": "Mørkt og stille, laget for å ferdes i Skyggenes skog uten å bli sett."},
	30: {"word": "Frostfjellets", "color": "9fc8e8",
		"desc": "Herdet i isvinden på Frostfjellene. Kulda biter ikke på den som bærer det."},
	35: {"word": "Ruinvokterens", "color": "c8b07a",
		"desc": "Etter mønster fra de gamle ruinene, der steinvoktere fortsatt holder vakt."},
	40: {"word": "Nordlysets", "color": "8affd0",
		"desc": "Smidd under nordlyset. Det skimrer grønt og blått når du beveger deg."},
}

## Per class and slot: [noun, gear type, icon]. The slots a class has.
const CLASS_GEAR := {
	"kriger": {
		"vapen": ["storsverd", "Tohåndssverd", "greatsword"],
		"hjelm": ["stridshjelm", "Tung hjelm", "helm"],
		"brystpanser": ["brynje", "Tung rustning", "chest"],
		"bukser": ["benskinner", "Tunge bukser", "legs"],
		"stovler": ["jernstøvler", "Tunge støvler", "boots"],
		"hansker": ["stridshansker", "Tunge hansker", "gloves"],
		"tilbehor": ["kampring", "Ring", "ring"],
	},
	"paladin": {
		"vapen": ["langsverd", "Sverd", "sword"],
		"skjold": ["skjold", "Skjold", "shield"],
		"hjelm": ["korshjelm", "Tung hjelm", "helm"],
		"brystpanser": ["platebrynje", "Tung rustning", "chest"],
		"bukser": ["benplater", "Tunge bukser", "legs"],
		"stovler": ["platesko", "Tunge støvler", "boots"],
		"hansker": ["panserhansker", "Tunge hansker", "gloves"],
		"tilbehor": ["helligamulett", "Amulett", "amulet"],
	},
	"magiker": {
		"vapen": ["stav", "Stav", "staff"],
		"hjelm": ["hette", "Magikerhette", "hood"],
		"brystpanser": ["kappe", "Kappe", "robe"],
		"bukser": ["runebukser", "Lette bukser", "legs"],
		"stovler": ["sko", "Lette sko", "boots"],
		"hansker": ["silkehansker", "Lette hansker", "gloves"],
		"tilbehor": ["runering", "Ring", "ring"],
	},
	"jeger": {
		"vapen": ["langbue", "Bue", "bow"],
		"hjelm": ["jegerhette", "Lett hjelm", "hood"],
		"brystpanser": ["lærvest", "Lett rustning", "vest"],
		"bukser": ["jegerbukser", "Lette bukser", "legs"],
		"stovler": ["støvler", "Lette støvler", "boots"],
		"hansker": ["skytterhansker", "Lette hansker", "gloves"],
		"tilbehor": ["halskjede", "Halskjede", "necklace"],
	},
}

## Frost runes on Frostheim's weapons from level 30 (Ulf: "Våpnene med
## frostrunen biter hardere").
const TIER_WEAPON_EFFECTS := {30: {"frost": 0.05}, 35: {"frost": 0.06}, 40: {"frost": 0.08}}

## Gold value by slot (share of a weapon).
const SLOT_VALUE := {"vapen": 1.0, "brystpanser": 0.8, "skjold": 0.7, "hjelm": 0.55, "bukser": 0.6,
	"stovler": 0.5, "hansker": 0.5, "tilbehor": 0.6}
const RARITY_VALUE := [0.7, 1.0, 1.6, 2.6, 4.2, 7.0]

## Named weapons: id -> {class, level, rarity, name, desc, focus, effects,
## set (optional), color}.
const NAMED := {
	# Kriger
	"frostbitt": {"class": "kriger", "level": 25, "rarity": 2, "name": "Frostbitt",
		"focus": {"attack": 1.12}, "effects": {"frost": 0.12}, "color": "bfe8ff",
		"desc": "Eggen er så kald at den brenner. Sårene den lager, gror med rim."},
	"isstormens_storsverd": {"class": "kriger", "level": 35, "rarity": 3, "name": "Isstormens storsverd", "set": "isstorm",
		"focus": {"attack": 1.12}, "effects": {"frost": 0.14, "crit": 0.04}, "color": "9fd8ff",
		"desc": "Smidd under en storm som varte i ni dager. Hvert hugg høres ut som vinden over fjellet."},
	"fjellknuseren": {"class": "kriger", "level": 40, "rarity": 4, "name": "Fjellknuseren",
		"focus": {"attack": 1.18, "max_health": 1.4}, "effects": {"crit": 0.08, "vs": {"kjempe": 0.2, "konstrukt": 0.2}},
		"color": "d8c8a8",
		"desc": "Et sverd tungt som en fjellside. Troll og steinvoktere kjenner igjen lyden av det."},
	# Magiker
	"vinterens_arkanstav": {"class": "magiker", "level": 25, "rarity": 2, "name": "Vinterens arkanstav",
		"focus": {"max_mana": 1.2}, "effects": {"magic": 0.1, "frost": 0.05}, "color": "c8e8ff",
		"desc": "En stav av hvit bjørk med en iskrystall som aldri smelter. Trolldommen blir skarp som frost."},
	"frostkrystallens_stav": {"class": "magiker", "level": 35, "rarity": 3, "name": "Frostkrystallens stav", "set": "frostkrystall",
		"focus": {"max_mana": 1.2, "attack": 1.06}, "effects": {"magic": 0.14, "frost": 0.06}, "color": "8fd0ff",
		"desc": "Krystallen i toppen ble hentet fra hjertet av en isgolem. Den synger lavt når du kaster magi."},
	"nordlyssepteret": {"class": "magiker", "level": 40, "rarity": 4, "name": "Nordlyssepteret",
		"focus": {"max_mana": 1.3, "attack": 1.1}, "effects": {"magic": 0.2, "crit": 0.04}, "color": "7affc0",
		"desc": "Nordlyset er fanget i et septer av sølv. Når det løftes, danser himmelen."},
	# Jeger
	"vintervindens_bue": {"class": "jeger", "level": 25, "rarity": 2, "name": "Vintervindens bue",
		"focus": {"attack": 1.1, "speed": 1.3}, "effects": {"crit": 0.06}, "color": "d8eef8",
		"desc": "Buen er lett som snø, og pilene følger vinden dit du ser."},
	"isjegeren": {"class": "jeger", "level": 35, "rarity": 3, "name": "Isjegeren", "set": "isjeger",
		"focus": {"attack": 1.12, "speed": 1.3}, "effects": {"crit": 0.07, "frost": 0.08}, "color": "a8dcff",
		"desc": "Jegerne i nord sier at buen aldri bommer på noe som bærer pels."},
	"den_hvite_orns_bue": {"class": "jeger", "level": 40, "rarity": 4, "name": "Den hvite ørns bue",
		"focus": {"attack": 1.18, "speed": 1.5}, "effects": {"crit": 0.1, "vs": {"beist": 0.15, "drage": 0.15}},
		"color": "f4f4ff",
		"desc": "Laget av en fjær fra den hvite ørnen som bor over skyene. Pilene skriker som den."},
	# Paladin
	"frostlysets_klinge": {"class": "paladin", "level": 25, "rarity": 2, "name": "Frostlysets klinge",
		"focus": {"attack": 1.1}, "effects": {"lifesteal": 0.05, "frost": 0.05}, "color": "fff2c8",
		"desc": "Et hellig sverd som lyser blått i mørket. Hvert slag gir litt varme tilbake."},
	"den_evige_vokters_sverd": {"class": "paladin", "level": 35, "rarity": 3, "name": "Den evige vokters sverd", "set": "evig_vokter",
		"focus": {"attack": 1.1, "defense": 1.2}, "effects": {"lifesteal": 0.07, "vs": {"vandod": 0.15, "and": 0.15}},
		"color": "ffe08a",
		"desc": "Sverdet til den første vokteren, før han falt. Det husker fortsatt eden."},
	"nordlysets_hellige_klinge": {"class": "paladin", "level": 40, "rarity": 4, "name": "Nordlysets hellige klinge",
		"focus": {"attack": 1.15, "defense": 1.2}, "effects": {"lifesteal": 0.1, "defense_pct": 0.06}, "color": "b8ffe8",
		"desc": "Klingen er laget av lys som falt fra himmelen en vinternatt. Mørket viker der den går."},
}

## Set armour pieces (level 35, Episk): class -> [set id, name word, colour, desc].
const CLASS_SETS := {
	"kriger": ["isstorm", "Isstormens", "9fd8ff", "En del av Isstormens rustning, laget til den som kjemper i fremste rekke."],
	"magiker": ["frostkrystall", "Frostkrystallens", "8fd0ff", "Frostkrystallens drakt. Isen i tråden forsterker hver trylleformel."],
	"jeger": ["isjeger", "Isjegerens", "a8dcff", "Isjegerens utrustning, lett som snøfnugg og stille som vinternatten."],
	"paladin": ["evig_vokter", "Den evige vokters", "ffe08a", "Den evige vokters panser, båret av templets voktere før fallet."],
}
const SET_SLOTS := ["hjelm", "brystpanser", "hansker"]

## Set bonuses: pieces needed -> {stats, effects}.
const SETS := {
	"isstorm": {"name": "Isstormens rustning", "classes": ["kriger"],
		"bonus": {2: {"stats": {"attack": 10, "max_health": 60}}, 4: {"effects": {"frost": 0.1, "crit": 0.05}}}},
	"frostkrystall": {"name": "Frostkrystallens drakt", "classes": ["magiker"],
		"bonus": {2: {"stats": {"max_mana": 80, "max_health": 30}}, 4: {"effects": {"magic": 0.12, "defense_pct": 0.1}}}},
	"isjeger": {"name": "Isjegerens utrustning", "classes": ["jeger"],
		"bonus": {2: {"stats": {"attack": 10, "speed": 3}}, 4: {"effects": {"crit": 0.08, "vs": {"beist": 0.12}}}}},
	"evig_vokter": {"name": "Den evige vokters panser", "classes": ["paladin"],
		"bonus": {2: {"stats": {"defense": 16, "max_health": 60}}, 4: {"effects": {"lifesteal": 0.06, "defense_pct": 0.08}}}},
	"gruveherre": {"name": "Gruveherrens arv", "classes": [],
		"bonus": {2: {"stats": {"max_health": 50, "defense": 8}}, 3: {"effects": {"vs": {"goblin": 0.15, "konstrukt": 0.15}}}}},
}

## Rare pieces with effects, for every class (no_drop: chests and quests).
const RARE := {
	"gruveherrens_hansker": {"cat": "hansker", "level": 30, "rarity": 2, "set": "gruveherre", "name": "Gruveherrens hansker",
		"icon": "gloves", "type": "Hansker", "color": "c9a24a", "focus": {"attack": 1.15},
		"desc": "Tunge hansker av jern og lær, fortsatt varme fra hendene som slo hammeren."},
	"gruveherrens_stovler": {"cat": "stovler", "level": 30, "rarity": 2, "set": "gruveherre", "name": "Gruveherrens støvler",
		"icon": "boots", "type": "Støvler", "color": "c9a24a", "focus": {"defense": 1.3},
		"desc": "Støvler med jernsåler. De har gått hver eneste sjakt i gruven."},
	"gruveherrens_lykt": {"cat": "tilbehor", "level": 30, "rarity": 2, "set": "gruveherre", "name": "Gruveherrens lykt",
		"icon": "gem", "type": "Lykt", "color": "ffcc66", "focus": {"max_health": 1.3},
		"desc": "Lykta som hang på hjelmen hans. Flammen i den brenner uten olje."},
	"frostkrystallring": {"cat": "tilbehor", "level": 28, "rarity": 2, "name": "Frostkrystallring",
		"icon": "ring", "type": "Ring", "color": "bfe8ff", "effects": {"crit": 0.05},
		"desc": "En ring med en liten iskrystall. Hendene blir kalde og rolige, og hvert slag sitter."},
	"trolltannamulett": {"cat": "tilbehor", "level": 33, "rarity": 2, "name": "Trolltann-amulett",
		"icon": "amulet", "type": "Amulett", "color": "d8d0b8", "effects": {"vs": {"kjempe": 0.15, "beist": 0.08}},
		"desc": "En tann fra et frosttroll på et lærbånd. Troll kjenner lukten og blir redde."},
	"silkeveverhansker": {"cat": "hansker", "level": 26, "rarity": 2, "name": "Silkeveverens hansker",
		"icon": "gloves", "type": "Hansker", "color": "e8e4dc", "effects": {"lifesteal": 0.05},
		"desc": "Vevd av grotteedderkoppens silke. Litt av kraften du slår med, kommer tilbake til deg."},
	"runevoktersigil": {"cat": "tilbehor", "level": 37, "rarity": 3, "name": "Runevokterens segl",
		"icon": "amulet", "type": "Segl", "color": "b07aff", "effects": {"defense_pct": 0.08, "magic": 0.06},
		"desc": "Et segl av svart stein fra ruinene. Runene lyser når fare nærmer seg."},
	"vokterens_hjerte": {"cat": "tilbehor", "level": 40, "rarity": 4, "name": "Vokterens hjerte",
		"icon": "gem", "type": "Relikvie", "color": "e0c8ff", "effects": {"lifesteal": 0.06, "crit": 0.05, "vs": {"and": 0.15, "vandod": 0.15}},
		"desc": "Det som var igjen av Den falne vokteren da skyggene slapp ham. Det banker fortsatt, svakt."},
}

static var _items: Dictionary = {}


## Every phase 6 gear item as item_catalog.gd style dictionaries.
static func items() -> Dictionary:
	if not _items.is_empty():
		return _items
	var out := {}
	for level: int in TIER_LEVELS:
		var tier: Dictionary = TIERS[level]
		for class_id: String in CLASS_GEAR:
			var gear: Dictionary = CLASS_GEAR[class_id]
			for slot: String in gear:
				var g: Array = gear[slot]
				var d := _base(class_id, slot, level, 1, {})
				d["name"] = "%s %s" % [tier["word"], g[0]]
				d["type"] = g[1]
				d["icon"] = g[2]
				d["color"] = tier["color"]
				d["desc"] = tier["desc"]
				d["tier"] = level
				if slot == "vapen" and TIER_WEAPON_EFFECTS.has(level):
					d["effects"] = (TIER_WEAPON_EFFECTS[level] as Dictionary).duplicate(true)
				out["%s_%s_%d" % [class_id, slot, level]] = d
	for id: String in NAMED:
		var n: Dictionary = NAMED[id]
		var class_id := str(n["class"])
		var g: Array = CLASS_GEAR[class_id]["vapen"]
		var d := _base(class_id, "vapen", int(n["level"]), int(n["rarity"]), n.get("focus", {}))
		d["name"] = n["name"]
		d["type"] = g[1]
		d["icon"] = g[2]
		d["color"] = n["color"]
		d["desc"] = n["desc"]
		d["effects"] = (n.get("effects", {}) as Dictionary).duplicate(true)
		d["no_drop"] = true
		if n.has("set"):
			d["set"] = n["set"]
		out[id] = d
	for class_id: String in CLASS_SETS:
		var s: Array = CLASS_SETS[class_id]
		for slot: String in SET_SLOTS:
			var g: Array = CLASS_GEAR[class_id][slot]
			var d := _base(class_id, slot, 35, 3, {})
			d["name"] = "%s %s" % [s[1], g[0]]
			d["type"] = g[1]
			d["icon"] = g[2]
			d["color"] = s[2]
			d["desc"] = s[3]
			d["set"] = s[0]
			d["no_drop"] = true
			out["%s_%s" % [s[0], slot]] = d
	for id: String in RARE:
		var r: Dictionary = RARE[id]
		var slot := str(r["cat"])
		# Stats for everyone: the average of the four classes.
		var stats := {}
		for class_id: String in CLASS_GEAR:
			var p := GearBudget.piece(class_id, slot, int(r["level"]), int(r["rarity"]), r.get("focus", {}))
			for k: String in p:
				stats[k] = float(stats.get(k, 0.0)) + float(p[k]) / 4.0
		var rounded := {}
		for k: String in stats:
			if roundi(stats[k]) >= 1:
				rounded[k] = roundi(stats[k])
		var d := {"cat": slot, "rarity": r["rarity"], "level": r["level"], "stats": rounded,
			"name": r["name"], "type": r["type"], "icon": r["icon"], "color": r["color"], "desc": r["desc"],
			"value": _value(slot, int(r["level"]), int(r["rarity"])), "no_drop": true,
			"effects": (r.get("effects", {}) as Dictionary).duplicate(true)}
		if r.has("set"):
			d["set"] = r["set"]
		out[id] = d
	_items = out
	return _items


static func _base(class_id: String, slot: String, level: int, rarity: int, focus: Dictionary) -> Dictionary:
	return {"cat": slot, "rarity": rarity, "level": level, "classes": [class_id],
		"stats": GearBudget.piece(class_id, slot, level, rarity, focus),
		"value": _value(slot, level, rarity)}


static func _value(slot: String, level: int, rarity: int) -> int:
	return roundi(8.0 * pow(level + 3, 1.25) * float(SLOT_VALUE.get(slot, 0.6)) * float(RARITY_VALUE[rarity]) / 10.0) * 10


## Display name of a set.
static func set_name(set_id: String) -> String:
	return str(SETS.get(set_id, {}).get("name", set_id))


## Item ids of a set, in a fixed order.
static func set_items(set_id: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in items():
		if str(items()[id].get("set", "")) == set_id:
			out.append(id)
	return out
