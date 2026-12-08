extends RefCounted
## Phase 10: specialisations ("retninger"). At level PATH_LEVEL every hero
## picks one of the two paths of their class. A path brings its own attacks
## (learned at the levels below, up to level 60) and a lasting bonus.
##
## Path attacks are ordinary skill_data.gd resources, built here from plain
## dictionaries and added to the class's `skills` (class_registry.gd), with
## `path` set so only heroes on that path learn them.
##
## Bonus ("bonus"):
##   stats    {stat: share}  more of a base stat (attack, defense, speed,
##                           max_health, max_mana), e.g. 0.06 = +6 %
##   effects  {effect: share} added to the gear effects (gear_catalog.gd:
##                           crit, magic, lifesteal, defense_pct, frost)

const SkillData := preload("res://scripts/data/skill_data.gd")

## The level where the hero chooses a path.
const PATH_LEVEL := 15

## Per class: [path, path] (the order shown in the choice panel).
const PATHS := {
	"kriger": [
		{"id": "berserker", "name": "Berserker", "color": "ff6a4a",
			"desc": "Raseri og blod. Hogger hardere, får fiendene til å blø og stjeler liv med hvert slag.",
			"bonus": {"stats": {"attack": 0.06}, "effects": {"lifesteal": 0.03}},
			"bonus_text": "+6 % angrep, 3 % livstyveri"},
		{"id": "jernvakt", "name": "Jernvakt", "color": "b8c4d0",
			"desc": "Et levende fjell. Tåler det andre ikke tåler, og knuser forsvaret til alt som står foran.",
			"bonus": {"stats": {"defense": 0.1, "max_health": 0.06}},
			"bonus_text": "+10 % forsvar, +6 % helse"},
	],
	"paladin": [
		{"id": "lysbaerer", "name": "Lysbærer", "color": "ffe9a0",
			"desc": "Bærer et lys som leger. Fornyer seg selv midt i kampen og holder ut lengst av alle.",
			"bonus": {"stats": {"max_health": 0.05, "max_mana": 0.1}},
			"bonus_text": "+5 % helse, +10 % mana"},
		{"id": "korsfarer", "name": "Korsfarer", "color": "ffb04a",
			"desc": "Hellig ild og dom. Brenner fiendene, slår dem i bakken og treffer oftere kritisk.",
			"bonus": {"stats": {"attack": 0.06}, "effects": {"crit": 0.03}},
			"bonus_text": "+6 % angrep, +3 % kritisk"},
	],
	"magiker": [
		{"id": "flammemester", "name": "Flammemester", "color": "ff8a3a",
			"desc": "Ild i alle former. Setter hele flokker i brann og gjør enorm magisk skade.",
			"bonus": {"effects": {"magic": 0.08}},
			"bonus_text": "+8 % magisk skade"},
		{"id": "frostvever", "name": "Frostvever", "color": "8fd3ff",
			"desc": "Is og kontroll. Gjør fiendene trege og sårbare, og beskytter seg bak et skjold av is.",
			"bonus": {"stats": {"defense": 0.08, "max_mana": 0.08}},
			"bonus_text": "+8 % forsvar, +8 % mana"},
	],
	"jeger": [
		{"id": "skarpskytter", "name": "Skarpskytter", "color": "ffe27a",
			"desc": "Ett skudd, én fiende. Fokuserer, finner svake punkter og treffer kritisk igjen og igjen.",
			"bonus": {"effects": {"crit": 0.06}},
			"bonus_text": "+6 % kritisk"},
		{"id": "villmarksjeger", "name": "Villmarksjeger", "color": "8be05a",
			"desc": "Gift og fart. Lynrask, forgifter hele flokker og lar fiendene blø ut.",
			"bonus": {"stats": {"speed": 0.08, "attack": 0.03}},
			"bonus_text": "+8 % fart, +3 % angrep"},
	],
}

## Path attacks: id -> fields of skill_data.gd ("lvl" = unlock level, "magic"
## = magic damage). Every path gets five, at levels 15, 25, 35, 45 and 60.
const SKILLS := {
	# --- Kriger: Berserker ---------------------------------------------------
	"blodhogg": {"path": "berserker", "name": "Blodhogg", "lvl": 15, "power": 1.35, "status": "blodning", "chance": 0.6,
		"effect": "power_strike", "desc": "Et dypt hogg som får fienden til å blø i flere turer."},
	"krigsrop": {"path": "berserker", "name": "Krigsrop", "lvl": 25, "power": 0.9, "self": "raseri",
		"effect": "stun_strike", "desc": "Et brøl som fyller deg med raseri: du slår hardere de neste turene."},
	"rasende_virvel": {"path": "berserker", "name": "Rasende virvel", "lvl": 35, "power": 0.85, "hits": 2, "aoe": true,
		"status": "blodning", "chance": 0.4, "effect": "whirlwind", "desc": "Du virvler gjennom flokken og river opp alle rundt deg."},
	"slakterhogg": {"path": "berserker", "name": "Slakterhogg", "lvl": 45, "power": 2.6, "crit": 0.15, "pierce": 0.3, "acc": 0.92,
		"effect": "power_strike", "desc": "Et brutalt hogg som går gjennom rustning og ofte treffer kritisk."},
	"jotnens_vrede": {"path": "berserker", "name": "Jotnens vrede", "lvl": 60, "power": 2.8, "aoe": true, "status": "sarbar", "chance": 0.5,
		"acc": 0.92, "effect": "earthquake", "desc": "Du slår sverdet i bakken så hele slagmarken rister. Fiendene blir sårbare."},
	# --- Kriger: Jernvakt ----------------------------------------------------
	"steinhud": {"path": "jernvakt", "name": "Steinhud", "lvl": 15, "power": 0.8, "self": "steinhud",
		"effect": "guard_strike", "desc": "Et kontrollert slag mens huden din hardner som stein."},
	"pansersprenger": {"path": "jernvakt", "name": "Pansersprenger", "lvl": 25, "power": 1.5, "status": "sarbar", "chance": 0.7,
		"effect": "armor_break", "desc": "Sprenger rustningen til fienden: den tar mer skade en stund."},
	"bakkestot": {"path": "jernvakt", "name": "Bakkestøt", "lvl": 35, "power": 1.0, "aoe": true, "status": "svekket", "chance": 0.5,
		"effect": "earthquake", "desc": "Et støt i bakken som rister alle fiendene og tapper dem for krefter."},
	"fjellets_ro": {"path": "jernvakt", "name": "Fjellets ro", "lvl": 45, "power": 1.0, "heal": 0.2, "self": "steinhud",
		"effect": "guard_strike", "desc": "Du puster ut, henter deg inn og står som et fjell."},
	"titanslag": {"path": "jernvakt", "name": "Titanslag", "lvl": 60, "power": 3.0, "stun": 0.35, "acc": 0.92,
		"effect": "stun_strike", "desc": "Et slag med hele kroppens tyngde. Fienden blir ofte lammet."},
	# --- Paladin: Lysbærer ---------------------------------------------------
	"fornyende_lys": {"path": "lysbaerer", "name": "Fornyende lys", "lvl": 15, "power": 1.0, "magic": true, "acc": 1.0, "self": "fornyelse",
		"effect": "healing_light", "desc": "Et lys som brenner fienden og fornyer deg i flere turer."},
	"lysvegg": {"path": "lysbaerer", "name": "Lysvegg", "lvl": 25, "power": 1.1, "magic": true, "aoe": true, "self": "steinhud", "self_turns": 2,
		"effect": "holy_light", "desc": "En vegg av lys som treffer alle fiendene og skjermer deg."},
	"velsignelse": {"path": "lysbaerer", "name": "Velsignelse", "lvl": 35, "power": 1.4, "magic": true, "heal": 0.25,
		"effect": "healing_light", "desc": "Et hellig slag som leger store sår."},
	"solstraale": {"path": "lysbaerer", "name": "Solstråle", "lvl": 45, "power": 2.3, "magic": true, "acc": 1.0, "status": "svekket", "chance": 0.5,
		"effect": "judgement", "desc": "En stråle av sollys som blender og svekker fienden."},
	"morgengry": {"path": "lysbaerer", "name": "Morgengry", "lvl": 60, "power": 2.5, "magic": true, "aoe": true, "heal": 0.2, "self": "fornyelse",
		"effect": "divine_wrath", "desc": "Daggry bryter fram over slagmarken: fiendene brenner, du blir fornyet."},
	# --- Paladin: Korsfarer --------------------------------------------------
	"hellig_ild": {"path": "korsfarer", "name": "Hellig ild", "lvl": 15, "power": 1.4, "magic": true, "status": "brann", "chance": 0.6,
		"effect": "smite", "desc": "Sverdet flammer opp i hellig ild og setter fienden i brann."},
	"dommens_hammer": {"path": "korsfarer", "name": "Dommens hammer", "lvl": 25, "power": 1.8, "stun": 0.3,
		"effect": "smite", "desc": "Et tungt slag fra oven som ofte lammer fienden."},
	"brennende_kors": {"path": "korsfarer", "name": "Brennende kors", "lvl": 35, "power": 1.3, "magic": true, "aoe": true, "status": "brann", "chance": 0.4,
		"effect": "holy_light", "desc": "Et kors av ild tegnes over fiendene og brenner dem alle."},
	"rettferdig_raseri": {"path": "korsfarer", "name": "Rettferdig raseri", "lvl": 45, "power": 2.0, "self": "raseri",
		"effect": "smite", "desc": "Et rasende slag som fyller deg med hellig vrede."},
	"himmelens_dom": {"path": "korsfarer", "name": "Himmelens dom", "lvl": 60, "power": 3.4, "magic": true, "acc": 1.0, "status": "sarbar", "chance": 0.5,
		"effect": "judgement", "desc": "Himmelen åpner seg og dømmer fienden. Den blir sårbar for alt som kommer."},
	# --- Magiker: Flammemester -----------------------------------------------
	"flammebolge": {"path": "flammemester", "name": "Flammebølge", "lvl": 15, "power": 1.2, "magic": true, "aoe": true, "status": "brann", "chance": 0.5,
		"effect": "fireball", "desc": "En bølge av ild som skyller over alle fiendene."},
	"glodende_sjel": {"path": "flammemester", "name": "Glødende sjel", "lvl": 25, "power": 1.0, "magic": true, "self": "fokus",
		"effect": "spark", "desc": "Gnister fra sjelen din: du ser hver svakhet og treffer oftere kritisk."},
	"inferno": {"path": "flammemester", "name": "Inferno", "lvl": 35, "power": 2.5, "magic": true, "status": "brann", "chance": 0.8,
		"effect": "fireball", "desc": "En søyle av ild som nesten alltid setter fienden i brann."},
	"askeregn": {"path": "flammemester", "name": "Askeregn", "lvl": 45, "power": 0.7, "hits": 3, "magic": true, "aoe": true, "status": "brann", "chance": 0.3,
		"effect": "meteor", "desc": "Glødende aske regner over alle fiendene, tre ganger."},
	"solstorm": {"path": "flammemester", "name": "Solstorm", "lvl": 60, "power": 3.6, "magic": true, "aoe": true, "status": "brann", "chance": 0.6, "acc": 0.92,
		"effect": "meteor", "desc": "En storm av ren ild. Ingenting står igjen."},
	# --- Magiker: Frostvever -------------------------------------------------
	"isskjold": {"path": "frostvever", "name": "Isskjold", "lvl": 15, "power": 0.9, "magic": true, "self": "steinhud",
		"effect": "frost", "desc": "En iskald bolt mens et skjold av is legger seg rundt deg."},
	"frostlenke": {"path": "frostvever", "name": "Frostlenke", "lvl": 25, "power": 1.4, "magic": true, "status": "frost", "chance": 0.8, "stun": 0.2,
		"effect": "frost", "desc": "Lenker av is binder fienden: den blir treg og kan bli lammet."},
	"snostorm": {"path": "frostvever", "name": "Snøstorm", "lvl": 35, "power": 0.9, "hits": 2, "magic": true, "aoe": true, "status": "frost", "chance": 0.6,
		"effect": "ice_storm", "desc": "En snøstorm som pisker alle fiendene og gjør dem trege."},
	"isspyd": {"path": "frostvever", "name": "Isspyd", "lvl": 45, "power": 2.3, "magic": true, "pierce": 0.4, "status": "sarbar", "chance": 0.5,
		"effect": "frost", "desc": "Et spyd av is som går gjennom forsvaret og gjør fienden sårbar."},
	"evig_vinter": {"path": "frostvever", "name": "Evig vinter", "lvl": 60, "power": 2.9, "magic": true, "aoe": true, "status": "frost", "chance": 0.8, "stun": 0.25,
		"effect": "ice_storm", "desc": "Vinteren senker seg over slagmarken. Fiendene fryser fast."},
	# --- Jeger: Skarpskytter -------------------------------------------------
	"falkeblikk": {"path": "skarpskytter", "name": "Falkeblikk", "lvl": 15, "power": 1.0, "acc": 1.0, "self": "fokus",
		"effect": "precise_shot", "desc": "Et rolig skudd mens du ser alt med falkens øyne: flere kritiske treff."},
	"hodeskudd": {"path": "skarpskytter", "name": "Hodeskudd", "lvl": 25, "power": 1.9, "acc": 1.0, "crit": 0.3,
		"effect": "precise_shot", "desc": "Rett mellom øynene. Treffer alltid og ofte kritisk."},
	"gjennomslag": {"path": "skarpskytter", "name": "Gjennomslag", "lvl": 35, "power": 1.6, "pierce": 0.6, "status": "sarbar", "chance": 0.6,
		"effect": "pierce_shot", "desc": "En pil som går gjennom rustningen og gjør fienden sårbar."},
	"tredobbelt_skudd": {"path": "skarpskytter", "name": "Tredobbelt skudd", "lvl": 45, "power": 0.85, "hits": 3, "crit": 0.1,
		"effect": "quick_shot", "desc": "Tre piler så raskt at de treffer nesten samtidig."},
	"stjerneskudd": {"path": "skarpskytter", "name": "Stjerneskudd", "lvl": 60, "power": 3.8, "acc": 2.0, "crit": 0.3,
		"effect": "dragon_arrow", "desc": "En pil som lyser som en stjerne. Den bommer aldri."},
	# --- Jeger: Villmarksjeger -----------------------------------------------
	"giftpil": {"path": "villmarksjeger", "name": "Giftpil", "lvl": 15, "power": 1.2, "status": "gift", "chance": 0.7,
		"effect": "snare_shot", "desc": "En pil dyppet i slangegift. Fienden tar skade i flere turer."},
	"villmarkens_hast": {"path": "villmarksjeger", "name": "Villmarkens hast", "lvl": 25, "power": 0.9, "self": "hast",
		"effect": "quick_shot", "desc": "Et kjapt skudd, og du blir rask som en rev."},
	"giftregn": {"path": "villmarksjeger", "name": "Giftregn", "lvl": 35, "power": 0.8, "hits": 2, "aoe": true, "status": "gift", "chance": 0.5,
		"effect": "volley", "desc": "Giftige piler regner over hele flokken."},
	"rivende_pil": {"path": "villmarksjeger", "name": "Rivende pil", "lvl": 45, "power": 1.8, "status": "blodning", "chance": 0.7,
		"effect": "pierce_shot", "desc": "En pil med mothaker som river opp sår som blør."},
	"naturens_vrede": {"path": "villmarksjeger", "name": "Naturens vrede", "lvl": 60, "power": 2.9, "aoe": true, "status": "gift", "chance": 0.6, "acc": 0.92,
		"effect": "volley", "desc": "Hele skogen slår tilbake. Alle fiendene treffes og forgiftes."},
}

static var _built: Dictionary = {}


static func paths_of(class_id: String) -> Array:
	return PATHS.get(class_id, [])


static func find_path(path_id: String) -> Dictionary:
	for list: Array in PATHS.values():
		for p: Dictionary in list:
			if p["id"] == path_id:
				return p
	return {}


static func class_of_path(path_id: String) -> String:
	for cls: String in PATHS:
		for p: Dictionary in PATHS[cls]:
			if p["id"] == path_id:
				return cls
	return ""


## The attacks of every path of `class_id` as skill resources (built once).
static func skills_for_class(class_id: String) -> Array[Resource]:
	var out: Array[Resource] = []
	for p: Dictionary in paths_of(class_id):
		out.append_array(skills_for_path(str(p["id"])))
	return out


static func skills_for_path(path_id: String) -> Array[Resource]:
	var out: Array[Resource] = []
	for id: String in SKILLS:
		if SKILLS[id]["path"] == path_id:
			out.append(skill(id))
	out.sort_custom(func(a: Resource, b: Resource) -> bool: return int(a.unlock_level) < int(b.unlock_level))
	return out


static func skill(id: String) -> Resource:
	if _built.has(id):
		return _built[id]
	if not SKILLS.has(id):
		return null
	var d: Dictionary = SKILLS[id]
	var s: Resource = SkillData.new()
	s.id = id
	s.display_name = str(d["name"])
	s.description = str(d.get("desc", ""))
	s.unlock_level = int(d["lvl"])
	s.power = float(d["power"])
	s.hits = int(d.get("hits", 1))
	s.damage_type = SkillData.DamageType.MAGIC if d.get("magic", false) else SkillData.DamageType.PHYSICAL
	s.accuracy = float(d.get("acc", 0.95))
	s.crit_bonus = float(d.get("crit", 0.0))
	s.defense_ignore = float(d.get("pierce", 0.0))
	s.heal_percent = float(d.get("heal", 0.0))
	s.stun_chance = float(d.get("stun", 0.0))
	s.aoe = bool(d.get("aoe", false))
	s.status = str(d.get("status", ""))
	s.status_chance = float(d.get("chance", 0.0))
	s.status_turns = int(d.get("turns", 0))
	s.self_status = str(d.get("self", ""))
	s.self_status_turns = int(d.get("self_turns", 0))
	s.effect = str(d.get("effect", "attack"))
	s.path = str(d["path"])
	_built[id] = s
	return s
