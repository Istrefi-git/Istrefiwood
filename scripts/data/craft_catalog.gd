extends RefCounted
## Crafting (phase 7): every recipe and the gear that only crafting makes.
## All data: add a recipe by adding an entry, no game code changes needed.
##
## Recipe keys:
##   result, count     the item made and how many
##   station           "smed" (weapons, armour, accessories, metal) or
##                     "alkymist" (potions, elixirs, essences)
##   group             the tab it is shown under (GROUPS)
##   level             the level the hero needs to make it
##   materials         {item id: count}
##   gold              gold it costs
##   unlock            how it is learned:
##                       {"type": "level"}                  known from the start
##                       {"type": "quest", "quest": id}     handing in that quest
##                       {"type": "boss", "monster": id}    beating that boss
##                       {"type": "chest"}                  a scroll found in chests
##                       {"type": "shop", "shop": id}       a scroll bought there
##                     "book": the scroll teaches every recipe of the same book
##
## Crafted gear (CRAFTED) takes its stats from gear_budget.gd like the rest
## of the gear, and is "no_drop": it only comes from the smith.
## Scroll items "oppskrift_<recipe or book id>" are built here too.

const GearBudget := preload("res://scripts/data/gear_budget.gd")
const GearCatalog := preload("res://scripts/data/gear_catalog.gd")

## Tabs in the crafting window, in order: [id, name, station].
const GROUPS := [
	["vapen", "Våpen", "smed"],
	["brystpanser", "Rustning", "smed"],
	["hjelm", "Hjelmer", "smed"],
	["bukser", "Bukser", "smed"],
	["hansker", "Hansker", "smed"],
	["stovler", "Støvler", "smed"],
	["skjold", "Skjold", "smed"],
	["tilbehor", "Amuletter", "smed"],
	["ring", "Ringer", "smed"],
	["materiale", "Smelting", "smed"],
	["helsedrikk", "Helsedrikker", "alkymist"],
	["manadrikk", "Manadrikker", "alkymist"],
	["eliksir", "Eliksirer", "alkymist"],
	["essens", "Essenser", "alkymist"],
]

## Recipe books: one scroll teaches all their recipes.
const BOOKS := {
	"brages_smiebok": {"name": "Brages smiebok", "rarity": 3, "value": 1500,
		"desc": "Brages egne tegninger av rustninger for nordens hardeste vintre. Én for hver klasse."},
	"solveigs_eliksirbok": {"name": "Solveigs eliksirbok", "rarity": 2, "value": 600,
		"desc": "Notater i Solveigs pene håndskrift: de sterke eliksirene, trinn for trinn."},
}

## Hand-made crafted gear: id -> {class ("" = all), slot, level, rarity,
## name, desc, color, focus, effects}.
const CRAFTED := {
	# --- Nivå 10: Greenvales håndverk (sjeldent) ---
	"greenvales_stalsverd": {"class": "kriger", "slot": "vapen", "level": 10, "rarity": 2,
		"name": "Greenvales stålsverd", "color": "d8dee6", "focus": {"attack": 1.05},
		"desc": "Halvards stolthet: et tohåndssverd av ulvetann-herdet stål med en blå krystall i hjaltet."},
	"greenvales_jaktbue": {"class": "jeger", "slot": "vapen", "level": 10, "rarity": 2,
		"name": "Greenvales jaktbue", "color": "b07a45", "focus": {"speed": 1.2},
		"desc": "Lett ask, ulvepels på grepet og en krystall som hjelper pilen å finne veien."},
	"laerlingens_krystallstav": {"class": "magiker", "slot": "vapen", "level": 10, "rarity": 2,
		"name": "Lærlingens krystallstav", "color": "8fd0ff", "focus": {"max_mana": 1.1},
		"desc": "Tre magiske krystaller holdt på plass av jernbånd og runestøv. Summer når du tenker."},
	"greenvales_vaktklinge": {"class": "paladin", "slot": "vapen", "level": 10, "rarity": 2,
		"name": "Greenvales vaktklinge", "color": "f0e6c0", "focus": {"defense": 1.2},
		"desc": "Et langsverd smidd for vaktene ved porten. Klingen lyser svakt når fare er nær."},
	# --- Nivå 15: episke våpen ---
	"ulvebanerens_storsverd": {"class": "kriger", "slot": "vapen", "level": 15, "rarity": 3,
		"name": "Ulvebanerens storsverd", "color": "e6ecf2", "focus": {"attack": 1.08}, "effects": {"vs": {"beist": 0.1}},
		"desc": "Eggen er tagget som en ulvekjeft. Ulvene i dalen lærer fort å holde seg unna."},
	"skogvokterens_bue": {"class": "jeger", "slot": "vapen", "level": 15, "rarity": 3,
		"name": "Skogvokterens bue", "color": "7dbb5a", "focus": {"attack": 1.06, "speed": 1.3}, "effects": {"crit": 0.04},
		"desc": "Spent med ulvepels og forsterket stål, laget etter mønster fra Skogvokterens egne grener."},
	"skumringsstaven": {"class": "magiker", "slot": "vapen", "level": 15, "rarity": 3,
		"name": "Skumringsstaven", "color": "a08aff", "focus": {"max_mana": 1.15}, "effects": {"magic": 0.06},
		"desc": "Krystallen i toppen er mørk som skumringen og lysner bare når du kaster magi."},
	"greenvales_hellige_klinge": {"class": "paladin", "slot": "vapen", "level": 15, "rarity": 3,
		"name": "Greenvales hellige klinge", "color": "fff1b8", "focus": {"attack": 1.04, "defense": 1.2},
		"effects": {"lifesteal": 0.03},
		"desc": "Velsignet ved Hjertesteinen med en bit av en falt fiendes kraft i hjaltet."},
	# --- Nivå 25: Gruvesmiens våpen (episke) ---
	"gruvesmiens_storsverd": {"class": "kriger", "slot": "vapen", "level": 25, "rarity": 3,
		"name": "Gruvesmiens storsverd", "color": "e0a050", "focus": {"attack": 1.1}, "effects": {"crit": 0.04},
		"desc": "Smidd i varmen fra gruvens dypeste ovn. Det gløder fortsatt i eggen."},
	"gruvesmiens_langbue": {"class": "jeger", "slot": "vapen", "level": 25, "rarity": 3,
		"name": "Gruvesmiens langbue", "color": "c88a4a", "focus": {"attack": 1.06, "speed": 1.3}, "effects": {"crit": 0.05},
		"desc": "Buearmer av mystisk skinn spent over et stålhjerte. Pilene slår som hammerslag."},
	"gruvesmiens_krystallstav": {"class": "magiker", "slot": "vapen", "level": 25, "rarity": 3,
		"name": "Gruvesmiens krystallstav", "color": "ffb070", "focus": {"max_mana": 1.15}, "effects": {"magic": 0.08},
		"desc": "En glødende krystall fra gruvens dyp, fattet i stål. Den er varm som et bål."},
	"gruvesmiens_langsverd": {"class": "paladin", "slot": "vapen", "level": 25, "rarity": 3,
		"name": "Gruvesmiens langsverd", "color": "f0c080", "focus": {"attack": 1.04, "defense": 1.2},
		"effects": {"lifesteal": 0.04},
		"desc": "Et ærlig sverd fra gruvesmien, velsignet så det ikke ruster i mørket."},
	# --- Nivå 38: legendariske våpen ---
	"vokterbane": {"class": "kriger", "slot": "vapen", "level": 38, "rarity": 4,
		"name": "Vokterbane", "color": "ffd08a", "focus": {"attack": 1.12, "max_health": 1.3},
		"effects": {"crit": 0.07, "vs": {"konstrukt": 0.12}},
		"desc": "Smidd av legendariske metallfragmenter. Steinvoktere sprekker når det treffer."},
	"skyggefallsbuen": {"class": "jeger", "slot": "vapen", "level": 38, "rarity": 4,
		"name": "Skyggefallsbuen", "color": "b8a0ff", "focus": {"attack": 1.12, "speed": 1.4},
		"effects": {"crit": 0.09, "vs": {"and": 0.12}},
		"desc": "Pilene den skyter, kaster ingen skygge og treffer ånder like godt som kjøtt."},
	"stjernefallsstaven": {"class": "magiker", "slot": "vapen", "level": 38, "rarity": 4,
		"name": "Stjernefallsstaven", "color": "a0f0ff", "focus": {"max_mana": 1.25, "attack": 1.05},
		"effects": {"magic": 0.16, "crit": 0.03},
		"desc": "En eldgammel krystall som en gang falt fra himmelen, båret av magisk essens."},
	"lysbringeren": {"class": "paladin", "slot": "vapen", "level": 38, "rarity": 4,
		"name": "Lysbringeren", "color": "fff6d0", "focus": {"attack": 1.1, "defense": 1.25},
		"effects": {"lifesteal": 0.08, "vs": {"vandod": 0.12}},
		"desc": "Klingen lyser som morgenen. De vandøde viker før den er trukket helt."},
	# --- Tilbehør for alle ---
	"krystallring": {"class": "", "slot": "ring", "level": 14, "rarity": 2,
		"name": "Krystallring", "color": "7ac8ff", "focus": {"max_mana": 1.2},
		"desc": "En jernring med en liten magisk krystall. Den kribler når du er i fare."},
	"runeamulett": {"class": "", "slot": "tilbehor", "level": 24, "rarity": 3,
		"name": "Runeamulett", "color": "b0ffd8", "effects": {"defense_pct": 0.05},
		"desc": "Runestøv brent inn i mystisk skinn. Runene lyser når et slag er på vei."},
	"relikvieringen": {"class": "", "slot": "ring", "level": 38, "rarity": 4,
		"name": "Relikvieringen", "color": "ffcc66", "focus": {"max_health": 1.3},
		"effects": {"lifesteal": 0.04, "crit": 0.04},
		"desc": "Bossrelikvier og legendarisk metall, smidd sammen til én ring. Den banker som et hjerte."},
}

## Armour sets made by the smiths: [id prefix, name word, level, rarity,
## colour, desc, unlock, gold].
const ARMOUR_LINES := [
	["halvards", "Halvards", 12, 2, "c9a070",
		"Smidd av Smed Halvard i Greenvale: solid, ærlig arbeid som tåler mye juling.",
		{"type": "level"}, 1.0],
	["brages", "Brages", 32, 3, "9fc8e8",
		"Fra Brages smie i Frostheim: herdet i snø og ild, laget for nordens kaldeste vintre.",
		{"type": "shop", "shop": "frostheim_smed", "book": "brages_smiebok"}, 1.0],
]
const ARMOUR_SLOTS := ["hjelm", "brystpanser", "bukser", "hansker", "stovler", "skjold"]
## Material weight per slot (share of a chest piece).
const SLOT_WEIGHT := {"brystpanser": 1.0, "hjelm": 0.7, "bukser": 0.8, "hansker": 0.6, "stovler": 0.6, "skjold": 0.9}

static var _recipes: Dictionary = {}
static var _items: Dictionary = {}


# -----------------------------------------------------------------------------
# Recipes
# -----------------------------------------------------------------------------

static func recipes() -> Dictionary:
	if not _recipes.is_empty():
		return _recipes
	var r := {}
	var lvl := {"type": "level"}
	# Weapons.
	_gear(r, "greenvales_stalsverd", {"jernmalm": 5, "ulvetann": 3, "magisk_krystall": 1}, 120, lvl)
	_gear(r, "greenvales_jaktbue", {"treverk": 4, "ulveskinn": 3, "magisk_krystall": 1}, 120, lvl)
	_gear(r, "laerlingens_krystallstav", {"jernmalm": 4, "magisk_krystall": 3, "gammelt_runestov": 1}, 120, lvl)
	_gear(r, "greenvales_vaktklinge", {"jernmalm": 5, "laer": 2, "magisk_krystall": 1}, 120, lvl)
	_gear(r, "ulvebanerens_storsverd", {"forsterket_stal": 5, "ulvetann": 4, "magisk_krystall": 2}, 350,
		{"type": "shop", "shop": "greenvale_smed"})
	_gear(r, "skogvokterens_bue", {"ulveskinn": 5, "forsterket_stal": 3, "magisk_krystall": 2}, 350,
		{"type": "boss", "monster": "skogvokter"})
	_gear(r, "skumringsstaven", {"magisk_krystall": 4, "gammelt_runestov": 2, "forsterket_stal": 2}, 350,
		{"type": "chest"})
	_gear(r, "greenvales_hellige_klinge", {"forsterket_stal": 5, "magisk_krystall": 2, "bossrelikvie": 1}, 350,
		{"type": "quest", "quest": "skogens_vokter"})
	var mine := {"type": "boss", "monster": "gruvens_herre"}
	_gear(r, "gruvesmiens_storsverd", {"forsterket_stal": 6, "magisk_krystall": 3, "bossrelikvie": 1}, 900, mine)
	_gear(r, "gruvesmiens_langbue", {"forsterket_stal": 4, "mystisk_skinn": 3, "magisk_krystall": 2, "bossrelikvie": 1}, 900, mine)
	_gear(r, "gruvesmiens_krystallstav", {"magisk_krystall": 5, "gammelt_runestov": 3, "bossrelikvie": 1}, 900, mine)
	_gear(r, "gruvesmiens_langsverd", {"forsterket_stal": 6, "magisk_krystall": 2, "bossrelikvie": 1}, 900, mine)
	var fallen := {"type": "boss", "monster": "den_falne_vokteren"}
	var legend := {"legendariske_metallfragmenter": 3, "eldgammel_krystall": 2, "magisk_essens": 2, "bossrelikvie": 2}
	for id: String in ["vokterbane", "skyggefallsbuen", "stjernefallsstaven", "lysbringeren"]:
		_gear(r, id, legend, 3000, fallen)
	# Accessories.
	_gear(r, "krystallring", {"magisk_krystall": 2, "jernmalm": 3}, 90, lvl)
	_gear(r, "runeamulett", {"gammelt_runestov": 3, "magisk_krystall": 2, "mystisk_skinn": 1}, 400, {"type": "chest"})
	_gear(r, "relikvieringen", {"legendariske_metallfragmenter": 3, "bossrelikvie": 2, "eldgammel_krystall": 1,
		"magisk_essens": 1}, 2500, fallen)
	# Armour lines.
	for line: Array in ARMOUR_LINES:
		for class_id: String in GearCatalog.CLASS_GEAR:
			for slot: String in ARMOUR_SLOTS:
				if not GearCatalog.CLASS_GEAR[class_id].has(slot):
					continue
				var id := "%s_%s_%s" % [line[0], class_id, slot]
				_gear(r, id, _armour_materials(class_id, slot, int(line[2])),
					roundi(float(SLOT_WEIGHT[slot]) * (60.0 + 9.0 * int(line[2])) / 5.0) * 5, line[6])

	# Smelting and refining at the smith.
	_make(r, "smelt_forsterket_stal", "forsterket_stal", 1, "smed", "materiale", 5,
		{"jernmalm": 4, "treverk": 1}, 25, lvl)
	_make(r, "smelt_legendariske_fragmenter", "legendariske_metallfragmenter", 1, "smed", "materiale", 35,
		{"bossrelikvie": 2, "forsterket_stal": 3, "eldgammel_krystall": 1}, 300, lvl)

	# The alchemist.
	_make(r, "brygg_helsedrikk", "helsedrikk", 2, "alkymist", "helsedrikk", 1, {"treverk": 1, "ulvetann": 1}, 5, lvl)
	_make(r, "brygg_helsedrikk_stor", "helsedrikk_stor", 1, "alkymist", "helsedrikk", 10,
		{"helsedrikk": 2, "ulvetann": 1, "treverk": 1}, 20, lvl)
	_make(r, "brygg_helsedrikk_overlegen", "helsedrikk_overlegen", 1, "alkymist", "helsedrikk", 25,
		{"helsedrikk_stor": 2, "magisk_krystall": 1}, 50, lvl)
	_make(r, "brygg_manadrikk", "manadrikk", 3, "alkymist", "manadrikk", 1, {"magisk_krystall": 1, "treverk": 1}, 5, lvl)
	_make(r, "brygg_manadrikk_stor", "manadrikk_stor", 1, "alkymist", "manadrikk", 10,
		{"manadrikk": 2, "gammelt_runestov": 1}, 20, lvl)
	_make(r, "brygg_manadrikk_overlegen", "manadrikk_overlegen", 1, "alkymist", "manadrikk", 25,
		{"manadrikk_stor": 2, "magisk_krystall": 1}, 50, lvl)
	_make(r, "brygg_styrkeeliksir", "styrkeeliksir", 1, "alkymist", "eliksir", 5, {"ulvetann": 2, "goblinore": 1}, 20, lvl)
	_make(r, "brygg_jerneliksir", "jerneliksir", 1, "alkymist", "eliksir", 5, {"jernmalm": 2, "laer": 1}, 20, lvl)
	_make(r, "brygg_vindeliksir", "vindeliksir", 1, "alkymist", "eliksir", 5, {"ulveskinn": 2, "treverk": 1}, 20, lvl)
	var book := {"type": "shop", "shop": "frostheim_alkymist", "book": "solveigs_eliksirbok"}
	_make(r, "brygg_sterk_styrkeeliksir", "sterk_styrkeeliksir", 1, "alkymist", "eliksir", 20,
		{"styrkeeliksir": 2, "forsterket_stal": 1}, 60, book)
	_make(r, "brygg_sterk_jerneliksir", "sterk_jerneliksir", 1, "alkymist", "eliksir", 20,
		{"jerneliksir": 2, "forsterket_stal": 1}, 60, book)
	_make(r, "brygg_sterk_vindeliksir", "sterk_vindeliksir", 1, "alkymist", "eliksir", 20,
		{"vindeliksir": 2, "magisk_krystall": 1}, 60, book)
	_make(r, "destiller_magisk_krystall", "magisk_krystall", 1, "alkymist", "essens", 20, {"andestov": 3}, 15, lvl)
	_make(r, "destiller_iskrystall", "magisk_krystall", 1, "alkymist", "essens", 25, {"iskrystall": 3}, 15, lvl)
	_make(r, "knus_runestein", "gammelt_runestov", 2, "alkymist", "essens", 20, {"runestein": 1}, 20, lvl)
	_make(r, "brygg_magisk_essens", "magisk_essens", 1, "alkymist", "essens", 25,
		{"magisk_krystall": 3, "gammelt_runestov": 2}, 120, lvl)
	_make(r, "brygg_eldgammel_krystall", "eldgammel_krystall", 1, "alkymist", "essens", 30,
		{"magisk_krystall": 4, "magisk_essens": 1}, 200, lvl)
	_recipes = r
	return _recipes


static func _gear(r: Dictionary, item_id: String, materials: Dictionary, gold: int, unlock: Dictionary) -> void:
	var d: Dictionary = items()[item_id]
	_make(r, "smi_" + item_id, item_id, 1, "smed", str(d["cat"]), int(d["level"]), materials, gold, unlock)


static func _make(r: Dictionary, id: String, result: String, count: int, station: String, group: String,
		level: int, materials: Dictionary, gold: int, unlock: Dictionary) -> void:
	r[id] = {"result": result, "count": count, "station": station, "group": group, "level": level,
		"materials": materials.duplicate(), "gold": gold, "unlock": unlock.duplicate()}


## Materials of an armour piece from a smith's line.
static func _armour_materials(class_id: String, slot: String, level: int) -> Dictionary:
	var w := float(SLOT_WEIGHT[slot])
	var heavy := class_id in ["kriger", "paladin"]
	var out := {}
	if level < 20:
		out["jernmalm" if heavy else "laer"] = maxi(2, roundi(5 * w))
		match class_id:
			"jeger":
				out["ulveskinn"] = maxi(1, roundi(3 * w))
			"magiker":
				out["magisk_krystall"] = 1
			_:
				out["laer"] = maxi(1, roundi(2 * w))
	else:
		out["forsterket_stal" if heavy else "mystisk_skinn"] = maxi(2, roundi(4 * w))
		out["magisk_krystall"] = maxi(1, roundi(2 * w))
		if slot == "brystpanser" or slot == "skjold":
			out["eldgammel_krystall"] = 1
		else:
			out["gammelt_runestov"] = 1
	return out


static func find(recipe_id: String) -> Dictionary:
	return recipes().get(recipe_id, {})


static func exists(recipe_id: String) -> bool:
	return recipes().has(recipe_id)


## Recipe ids of a station (optionally one group), sorted by level then name.
static func for_station(station: String, group: String = "") -> Array[String]:
	var out: Array[String] = []
	for id: String in recipes():
		var rec: Dictionary = recipes()[id]
		if rec["station"] == station and (group == "" or rec["group"] == group):
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool:
		var ra: Dictionary = recipes()[a]
		var rb: Dictionary = recipes()[b]
		if int(ra["level"]) != int(rb["level"]):
			return int(ra["level"]) < int(rb["level"])
		return a < b)
	return out


## Recipes taught by a scroll item ("oppskrift_<id>"): a recipe or a book.
static func taught_by(key: String) -> Array[String]:
	var out: Array[String] = []
	if exists(key):
		out.append(key)
		return out
	for id: String in recipes():
		if str(recipes()[id]["unlock"].get("book", "")) == key:
			out.append(id)
	return out


## The scroll item id that teaches a recipe ("" if it is not learned from a scroll).
static func scroll_for(recipe_id: String) -> String:
	var u: Dictionary = find(recipe_id).get("unlock", {})
	if u.has("book"):
		return "oppskrift_" + str(u["book"])
	if str(u.get("type", "")) in ["chest", "shop"]:
		return "oppskrift_" + recipe_id
	return ""


# -----------------------------------------------------------------------------
# Items: crafted gear and recipe scrolls
# -----------------------------------------------------------------------------

static func items() -> Dictionary:
	if not _items.is_empty():
		return _items
	var out := {}
	for id: String in CRAFTED:
		out[id] = _crafted(CRAFTED[id])
	for line: Array in ARMOUR_LINES:
		for class_id: String in GearCatalog.CLASS_GEAR:
			var gear: Dictionary = GearCatalog.CLASS_GEAR[class_id]
			for slot: String in ARMOUR_SLOTS:
				if not gear.has(slot):
					continue
				var d := _crafted({"class": class_id, "slot": slot, "level": line[2], "rarity": line[3],
					"name": "%s %s" % [line[1], gear[slot][0]], "color": line[4], "desc": line[5]})
				out["%s_%s_%s" % [line[0], class_id, slot]] = d
	_items = out
	# Scrolls need the recipe list, which needs the gear above.
	for id: String in BOOKS:
		var b: Dictionary = BOOKS[id]
		out["oppskrift_" + id] = {"name": b["name"], "cat": "oppskrift", "rarity": b["rarity"], "stack": 1,
			"value": b["value"], "use": "recipe", "recipe": id, "icon": "scroll", "color": "e8d8a8", "desc": b["desc"]}
	for rid: String in recipes():
		var rec: Dictionary = recipes()[rid]
		var u: Dictionary = rec["unlock"]
		if u.has("book") or not str(u.get("type", "")) in ["chest", "shop"]:
			continue
		var made: Dictionary = out.get(str(rec["result"]), {})
		var rarity := int(made.get("rarity", 1))
		out["oppskrift_" + rid] = {"name": "Oppskrift: %s" % str(made.get("name", rec["result"])), "cat": "oppskrift",
			"rarity": rarity, "stack": 1, "value": 150 + 40 * int(rec["level"]), "use": "recipe", "recipe": rid,
			"icon": "scroll", "color": "e8d8a8",
			"desc": "En sammenrullet tegning med smedens notater. Les den for å lære å lage %s." % str(made.get("name", ""))}
	return _items


static func _crafted(c: Dictionary) -> Dictionary:
	var class_id := str(c["class"])
	var slot := str(c["slot"])
	var level := int(c["level"])
	var rarity := int(c["rarity"])
	var focus: Dictionary = c.get("focus", {})
	var stats := {}
	var classes: Array = []
	var gtype := ""
	var icon := ""
	if class_id == "":
		# Accessories for everyone: the average of the four classes.
		var sum := {}
		for cid: String in GearCatalog.CLASS_GEAR:
			var p := GearBudget.piece(cid, slot, level, rarity, focus)
			for k: String in p:
				sum[k] = float(sum.get(k, 0.0)) + float(p[k]) / 4.0
		for k: String in sum:
			if roundi(sum[k]) >= 1:
				stats[k] = roundi(sum[k])
		gtype = "Ring" if str(c["name"]).ends_with("ring") or str(c["name"]).ends_with("ringen") else "Amulett"
		icon = "ring" if gtype == "Ring" else "amulet"
	else:
		stats = GearBudget.piece(class_id, slot, level, rarity, focus)
		classes = [class_id]
		var g: Array = GearCatalog.CLASS_GEAR[class_id][slot]
		gtype = str(g[1])
		icon = str(g[2])
	return {"name": c["name"], "cat": slot, "rarity": rarity, "level": level, "classes": classes, "type": gtype,
		"stats": stats, "value": GearCatalog._value(slot, level, rarity), "icon": icon, "color": c["color"],
		"desc": c["desc"], "effects": (c.get("effects", {}) as Dictionary).duplicate(true), "no_drop": true,
		"crafted": true}


## Display name of a recipe's group tab.
static func group_name(group: String) -> String:
	for g: Array in GROUPS:
		if g[0] == group:
			return str(g[1])
	return group
