extends RefCounted
## Phase 11: which shape a piece of gear gets on the hero (and in its icon).
## Every weapon, helmet, chest piece and amulet picks a design, so swapping
## gear changes the silhouette, not only the colour:
##   - named and crafted items have a design of their own (BY_ID),
##   - tier gear ("<class>_<slot>_<level>") has one per level (BY_LEVEL),
##   - anything else gets one from words in its name, or a stable pick.
## The designs are drawn by weapon_model.gd and gear_model.gd.

## Weapons: two-handed (kriger), one-handed (paladin), staffs and bows.
const WEAPON_BY_LEVEL := {
	"kriger": {10: "stridsoks", 15: "storsverd", 20: "stridshammer", 25: "kloyver", 30: "flamberge", 35: "glefe",
		40: "runeklinge", 45: "dobbeloks", 50: "krumsverd", 55: "kolle", 60: "ildklinge", 65: "drageklinge",
		70: "stjerneklinge"},
	"paladin": {10: "langsverd", 15: "stridskolbe", 20: "bredsverd", 25: "morgenstjerne", 30: "vingesverd",
		35: "krigshammer", 40: "solklinge", 45: "handoks", 50: "korssverd", 55: "morgenstjerne", 60: "ildsverd",
		65: "dragesverd", 70: "stjernesverd"},
	"magiker": {10: "rot", 15: "kule", 20: "krystall", 25: "hodeskalle", 30: "isspir", 35: "slange", 40: "nordlys",
		45: "halvmane", 50: "flamme", 55: "glasspir", 60: "sol", 65: "drageskalle", 70: "stjerne"},
	"jeger": {10: "kortbue", 15: "recurve", 20: "langbue", 25: "hornbue", 30: "krystallbue", 35: "runebue",
		40: "vingebue", 45: "beinbue", 50: "stalbue", 55: "glassbue", 60: "ildbue", 65: "dragebue", 70: "stjernebue"},
}

const WEAPON_BY_ID := {
	# Kriger
	"goblinkloyver": "kloyver", "jernstorsverd": "storsverd", "ulvebaneoks": "stridsoks", "rotklinge": "runeklinge",
	"frostbitt": "stjerneklinge", "isstormens_storsverd": "flamberge", "fjellknuseren": "stridshammer",
	"askeklyveren": "kloyver", "glodhjertet": "ildklinge", "verdensbrenneren": "drageklinge",
	"greenvales_stalsverd": "storsverd", "ulvebanerens_storsverd": "flamberge", "gruvesmiens_storsverd": "runeklinge",
	"vokterbane": "krumsverd",
	# Paladin
	"vaktsverd": "langsverd", "velsignet_langsverd": "langsverd", "morgenlys": "solklinge",
	"hjertesteinsedd": "korssverd", "frostlysets_klinge": "vingesverd", "den_evige_vokters_sverd": "bredsverd",
	"nordlysets_hellige_klinge": "solklinge", "askevokterens_sverd": "ildsverd", "daggryets_klinge": "vingesverd",
	"evighetens_lys": "stjernesverd", "greenvales_vaktklinge": "langsverd", "greenvales_hellige_klinge": "korssverd",
	"gruvesmiens_langsverd": "bredsverd", "lysbringeren": "solklinge",
	# Magiker
	"eikekvist": "rot", "glodestav": "flamme", "manesolvstav": "halvmane", "hjertestav": "rot",
	"vinterens_arkanstav": "isspir", "frostkrystallens_stav": "krystall", "nordlyssepteret": "nordlys",
	"askegloedens_stav": "flamme", "morkeglassets_stav": "hodeskalle", "stjernefallets_stav": "stjerne",
	"laerlingens_krystallstav": "krystall", "skumringsstaven": "halvmane", "gruvesmiens_krystallstav": "kule",
	"stjernefallsstaven": "stjerne",
	# Jeger
	"askebue": "kortbue", "seigtrebue": "langbue", "ulvehylsbue": "hornbue", "vindsangbue": "vingebue",
	"vintervindens_bue": "krystallbue", "isjegeren": "runebue", "den_hvite_orns_bue": "vingebue",
	"svovelbuen": "ildbue", "ildfuglens_bue": "vingebue", "himmelskytteren": "stjernebue",
	"greenvales_jaktbue": "recurve", "skogvokterens_bue": "langbue", "gruvesmiens_langbue": "stalbue",
	"skyggefallsbuen": "dragebue",
}

## Words in a name that decide the shape (checked in order).
const WEAPON_WORDS := [
	["dobbeløks", "dobbeloks"], ["øks", "stridsoks"], ["kløyver", "kloyver"], ["hammer", "stridshammer"],
	["knuser", "stridshammer"], ["kølle", "kolle"], ["kolbe", "stridskolbe"], ["morgenstjerne", "morgenstjerne"],
	["flamberge", "flamberge"], ["glefe", "glefe"], ["rune", "runeklinge"], ["drage", "drageklinge"],
	["stjerne", "stjerneklinge"], ["ild", "ildklinge"], ["glød", "ildklinge"],
]

const DEFAULT_WEAPON := {"kriger": "storsverd", "paladin": "langsverd", "magiker": "krystall", "jeger": "recurve"}
const ALL_WEAPONS := {
	"kriger": ["storsverd", "stridsoks", "stridshammer", "kloyver", "flamberge", "glefe", "runeklinge", "dobbeloks",
		"krumsverd", "kolle", "ildklinge", "drageklinge", "stjerneklinge"],
	"paladin": ["langsverd", "stridskolbe", "bredsverd", "morgenstjerne", "vingesverd", "krigshammer", "solklinge",
		"handoks", "korssverd", "ildsverd", "dragesverd", "stjernesverd"],
	"magiker": ["rot", "kule", "krystall", "hodeskalle", "isspir", "slange", "nordlys", "halvmane", "flamme",
		"glasspir", "sol", "drageskalle", "stjerne"],
	"jeger": ["kortbue", "recurve", "langbue", "hornbue", "krystallbue", "runebue", "vingebue", "beinbue", "stalbue",
		"glassbue", "ildbue", "dragebue", "stjernebue"],
}

## Armour and jewellery: designs per slot, picked by tier level (index into
## the list by level / 5) or by the id hash for other items.
const ARMOUR := {
	"helm": ["nesehjelm", "fullhjelm", "hornhjelm", "vingehjelm", "pigghjelm", "kronehjelm", "visirhjelm", "dragehjelm"],
	"hood": ["hette", "spisshatt", "pannebånd", "ulvehette", "fjærhatt", "kronehette", "maske"],
	"chest": ["brynje", "skjellbrynje", "våpenkjole", "piggplate", "ornat", "kjedebrynje"],
	"robe": ["kappe", "runekappe", "pelskappe", "stjernekappe", "bandkappe"],
	"vest": ["lærvest", "naglevest", "pelsvest", "skjellvest", "kappevest"],
	"amulet": ["skive", "dråpe", "stjerne", "tann", "halvmåne", "hodeskalle", "rune", "solhjul", "øye", "krystall"],
	"necklace": ["tann", "fjær", "dråpe", "klo", "halvmåne", "krystall", "rune"],
	"ring": ["stein", "dobbel", "krone", "slange", "krystall"],
	"shield": ["kite", "rund", "tårn", "heater", "solskjold", "pigg"],
}

const ARMOUR_BY_LEVEL := {
	"helm": {10: "nesehjelm", 15: "fullhjelm", 20: "hornhjelm", 25: "visirhjelm", 30: "vingehjelm", 35: "kronehjelm",
		40: "vingehjelm", 45: "pigghjelm", 50: "fullhjelm", 55: "pigghjelm", 60: "hornhjelm", 65: "dragehjelm",
		70: "kronehjelm"},
	"hood": {10: "hette", 15: "spisshatt", 20: "pannebånd", 25: "ulvehette", 30: "fjærhatt", 35: "kronehette",
		40: "spisshatt", 45: "maske", 50: "hette", 55: "maske", 60: "kronehette", 65: "ulvehette", 70: "kronehette"},
	"chest": {10: "kjedebrynje", 15: "brynje", 20: "våpenkjole", 25: "skjellbrynje", 30: "brynje", 35: "ornat",
		40: "våpenkjole", 45: "skjellbrynje", 50: "piggplate", 55: "piggplate", 60: "ornat", 65: "skjellbrynje",
		70: "ornat"},
	"robe": {10: "kappe", 15: "runekappe", 20: "bandkappe", 25: "pelskappe", 30: "pelskappe", 35: "runekappe",
		40: "stjernekappe", 45: "bandkappe", 50: "runekappe", 55: "kappe", 60: "stjernekappe", 65: "bandkappe",
		70: "stjernekappe"},
	"vest": {10: "lærvest", 15: "naglevest", 20: "kappevest", 25: "lærvest", 30: "pelsvest", 35: "skjellvest",
		40: "kappevest", 45: "naglevest", 50: "skjellvest", 55: "naglevest", 60: "kappevest", 65: "skjellvest",
		70: "kappevest"},
	"amulet": {10: "skive", 15: "tann", 20: "dråpe", 25: "rune", 30: "krystall", 35: "solhjul", 40: "stjerne",
		45: "hodeskalle", 50: "øye", 55: "halvmåne", 60: "solhjul", 65: "tann", 70: "stjerne"},
	"necklace": {10: "tann", 15: "fjær", 20: "klo", 25: "dråpe", 30: "krystall", 35: "rune", 40: "fjær",
		45: "klo", 50: "halvmåne", 55: "krystall", 60: "fjær", 65: "tann", 70: "halvmåne"},
	"ring": {10: "stein", 15: "dobbel", 20: "stein", 25: "slange", 30: "krystall", 35: "krone", 40: "krystall",
		45: "slange", 50: "dobbel", 55: "krystall", 60: "krone", 65: "slange", 70: "krone"},
	"shield": {10: "rund", 15: "heater", 20: "kite", 25: "rund", 30: "kite", 35: "tårn", 40: "solskjold",
		45: "pigg", 50: "heater", 55: "tårn", 60: "solskjold", 65: "pigg", 70: "solskjold"},
}


## The design of `item` (an item_data.gd), "" if the slot has no designs.
static func design_for(item: RefCounted) -> String:
	if item == null:
		return ""
	var cls := ""
	if not item.classes.is_empty():
		cls = str(item.classes[0])
	if str(item.category) == "vapen":
		return weapon_design(str(item.base_id if item.base_id != "" else item.id), str(item.display_name), cls,
			int(item.level_required))
	return armour_design(str(item.base_id if item.base_id != "" else item.id), str(item.icon), int(item.level_required))


static func weapon_design(id: String, name: String, cls: String, level: int) -> String:
	if WEAPON_BY_ID.has(id):
		return WEAPON_BY_ID[id]
	var tier := _tier_level(id)
	if tier > 0 and WEAPON_BY_LEVEL.has(cls) and (WEAPON_BY_LEVEL[cls] as Dictionary).has(tier):
		return WEAPON_BY_LEVEL[cls][tier]
	var options: Array = ALL_WEAPONS.get(cls, [])
	var lower := name.to_lower()
	for pair: Array in WEAPON_WORDS:
		if lower.contains(str(pair[0])) and pair[1] in options:
			return pair[1]
	if options.is_empty():
		return ""
	return options[absi(hash(id)) % options.size()] if level > 1 else DEFAULT_WEAPON.get(cls, "")


static func armour_design(id: String, icon: String, level: int) -> String:
	var key := icon
	if key == "crown":
		return "kronehjelm"
	if key == "pendant" or key == "relic" or key == "gem":
		key = "amulet"
	if not ARMOUR.has(key):
		return ""
	var tier := _tier_level(id)
	if tier > 0 and (ARMOUR_BY_LEVEL[key] as Dictionary).has(tier):
		return ARMOUR_BY_LEVEL[key][tier]
	var options: Array = ARMOUR[key]
	if level <= 2:
		return options[0]
	return options[absi(hash(id)) % options.size()]


## The level of tier gear ("kriger_hjelm_25" -> 25), else 0.
static func _tier_level(id: String) -> int:
	var parts := id.split("+")[0].split("_")
	if parts.size() == 3 and parts[0] in ["kriger", "paladin", "magiker", "jeger"] and parts[2].is_valid_int():
		return int(parts[2])
	return 0
