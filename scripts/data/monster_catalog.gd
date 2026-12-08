extends RefCounted
## The monsters of phase 6 as plain data (the phase 1-5 monsters still live
## in res://data/monsters/*.tres). monster_registry.gd turns each entry
## into a monster_data.gd resource.
##
## Strength is NOT written per monster: monster_curve.gd gives a standard
## monster for every level, and each entry only says how it differs:
##   mult: {hp, atk, def, spd, xp}  (1.0 = standard; missing = 1.0)
## so a level-27 Frostulv is always a level-27 Frostulv, wherever it stands.
## The level itself comes from the area (area_catalog.gd encounters).
##
## Other keys:
##   name, desc, family (see FAMILY_NAMES), model (monster_data.gd Model),
##   look (colours and parts for monster_model.gd), scale, boss,
##   potion [chance, count], respawn (seconds), actions (see _a()),
##   loot {gold (x standard gold), drops [{item, chance, count}],
##         gear {chance, rarity weights [vanlig .. mytisk]}},
##   boss_rules (phases, shields, summons: see battle_controller.gd).

## Monster families: gear can do extra damage to a family (item effects).
const FAMILY_NAMES := {
	"beist": "Beist",
	"goblin": "Goblin",
	"menneske": "Menneske",
	"vandod": "Vandød",
	"and": "Ånd",
	"konstrukt": "Konstrukt",
	"kjempe": "Kjempe",
	"drage": "Drage",
}

static var _all: Dictionary = {}


## One monster attack. `o` may hold: hits, acc, crit, weight, enrage, cd,
## min_round, charge (message), heal, magic, element, aoe.
static func _a(id: String, name: String, msg: String, power: float, style: String, o: Dictionary = {}) -> Dictionary:
	var d := {"id": id, "name": name, "msg": msg, "power": power, "style": style}
	d.merge(o)
	return d


static func all() -> Dictionary:
	if not _all.is_empty():
		return _all
	var M := {}

	# =====================================================================
	# Ravnedalen (Greenvale, level 10-19)
	# =====================================================================
	M["rover"] = {"name": "Røver", "family": "menneske", "model": "HUMANOID",
		"desc": "En lovløs som har gjemt seg i Ravnedalen. Bærer kniv, lue og et grådig blikk.",
		"look": {"armor": 2, "headgear": 2, "weapon": 3, "cape": true, "bulk": 1.0,
			"primary": "5a4a3a", "secondary": "3a2a20", "accent": "a08050", "cape_color": "4a3a2a",
			"skin": "d9a07a", "hair": "3a2a1a", "aura": "c08050"},
		"mult": {"hp": 0.95, "atk": 1.0, "def": 0.9, "spd": 1.1},
		"actions": [
			_a("kniv", "Knivstikk", "%s stikker etter deg med kniven!", 1.0, "slash", {"weight": 60}),
			_a("lurehogg", "Lurehogg", "%s finter og hugger lavt!", 1.45, "heavy_slash", {"weight": 25, "crit": 0.15, "cd": 2, "status": ["blodning", 0.35]}),
			_a("sandkast", "Skittent triks", "%s kaster sand og slår mens du blunker!", 0.7, "claws", {"hits": 2, "weight": 15, "cd": 2}),
		],
		"potion": [0.3, 1],
		"loot": {"gold": 1.6, "drops": [{"item": "rovermerke", "chance": 0.6}, {"item": "manadrikk", "chance": 0.1}],
			"gear": {"chance": 0.12, "rarity": [50, 35, 12, 3]}},
	}
	M["goblinsjaman"] = {"name": "Goblinsjaman", "family": "goblin", "model": "GOBLIN",
		"desc": "En gammel goblin med fjærmaske og beinstav. Kaster forbannelser med hes stemme.",
		"look": {"skin": "6e9a4a", "cloth": "5a3a6a", "eye": "ff7af0", "staff": true, "mask": true},
		"mult": {"hp": 0.8, "atk": 1.1, "def": 0.8, "xp": 1.05},
		"actions": [
			_a("forbannelse", "Forbannelse", "%s spytter en grønn forbannelse!", 1.0, "spell", {"weight": 55, "magic": true, "element": "gift", "status": ["svekket", 0.3]}),
			_a("stavslag", "Stavslag", "%s slår med beinstaven!", 0.8, "slash", {"weight": 25}),
			_a("helbred", "Mørk helbredelse", "%s mumler og sårene lukker seg!", 0.4, "spell", {"weight": 20, "heal": 0.12, "cd": 3, "magic": true}),
		],
		"potion": [0.25, 1],
		"loot": {"gold": 1.1, "drops": [{"item": "sjamanfjaer", "chance": 0.5}, {"item": "manadrikk", "chance": 0.2}],
			"gear": {"chance": 0.12, "rarity": [50, 35, 12, 3]}},
	}
	M["goblinkriger"] = {"name": "Goblinkriger", "family": "goblin", "model": "GOBLIN",
		"desc": "En stor goblin i stjålet rustning. Hjelmen er for stor, men øksa er skarp.",
		"look": {"skin": "6f9a3a", "cloth": "4a3a2a", "armor": true, "helmet": true, "weapon": "axe"},
		"scale": 1.12,
		"mult": {"hp": 1.15, "atk": 1.0, "def": 1.25, "spd": 0.9, "xp": 1.15},
		"actions": [
			_a("okshogg", "Øksehogg", "%s svinger øksa!", 1.0, "slash", {"weight": 60, "status": ["blodning", 0.2]}),
			_a("skjoldsmell", "Skjoldsmell", "%s smeller deg med skjoldet!", 0.75, "slam", {"weight": 20, "cd": 2}),
			_a("raseri", "Goblinraseri", "%s hyler og hugger to ganger!", 0.75, "heavy_slash", {"hits": 2, "weight": 20, "enrage": 45, "cd": 2}),
		],
		"potion": [0.3, 1],
		"loot": {"gold": 1.2, "drops": [{"item": "goblinjern", "chance": 0.55}, {"item": "goblinore", "chance": 0.6}],
			"gear": {"chance": 0.15, "rarity": [45, 38, 14, 3]}},
	}
	M["grapels"] = {"name": "Gråpels", "family": "beist", "model": "WOLF", "boss": true,
		"desc": "Den eldgamle flokklederen i Ravnedalen. Pelsen er grå som aske, og arrene er mange.",
		"look": {"fur": "a6a9b0", "fur_dark": "6b6e76", "belly": "e6e2da", "eye": "ff6a2e", "scars": true},
		"scale": 1.55,
		"mult": {"hp": 2.7, "atk": 1.05, "def": 1.05, "spd": 1.15, "xp": 6.0},
		"actions": [
			_a("bitt", "Bitt", "%s biter hardt!", 1.0, "bite", {"weight": 45}),
			_a("klor", "Rivende klør", "%s river med klørne!", 0.6, "claws", {"hits": 3, "weight": 30, "cd": 1, "status": ["blodning", 0.4]}),
			_a("hyl", "Flokkhyl", "%s hyler mot himmelen ...", 2.6, "heavy_bite",
				{"weight": 25, "enrage": 50, "cd": 3, "min_round": 2, "charge": "%s hyler, og øynene gløder rødt ..."}),
		],
		"potion": [1.0, 2],
		"respawn": 600.0,
		"loot": {"gold": 6.0, "drops": [{"item": "graapels_skinn", "chance": 1.0}, {"item": "ulvetann", "chance": 1.0, "count": [2, 4]}],
			"gear": {"chance": 1.0, "rarity": [0, 40, 45, 15]}},
	}
	M["grimtann"] = {"name": "Grimtann", "family": "goblin", "model": "GOBLIN", "boss": true,
		"desc": "Goblinhøvdingen i Ravnedalen. Bærer en krone av tenner og en kløyver like stor som seg selv.",
		"look": {"skin": "5f8a34", "cloth": "6a2a2a", "armor": true, "crown": true, "weapon": "cleaver", "eye": "ff3a2a"},
		"scale": 1.7,
		"mult": {"hp": 2.9, "atk": 1.08, "def": 1.1, "spd": 0.95, "xp": 7.0},
		"actions": [
			_a("klyv", "Kløyverhogg", "%s hugger med den enorme kløyveren!", 1.0, "heavy_slash", {"weight": 45}),
			_a("trakk", "Tramp", "%s tramper så bakken rister!", 0.9, "slam", {"weight": 25, "cd": 2, "status": ["sarbar", 0.4]}),
			_a("hovdingvrede", "Høvdingens vrede", "%s løfter kløyveren over hodet ...", 2.8, "slam",
				{"weight": 30, "enrage": 55, "cd": 3, "min_round": 2, "charge": "%s brøler og løfter kløyveren høyt ..."}),
		],
		"potion": [1.0, 2],
		"respawn": 600.0,
		"loot": {"gold": 7.0, "drops": [{"item": "grimtanns_tann", "chance": 1.0}, {"item": "goblinjern", "chance": 1.0, "count": [2, 4]}],
			"gear": {"chance": 1.0, "rarity": [0, 35, 45, 20]}},
	}

	# =====================================================================
	# Arenas (phase 9.5): fighters of any level, the arena masters
	# =====================================================================
	M["arenakjemper"] = {"name": "Arenakjemper", "family": "menneske", "model": "HUMANOID",
		"desc": "En leiesoldat som kjemper for gull og ære i arenaen. Skjoldet er fullt av hakk.",
		"look": {"armor": 3, "headgear": 3, "weapon": 1, "cape": false, "bulk": 1.05,
			"primary": "8a5a3a", "secondary": "4a3020", "accent": "d0a050", "cape_color": "6a2a1a",
			"skin": "d9a07a", "hair": "5a3a1a", "aura": "e0a050"},
		"mult": {"hp": 1.05, "atk": 1.0, "def": 1.15, "spd": 0.95, "xp": 1.1},
		"actions": [
			_a("sverdhogg", "Sverdhogg", "%s hugger med kortsverdet!", 1.0, "slash", {"weight": 55}),
			_a("skjoldstot", "Skjoldstøt", "%s støter skjoldet mot deg!", 0.85, "slam", {"weight": 25, "cd": 2}),
			_a("publikum", "For publikum!", "%s hever sverdet mot tribunen ...", 2.0, "heavy_slash",
				{"weight": 20, "cd": 3, "min_round": 2, "charge": "%s hever sverdet og publikum jubler ..."}),
		],
		"potion": [0.3, 1],
		"loot": {"gold": 1.4, "drops": [{"item": "arenamerke", "chance": 0.5}],
			"gear": {"chance": 0.14, "rarity": [45, 38, 14, 3]}},
	}
	M["arenamester"] = {"name": "Arenamesteren", "family": "menneske", "model": "HUMANOID", "boss": true,
		"desc": "Mesteren av Prøvearenaen. Han har aldri tapt en kamp han selv har valgt.",
		"look": {"armor": 3, "headgear": 3, "weapon": 3, "cape": true, "bulk": 1.25,
			"primary": "6a2a2a", "secondary": "2a1a14", "accent": "ffcf5a", "cape_color": "8a1e14",
			"skin": "c99068", "hair": "2a1a10", "aura": "ffb040"},
		"scale": 1.35,
		"mult": {"hp": 2.6, "atk": 1.08, "def": 1.1, "spd": 1.0, "xp": 6.0},
		"actions": [
			_a("mesterhogg", "Mesterhogg", "%s hugger med et presist, tungt slag!", 1.0, "heavy_slash", {"weight": 45}),
			_a("sandvirvel", "Sandvirvel", "%s virvler opp sand og slår to ganger!", 0.65, "claws", {"hits": 2, "weight": 30, "cd": 1, "status": ["svekket", 0.4]}),
			_a("dommerslag", "Arenaens dom", "%s peker sverdet mot deg ...", 2.7, "heavy_slash",
				{"weight": 25, "enrage": 45, "cd": 3, "min_round": 2, "charge": "%s peker sverdet mot deg. Tribunen blir stille ..."}),
		],
		"potion": [1.0, 2],
		"respawn": 600.0,
		"loot": {"gold": 6.0, "drops": [{"item": "arenamerke", "chance": 1.0, "count": [3, 5]}],
			"gear": {"chance": 1.0, "rarity": [0, 45, 42, 13]}},
		"boss_rules": {
			"phases": [
				{"below": 0.6, "text": "Arenamesteren roper: «Kjempere, til meg!»", "summon": true},
				{"below": 0.3, "text": "Arenamesteren hever skjoldet og kjemper for livet!", "shield": 0.15, "shield_turns": 3,
					"atk": 1.15},
			],
			"summon": {"name": "Arenakjemper", "power": 0.3, "turns": 3,
				"text": "En arenakjemper løper inn og hugger etter deg!"},
		},
	}

	# =====================================================================
	# Skyggenes skog (level 20-30)
	# =====================================================================
	M["skyggeulv"] = {"name": "Skyggeulv", "family": "beist", "model": "WOLF",
		"desc": "En svart ulv som glir mellom trærne som røyk. Bare de fiolette øynene avslører den.",
		"look": {"fur": "4a4558", "fur_dark": "2c2836", "belly": "6a6478", "eye": "d080ff", "shadow": true},
		"mult": {"hp": 0.9, "atk": 1.05, "def": 0.85, "spd": 1.3},
		"actions": [
			_a("bitt", "Skyggebitt", "%s biter fra skyggene!", 1.0, "bite", {"weight": 50}),
			_a("klor", "Skyggeklør", "%s river to ganger!", 0.6, "claws", {"hits": 2, "weight": 30, "status": ["blodning", 0.3]}),
			_a("sprang", "Sprang fra mørket", "%s forsvinner og angriper bakfra!", 1.7, "heavy_bite", {"weight": 20, "crit": 0.15, "cd": 2, "enrage": 35}),
		],
		"potion": [0.3, 1],
		"loot": {"gold": 1.0, "drops": [{"item": "skyggeskinn", "chance": 0.55}, {"item": "ulvetann", "chance": 0.35}],
			"gear": {"chance": 0.1, "rarity": [50, 35, 12, 3]}},
	}
	M["mork_goblin"] = {"name": "Mørk goblin", "family": "goblin", "model": "GOBLIN",
		"desc": "En goblin som har levd for lenge i skyggeskogen. Huden er grå, og øynene lyser fiolett.",
		"look": {"skin": "8a8a9e", "skin_dark": "5e5e72", "cloth": "3a3048", "eye": "c070ff", "weapon": "dagger", "hood": true},
		"mult": {"hp": 0.9, "atk": 1.0, "def": 0.95, "spd": 1.1},
		"actions": [
			_a("dolk", "Giftdolk", "%s stikker med en svart dolk!", 1.0, "slash", {"weight": 55, "element": "gift"}),
			_a("dobbel", "Dobbeltstikk", "%s stikker to ganger!", 0.6, "claws", {"hits": 2, "weight": 25}),
			_a("skyggekast", "Skyggekast", "%s kaster en kule av mørke!", 1.3, "shadow", {"weight": 20, "magic": true, "cd": 2}),
		],
		"potion": [0.3, 1],
		"loot": {"gold": 1.1, "drops": [{"item": "goblinore", "chance": 0.5}, {"item": "skyggeessens", "chance": 0.12}],
			"gear": {"chance": 0.12, "rarity": [50, 35, 12, 3]}},
	}
	M["skogsand"] = {"name": "Skogsånd", "family": "and", "model": "SPIRIT",
		"desc": "En forvridd ånd av mose og lys. Den var en gang skogens vokter, nå er den bare sint.",
		"look": {"body": "5aa86a", "core": "d8ffb0", "wisps": "a8ff7a", "leaves": true},
		"mult": {"hp": 0.8, "atk": 1.1, "def": 0.7, "spd": 1.05, "xp": 1.05},
		"actions": [
			_a("lys", "Sinte lys", "%s skyter en kule av grønt lys!", 1.0, "spell", {"weight": 50, "magic": true, "element": "natur"}),
			_a("rotter", "Gripende røtter", "%s får røttene til å gripe deg!", 0.9, "roots", {"weight": 30, "cd": 1}),
			_a("livskraft", "Skogens livskraft", "%s suger kraft fra skogen!", 0.6, "spell", {"weight": 20, "heal": 0.1, "cd": 3, "magic": true}),
		],
		"potion": [0.25, 1],
		"loot": {"gold": 0.9, "drops": [{"item": "andestov", "chance": 0.6}, {"item": "manadrikk", "chance": 0.18}],
			"gear": {"chance": 0.1, "rarity": [50, 35, 12, 3]}},
	}
	M["skyggekriger"] = {"name": "Skyggekriger", "family": "vandod", "model": "HUMANOID",
		"desc": "En kriger av svart røyk i rustning som aldri ruster. Den taler ikke, men sverdet synger.",
		"look": {"armor": 3, "headgear": 3, "weapon": 3, "cape": true, "bulk": 1.1,
			"primary": "2a2634", "secondary": "15121c", "accent": "8a5aff", "cape_color": "2a1a3a",
			"skin": "3a3448", "hair": "15121c", "aura": "a070ff", "ghost": "b080ff"},
		"mult": {"hp": 1.15, "atk": 1.05, "def": 1.3, "spd": 0.95, "xp": 1.2},
		"actions": [
			_a("hogg", "Skyggehogg", "%s hugger med et svart sverd!", 1.0, "slash", {"weight": 50}),
			_a("parer", "Mørk motstøt", "%s parerer og slår tilbake!", 1.35, "heavy_slash", {"weight": 25, "cd": 2}),
			_a("morkebolge", "Mørkebølge", "%s sender en bølge av mørke mot deg!", 1.25, "shadow", {"weight": 25, "magic": true, "cd": 2, "enrage": 40, "status": ["svekket", 0.35]}),
		],
		"potion": [0.35, 1],
		"loot": {"gold": 1.3, "drops": [{"item": "skyggeessens", "chance": 0.35}, {"item": "forbannet_staal", "chance": 0.3}],
			"gear": {"chance": 0.16, "rarity": [40, 40, 16, 4]}},
	}
	M["forbannet_jeger"] = {"name": "Forbannet jeger", "family": "vandod", "model": "HUMANOID",
		"desc": "En jeger som gikk seg vill i skyggeskogen for hundre år siden. Han jakter fortsatt.",
		"look": {"armor": 2, "headgear": 2, "weapon": 2, "cape": true, "bulk": 0.96,
			"primary": "3a4a3a", "secondary": "2a2a24", "accent": "7a9a6a", "cape_color": "2a3a2a",
			"skin": "8a9a8a", "hair": "4a5a4a", "aura": "9aff9a", "ghost": "9affb0"},
		"mult": {"hp": 0.9, "atk": 1.15, "def": 0.9, "spd": 1.15, "xp": 1.1},
		"actions": [
			_a("pil", "Forbannet pil", "%s skyter en grønnlig pil!", 1.0, "arrow", {"weight": 50, "status": ["gift", 0.25]}),
			_a("dobbelpil", "Dobbeltskudd", "%s skyter to piler!", 0.62, "arrow", {"hits": 2, "weight": 30}),
			_a("dodsskudd", "Dødsskudd", "%s sikter lenge ...", 2.3, "arrow",
				{"weight": 20, "crit": 0.2, "cd": 3, "min_round": 2, "charge": "%s spenner buen og sikter på hjertet ditt ..."}),
		],
		"potion": [0.3, 1],
		"loot": {"gold": 1.2, "drops": [{"item": "forbannet_pilspiss", "chance": 0.5}, {"item": "skyggeskinn", "chance": 0.2}],
			"gear": {"chance": 0.14, "rarity": [45, 38, 14, 3]}},
	}

	# =====================================================================
	# Frostfjellene (level 25-40)
	# =====================================================================
	M["frostulv"] = {"name": "Frostulv", "family": "beist", "model": "WOLF",
		"desc": "En hvit ulv med rim i pelsen. Pusten fryser til is i luften.",
		"look": {"fur": "e4ecf4", "fur_dark": "a8b8cc", "belly": "ffffff", "eye": "6ad0ff", "frost": true},
		"mult": {"hp": 0.95, "atk": 1.05, "def": 0.9, "spd": 1.25},
		"actions": [
			_a("bitt", "Frostbitt", "%s biter med iskalde tenner!", 1.0, "bite", {"weight": 50, "element": "frost"}),
			_a("klor", "Isklør", "%s river to ganger!", 0.6, "claws", {"hits": 2, "weight": 30}),
			_a("pust", "Frostpust", "%s puster iskald luft på deg!", 1.4, "frost", {"weight": 20, "magic": true, "cd": 2, "element": "frost"}),
		],
		"potion": [0.3, 1],
		"loot": {"gold": 1.0, "drops": [{"item": "frostpels", "chance": 0.55}, {"item": "ulvetann", "chance": 0.3}],
			"gear": {"chance": 0.1, "rarity": [50, 35, 12, 3]}},
	}
	M["fjellork"] = {"name": "Fjellork", "family": "kjempe", "model": "TROLL",
		"desc": "En grå, muskuløs ork fra fjellhulene. Hogger først og spør aldri.",
		"look": {"skin": "7a8a6a", "skin_dark": "566248", "cloth": "5a3a2a", "tusks": true, "weapon": "axe", "orc": true},
		"scale": 0.82,
		"mult": {"hp": 1.15, "atk": 1.1, "def": 1.05, "spd": 0.9, "xp": 1.15},
		"actions": [
			_a("okshogg", "Tung øks", "%s hugger med en tung øks!", 1.0, "heavy_slash", {"weight": 55, "status": ["blodning", 0.3]}),
			_a("skulder", "Skulderstøt", "%s brøler og slår deg med skulderen!", 0.8, "slam", {"weight": 25, "cd": 1}),
			_a("blodtorst", "Blodtørst", "%s går amok!", 0.7, "heavy_slash", {"hits": 3, "weight": 20, "enrage": 45, "cd": 3}),
		],
		"potion": [0.35, 1],
		"loot": {"gold": 1.4, "drops": [{"item": "orketann", "chance": 0.55}, {"item": "jernmalm", "chance": 0.25}],
			"gear": {"chance": 0.16, "rarity": [40, 40, 16, 4]}},
	}
	M["isgolem"] = {"name": "Isgolem", "family": "konstrukt", "model": "GOLEM",
		"desc": "Et levende fjell av blå is. Langsom, men hvert slag kjennes i knoklene.",
		"look": {"body": "9fd4f0", "dark": "5a9ac0", "core": "e0f8ff", "crystals": "c8f0ff", "ice": true},
		"scale": 1.1,
		"mult": {"hp": 1.45, "atk": 1.05, "def": 1.6, "spd": 0.65, "xp": 1.3},
		"actions": [
			_a("isneve", "Isneve", "%s slår med en neve av is!", 1.0, "slam", {"weight": 55, "element": "frost"}),
			_a("issplinter", "Issplinter", "%s skyter splinter av is!", 0.55, "frost", {"hits": 3, "weight": 25, "magic": true, "cd": 2}),
			_a("isskred", "Isskred", "%s løfter begge nevene ...", 2.5, "slam",
				{"weight": 20, "cd": 3, "min_round": 2, "charge": "%s løfter begge nevene høyt over hodet ..."}),
		],
		"potion": [0.35, 1],
		"respawn": 90.0,
		"loot": {"gold": 1.3, "drops": [{"item": "iskrystall", "chance": 0.7, "count": [1, 2]}, {"item": "frostkjerne", "chance": 0.15}],
			"gear": {"chance": 0.16, "rarity": [40, 40, 16, 4]}},
	}
	M["frosttroll"] = {"name": "Frosttroll", "family": "kjempe", "model": "TROLL",
		"desc": "Et enormt troll med is i skjegget og en furustamme som klubbe. Lukter vått fjell.",
		"look": {"skin": "a8bccc", "skin_dark": "7890a8", "cloth": "6a5a4a", "beard": "e8f0f8", "weapon": "club", "frost": true},
		"scale": 1.15,
		"mult": {"hp": 1.6, "atk": 1.2, "def": 1.1, "spd": 0.75, "xp": 1.45},
		"actions": [
			_a("klubbe", "Klubbeslag", "%s slår med furuklubba!", 1.0, "heavy_slash", {"weight": 50}),
			_a("steinkast", "Steinkast", "%s kaster en isblokk!", 1.15, "rock", {"weight": 25, "cd": 2}),
			_a("trollbrol", "Trollbrøl", "%s hamrer klubba i bakken!", 2.4, "slam",
				{"weight": 25, "enrage": 45, "cd": 3, "min_round": 2, "charge": "%s brøler så snøen raser fra fjellet ...", "status": ["svekket", 0.4]}),
		],
		"potion": [0.45, 1],
		"respawn": 120.0,
		"loot": {"gold": 1.9, "drops": [{"item": "trollhud", "chance": 0.55}, {"item": "frostpels", "chance": 0.3}],
			"gear": {"chance": 0.2, "rarity": [30, 42, 22, 6]},
			"gear_rolls": [{"chance": 0.05, "pool": [["trolltannamulett", 1]]}]},
	}
	M["isdrageunge"] = {"name": "Isdrageunge", "family": "drage", "model": "DRAKE",
		"desc": "En ung isdrage, ikke større enn en hest, men stolt og farlig. Skjellene glitrer som frost.",
		"look": {"body": "8fc8f0", "dark": "4a7ab0", "belly": "e0f4ff", "wing": "6aa0d8", "eye": "ffffff", "breath": "bff0ff"},
		"scale": 1.25,
		"mult": {"hp": 2.2, "atk": 1.1, "def": 1.15, "spd": 1.0, "xp": 3.0},
		"actions": [
			_a("bitt", "Drakebitt", "%s biter med skarpe tenner!", 1.0, "bite", {"weight": 40}),
			_a("hale", "Halesveip", "%s slår med halen!", 0.8, "slam", {"weight": 25, "cd": 1}),
			_a("isande", "Isånde", "%s trekker pusten ...", 2.4, "breath",
				{"weight": 35, "enrage": 55, "cd": 3, "min_round": 2, "magic": true, "element": "frost",
				"charge": "%s trekker pusten, og rim legger seg over skjellene ...", "status": ["frost", 0.6]}),
		],
		"potion": [1.0, 1],
		"respawn": 600.0,
		"loot": {"gold": 4.0, "drops": [{"item": "isdrageskjell", "chance": 1.0, "count": [1, 2]}, {"item": "frostkjerne", "chance": 0.5}],
			"gear": {"chance": 1.0, "rarity": [0, 35, 45, 18, 2]},
			"gear_rolls": [{"chance": 0.3, "pool": [["frostkrystallring", 1], ["trolltannamulett", 1]]}]},
	}

	# =====================================================================
	# De gamle ruinene (level 30-40)
	# =====================================================================
	M["forbannet_ridder"] = {"name": "Forbannet ridder", "family": "vandod", "model": "HUMANOID",
		"desc": "En ridder som sverget å vokte ruinene til evig tid. Eden holdt lenger enn kroppen.",
		"look": {"armor": 3, "headgear": 3, "weapon": 3, "cape": true, "bulk": 1.12,
			"primary": "7a7466", "secondary": "4a4438", "accent": "8a7a4a", "cape_color": "4a2a2a",
			"skin": "8a9a90", "hair": "3a3a3a", "aura": "9affd0", "ghost": "7affc8"},
		"mult": {"hp": 1.2, "atk": 1.05, "def": 1.4, "spd": 0.85, "xp": 1.25},
		"actions": [
			_a("hogg", "Rustent hogg", "%s hugger med et rustent sverd!", 1.0, "slash", {"weight": 50}),
			_a("skjold", "Skjoldstøt", "%s støter med skjoldet!", 0.8, "slam", {"weight": 25, "cd": 1}),
			_a("eden", "Eden binder", "%s roper eden sin ...", 2.2, "heavy_slash",
				{"weight": 25, "enrage": 40, "cd": 3, "min_round": 2, "charge": "%s løfter sverdet og hvisker en gammel ed ...", "status": ["svekket", 0.4]}),
		],
		"potion": [0.35, 1],
		"loot": {"gold": 1.5, "drops": [{"item": "forbannet_staal", "chance": 0.55}, {"item": "eldgammel_mynt", "chance": 0.3}],
			"gear": {"chance": 0.17, "rarity": [38, 40, 17, 5]}},
	}
	M["ruinvokter"] = {"name": "Ruinvokter", "family": "konstrukt", "model": "GOLEM",
		"desc": "En statue av mosegrodd stein som våkner når noen trår på ruinenes heller.",
		"look": {"body": "9e9c8a", "dark": "6a6858", "core": "9affd0", "moss": "5d8a34", "runes": "9affd0"},
		"mult": {"hp": 1.4, "atk": 1.0, "def": 1.55, "spd": 0.7, "xp": 1.25},
		"actions": [
			_a("steinneve", "Steinneve", "%s slår med en neve av stein!", 1.0, "slam", {"weight": 55}),
			_a("runeslag", "Runeslag", "%s lar runene blusse opp!", 1.2, "spell", {"weight": 25, "magic": true, "cd": 2}),
			_a("jordskjelv", "Jordskjelv", "%s stamper i bakken ...", 2.3, "slam",
				{"weight": 20, "cd": 3, "min_round": 2, "charge": "%s løfter foten, og runene gløder ..."}),
		],
		"potion": [0.35, 1],
		"respawn": 90.0,
		"loot": {"gold": 1.4, "drops": [{"item": "runestein", "chance": 0.4}, {"item": "jernmalm", "chance": 0.3}],
			"gear": {"chance": 0.16, "rarity": [40, 40, 16, 4]}},
	}
	M["magisk_konstrukt"] = {"name": "Magisk konstrukt", "family": "konstrukt", "model": "GOLEM",
		"desc": "Svevende steinblokker holdt sammen av blå magi. Bygget av trollmenn som er borte for lengst.",
		"look": {"body": "8a8aa6", "dark": "5a5a78", "core": "7ac8ff", "runes": "7ac8ff", "floating": true},
		"scale": 0.95,
		"mult": {"hp": 1.0, "atk": 1.2, "def": 1.2, "spd": 0.95, "xp": 1.2},
		"actions": [
			_a("arkan", "Arkan stråle", "%s skyter en blå stråle!", 1.0, "spell", {"weight": 50, "magic": true, "element": "arkan"}),
			_a("blokk", "Steinblokk", "%s kaster en av steinene sine!", 1.1, "rock", {"weight": 30}),
			_a("overlast", "Overlast", "%s gløder sterkere og sterkere ...", 2.4, "spell",
				{"weight": 20, "cd": 3, "min_round": 2, "magic": true, "element": "arkan",
				"charge": "%s summer, og runene blir hvite ...", "status": ["sarbar", 0.4]}),
		],
		"potion": [0.3, 1],
		"loot": {"gold": 1.4, "drops": [{"item": "arkan_kjerne", "chance": 0.3}, {"item": "runestein", "chance": 0.25}],
			"gear": {"chance": 0.16, "rarity": [40, 40, 16, 4]}},
	}
	M["gravand"] = {"name": "Gravånd", "family": "and", "model": "SPIRIT",
		"desc": "En blek skikkelse som stiger opp fra de gamle gravene. Berøringen stjeler varmen fra deg.",
		"look": {"body": "c8d8f0", "core": "ffffff", "wisps": "9ab8ff", "hood": true},
		"mult": {"hp": 0.85, "atk": 1.15, "def": 0.75, "spd": 1.1, "xp": 1.05},
		"actions": [
			_a("berore", "Kald berøring", "%s strekker en kald hånd mot deg!", 1.0, "shadow", {"weight": 50, "magic": true}),
			_a("skrik", "Gravskrik", "%s skriker så det fryser i blodet!", 1.15, "spell", {"weight": 30, "magic": true, "cd": 1, "status": ["svekket", 0.35]}),
			_a("livsran", "Livsran", "%s suger livet ut av deg!", 1.1, "shadow", {"weight": 20, "heal": 0.12, "cd": 3, "magic": true}),
		],
		"potion": [0.25, 1],
		"loot": {"gold": 1.0, "drops": [{"item": "gravstov", "chance": 0.6}, {"item": "manadrikk", "chance": 0.2}],
			"gear": {"chance": 0.12, "rarity": [45, 38, 14, 3]}},
	}
	M["eldgammel_vokter"] = {"name": "Eldgammel vokter", "family": "konstrukt", "model": "GOLEM",
		"desc": "En kjempestatue med gullbelagte runer. Den har voktet ruinene i tusen år og har aldri tapt.",
		"look": {"body": "b8b0a0", "dark": "7a7464", "core": "ffd27a", "runes": "ffd27a", "gold": true},
		"scale": 1.45,
		"mult": {"hp": 2.2, "atk": 1.1, "def": 1.35, "spd": 0.7, "xp": 3.2},
		"actions": [
			_a("hammer", "Steinhammer", "%s slår med armen som en hammer!", 1.0, "slam", {"weight": 45}),
			_a("gullruner", "Gullruner", "%s lar gullrunene brenne!", 1.3, "spell", {"weight": 25, "magic": true, "cd": 2}),
			_a("dom", "Tusen års dom", "%s løfter armene mot himmelen ...", 2.6, "smite",
				{"weight": 30, "enrage": 55, "cd": 3, "min_round": 2, "charge": "%s løfter armene, og runene lyser som solen ..."}),
		],
		"potion": [1.0, 1],
		"respawn": 600.0,
		"loot": {"gold": 4.5, "drops": [{"item": "runestein", "chance": 1.0, "count": [1, 3]}, {"item": "eldgammel_mynt", "chance": 1.0, "count": [2, 5]}],
			"gear": {"chance": 1.0, "rarity": [0, 30, 45, 22, 3]},
			"gear_rolls": [{"chance": 0.1, "pool": [["runevoktersigil", 1]]}]},
	}

	# =====================================================================
	# Den forlatte gruven (dungeon, level 20-30)
	# =====================================================================
	M["gruvegoblin"] = {"name": "Gruvegoblin", "family": "goblin", "model": "GOBLIN",
		"desc": "En goblin med gruvelykt på hjelmen og en hakke den bruker til alt annet enn å grave.",
		"look": {"skin": "8a9a4a", "cloth": "5a4a3a", "helmet": true, "lamp": true, "weapon": "pick"},
		"mult": {"hp": 0.9, "atk": 1.0, "def": 1.0, "spd": 1.0},
		"actions": [
			_a("hakke", "Hakkeslag", "%s hugger med hakka!", 1.0, "slash", {"weight": 60}),
			_a("lykt", "Blendende lykt", "%s blender deg med lykta og stikker!", 1.3, "heavy_slash", {"weight": 25, "crit": 0.1, "cd": 2, "status": ["svekket", 0.3]}),
			_a("stein", "Steinkast", "%s kaster en stein!", 0.9, "rock", {"weight": 15}),
		],
		"potion": [0.3, 1],
		"loot": {"gold": 1.1, "drops": [{"item": "jernmalm", "chance": 0.5}, {"item": "goblinore", "chance": 0.4}, {"item": "solvmalm", "chance": 0.1}],
			"gear": {"chance": 0.12, "rarity": [50, 35, 12, 3]}},
	}
	M["grotteedderkopp"] = {"name": "Grotteedderkopp", "family": "beist", "model": "SPIDER",
		"desc": "En edderkopp på størrelse med en hund. Den henger i taket og venter.",
		"look": {"body": "4a3a3a", "dark": "2a201e", "marks": "c04a3a", "eye": "ff4a3a"},
		"scale": 1.0,
		"mult": {"hp": 0.85, "atk": 1.05, "def": 0.9, "spd": 1.25},
		"actions": [
			_a("bitt", "Giftbitt", "%s biter med giftige kjever!", 1.0, "bite", {"weight": 50, "element": "gift"}),
			_a("spinn", "Klebrig spinn", "%s spinner deg inn og biter!", 0.7, "spell", {"hits": 2, "weight": 30, "cd": 2, "status": ["frost", 0.5]}),
			_a("sprang", "Sprang fra taket", "%s slipper seg ned fra taket!", 1.7, "heavy_bite", {"weight": 20, "crit": 0.15, "cd": 3}),
		],
		"potion": [0.25, 1],
		"loot": {"gold": 0.9, "drops": [{"item": "edderkoppsilke", "chance": 0.55}],
			"gear": {"chance": 0.1, "rarity": [50, 35, 12, 3]},
			"gear_rolls": [{"chance": 0.04, "pool": [["silkeveverhansker", 1]]}]},
	}
	M["mork_gruvearbeider"] = {"name": "Mørk gruvearbeider", "family": "vandod", "model": "HUMANOID",
		"desc": "En gruvearbeider som gikk for dypt. Øynene er tomme, men hakka svinger fortsatt.",
		"look": {"armor": 2, "headgear": 4, "weapon": 4, "cape": false, "bulk": 1.08,
			"primary": "4a4038", "secondary": "2a2420", "accent": "8a7a5a",
			"skin": "7a8478", "hair": "2a2a2a", "aura": "ffb050", "ghost": "ffb050"},
		"mult": {"hp": 1.1, "atk": 1.05, "def": 1.1, "spd": 0.9, "xp": 1.1},
		"actions": [
			_a("hakke", "Tungt hakkeslag", "%s hugger med en tung hakke!", 1.0, "heavy_slash", {"weight": 55}),
			_a("kull", "Kullstøv", "%s kaster kullstøv i ansiktet ditt!", 0.8, "claws", {"hits": 2, "weight": 25, "cd": 2, "status": ["svekket", 0.35]}),
			_a("raseri", "Gruveraseri", "%s hugger vilt rundt seg!", 0.65, "heavy_slash", {"hits": 3, "weight": 20, "enrage": 40, "cd": 3}),
		],
		"potion": [0.3, 1],
		"loot": {"gold": 1.3, "drops": [{"item": "jernmalm", "chance": 0.5}, {"item": "solvmalm", "chance": 0.2}],
			"gear": {"chance": 0.14, "rarity": [45, 38, 14, 3]}},
	}
	M["steinmonster"] = {"name": "Steinmonster", "family": "konstrukt", "model": "GOLEM",
		"desc": "En klump av fjell som har våknet i mørket. Det knaser når den går.",
		"look": {"body": "7a6a5a", "dark": "4a3e34", "core": "ff9a4a", "crystals": "ffb070"},
		"mult": {"hp": 1.4, "atk": 1.0, "def": 1.6, "spd": 0.65, "xp": 1.25},
		"actions": [
			_a("neve", "Steinneve", "%s slår med en tung neve!", 1.0, "slam", {"weight": 60}),
			_a("steinregn", "Steinregn", "%s rister taket så steinene faller!", 0.55, "rock", {"hits": 3, "weight": 20, "cd": 2}),
			_a("knus", "Knusende slag", "%s samler seg til et stort slag ...", 2.4, "slam",
				{"weight": 20, "cd": 3, "min_round": 2, "charge": "%s knaser og samler seg til ett stort slag ...", "status": ["sarbar", 0.35]}),
		],
		"potion": [0.35, 1],
		"respawn": 90.0,
		"loot": {"gold": 1.3, "drops": [{"item": "jernmalm", "chance": 0.6, "count": [1, 2]}, {"item": "glodende_krystall", "chance": 0.06}],
			"gear": {"chance": 0.15, "rarity": [40, 40, 16, 4]}},
	}
	M["gruvens_herre"] = {"name": "Gruvens herre", "family": "kjempe", "model": "MINE_LORD", "boss": true,
		"desc": "En kjempe av muskler, jern og gammel grådighet. Han ble herre over gruven da han spiste den forrige.",
		"look": {"skin": "8a7a6a", "armor": "5a5048", "metal": "9aa0a8", "eye": "ff7a2a", "lamp": "ffcc66"},
		"scale": 1.0,
		"mult": {"hp": 3.1, "atk": 1.1, "def": 1.0, "spd": 0.85, "xp": 14.0},
		"actions": [
			_a("hammer", "Knusehammer", "%s slår med den enorme hammeren!", 1.0, "heavy_slash", {"weight": 45}),
			_a("bakkeslag", "Bakkeslag", "%s slår hammeren i bakken så hele gruven rister!", 1.25, "slam", {"weight": 25, "cd": 2, "aoe": true, "status": ["sarbar", 0.4]}),
			_a("jordskjelv", "Gruvens vrede", "%s løfter hammeren over hodet ...", 1.9, "slam",
				{"weight": 15, "enrage": 40, "cd": 4, "min_round": 3, "aoe": true, "pierce": 0.7,
				"charge": "%s løfter hammeren over hodet, og taket begynner å smuldre ..."}),
		],
		"potion": [1.0, 3],
		"respawn": 1800.0,
		"loot": {"gold": 12.0, "drops": [
				{"item": "gruveherrens_hjerte", "chance": 1.0},
				{"item": "glodende_krystall", "chance": 1.0, "count": [1, 2]},
				{"item": "solvmalm", "chance": 1.0, "count": [2, 4]}],
			"gear": {"chance": 1.0, "rarity": [0, 0, 50, 42, 8]},
			"gear_rolls": [
				{"chance": 1.0, "pool": [["gruveherrens_hansker", 1], ["gruveherrens_stovler", 1], ["gruveherrens_lykt", 1]]},
				{"chance": 0.35, "pool": [["frostbitt", 1], ["vinterens_arkanstav", 1], ["vintervindens_bue", 1], ["frostlysets_klinge", 1]]}]},
		"boss_rules": {
			"phases": [
				{"below": 0.66, "text": "Gruvens herre brøler: «Kom, mine slaver! Kom og forsvar herren deres!»", "summon": true,
					"atk": 1.1},
				{"below": 0.33, "text": "Gruvens herre blir rasende! Hammeren gløder av varme.", "atk": 1.2, "speed": 1.1,
					"weights": {"jordskjelv": 40}},
			],
			"summon": {"name": "Gruvegoblin", "power": 0.32, "turns": 3,
				"text": "En gruvegoblin hopper inn og hugger etter deg!"},
		},
	}

	# =====================================================================
	# Skyggetempelet (dungeon, level 30-40)
	# =====================================================================
	M["skyggeprest"] = {"name": "Skyggeprest", "family": "menneske", "model": "HUMANOID",
		"desc": "En prest som ber til mørket under tempelet. Bønnene hans gjør vondt å høre på.",
		"look": {"armor": 1, "headgear": 2, "weapon": 1, "cape": false, "bulk": 0.94,
			"primary": "4e3470", "secondary": "2e2244", "accent": "b890ff",
			"skin": "c8b0b8", "hair": "1a1a1a", "aura": "a070ff"},
		"mult": {"hp": 0.9, "atk": 1.1, "def": 0.85, "spd": 1.0, "xp": 1.1},
		"actions": [
			_a("skyggebolt", "Skyggebolt", "%s kaster en bolt av mørke!", 1.0, "shadow", {"weight": 50, "magic": true}),
			_a("bonn", "Mørk bønn", "%s ber til skyggene og blir sterkere!", 0.5, "shadow", {"weight": 20, "heal": 0.14, "cd": 3, "magic": true}),
			_a("forbannelse", "Forbannelse", "%s forbanner deg!", 1.3, "spell", {"weight": 30, "magic": true, "cd": 1, "status": ["svekket", 0.4]}),
		],
		"potion": [0.3, 1],
		"loot": {"gold": 1.3, "drops": [{"item": "skyggesilke", "chance": 0.4}, {"item": "manadrikk", "chance": 0.25}],
			"gear": {"chance": 0.14, "rarity": [45, 38, 14, 3]}},
	}
	M["mork_magiker"] = {"name": "Mørk magiker", "family": "menneske", "model": "HUMANOID",
		"desc": "En magiker som solgte navnet sitt til skyggene for mer makt. Han fikk den.",
		"look": {"armor": 1, "headgear": 1, "weapon": 1, "cape": true, "bulk": 0.92,
			"primary": "6a2a44", "secondary": "3a1a2a", "accent": "ff7a94", "cape_color": "4a1428",
			"skin": "d8c0b8", "hair": "e8e0e8", "aura": "ff5a9a"},
		"mult": {"hp": 0.8, "atk": 1.25, "def": 0.8, "spd": 1.05, "xp": 1.15},
		"actions": [
			_a("ildkule", "Mørk ild", "%s kaster en kule av fiolett ild!", 1.0, "spell", {"weight": 50, "magic": true, "element": "arkan", "status": ["brann", 0.3]}),
			_a("lyn", "Skyggelyn", "%s kaller ned et svart lyn!", 1.3, "smite", {"weight": 30, "magic": true, "cd": 1}),
			_a("eksplosjon", "Mørk eksplosjon", "%s samler mørket i hendene ...", 2.5, "shadow",
				{"weight": 20, "cd": 3, "min_round": 2, "magic": true, "charge": "%s samler mørket i hendene sine ...", "status": ["brann", 0.5]}),
		],
		"potion": [0.3, 1],
		"loot": {"gold": 1.4, "drops": [{"item": "skyggekrystall", "chance": 0.3}, {"item": "manadrikk", "chance": 0.3}],
			"gear": {"chance": 0.16, "rarity": [40, 40, 16, 4]}},
	}
	M["tempelvokter"] = {"name": "Tempelvokter", "family": "konstrukt", "model": "GOLEM",
		"desc": "En vokter av svart stein og gull. Den lar ingen nå templets indre.",
		"look": {"body": "6a6278", "dark": "433c50", "core": "c070ff", "runes": "ffd27a", "gold": true},
		"scale": 1.1,
		"mult": {"hp": 1.45, "atk": 1.05, "def": 1.6, "spd": 0.7, "xp": 1.3},
		"actions": [
			_a("neve", "Obsidianneve", "%s slår med en neve av svart stein!", 1.0, "slam", {"weight": 55}),
			_a("runer", "Templets runer", "%s lar runene brenne!", 1.2, "spell", {"weight": 25, "magic": true, "cd": 2}),
			_a("dom", "Vokterens dom", "%s løfter armene ...", 2.4, "smite",
				{"weight": 20, "cd": 3, "min_round": 2, "charge": "%s løfter armene, og gullrunene flammer opp ..."}),
		],
		"potion": [0.35, 1],
		"respawn": 90.0,
		"loot": {"gold": 1.5, "drops": [{"item": "runestein", "chance": 0.4}, {"item": "skyggekrystall", "chance": 0.15}],
			"gear": {"chance": 0.17, "rarity": [38, 40, 17, 5]}},
	}
	M["den_falne_vokteren"] = {"name": "Den falne vokteren", "family": "and", "model": "FALLEN_GUARDIAN", "boss": true,
		"desc": "Templets siste vokter. Han vendte seg mot lyset han sverget å beskytte, og skyggene gjorde ham udødelig.",
		"look": {"armor": "6a6088", "trim": "d8b25a", "glow": "b080ff", "wings": "4a3c66", "eye": "e8d8ff"},
		"scale": 1.0,
		"mult": {"hp": 2.9, "atk": 1.05, "def": 1.0, "spd": 1.0, "xp": 18.0},
		"actions": [
			_a("sverd", "Skyggesverd", "%s hugger med et sverd av mørke!", 1.0, "heavy_slash", {"weight": 40}),
			_a("bolt", "Fallent lys", "%s kaster en bolt av forvridd lys!", 1.12, "shadow", {"weight": 30, "magic": true, "cd": 1}),
			_a("morkeregn", "Mørkets regn", "%s sprer vingene ...", 2.0, "smite",
				{"weight": 20, "enrage": 35, "cd": 4, "min_round": 3, "magic": true, "aoe": true, "pierce": 0.5,
				"charge": "%s sprer vingene, og mørke samler seg i taket ...", "status": ["svekket", 0.35]}),
		],
		"potion": [1.0, 3],
		"respawn": 1800.0,
		"loot": {"gold": 15.0, "drops": [
				{"item": "vokterens_lys", "chance": 1.0},
				{"item": "skyggekrystall", "chance": 1.0, "count": [2, 3]},
				{"item": "hellig_relikvie", "chance": 0.5}],
			"gear": {"chance": 1.0, "rarity": [0, 0, 40, 48, 12]},
			"gear_rolls": [
				{"chance": 1.0, "pool": [["isstormens_storsverd", 1], ["isstorm_hjelm", 1], ["isstorm_brystpanser", 1], ["isstorm_hansker", 1],
					["frostkrystallens_stav", 1], ["frostkrystall_hjelm", 1], ["frostkrystall_brystpanser", 1], ["frostkrystall_hansker", 1],
					["isjegeren", 1], ["isjeger_hjelm", 1], ["isjeger_brystpanser", 1], ["isjeger_hansker", 1],
					["den_evige_vokters_sverd", 1], ["evig_vokter_hjelm", 1], ["evig_vokter_brystpanser", 1], ["evig_vokter_hansker", 1]]},
				{"chance": 0.25, "pool": [["fjellknuseren", 1], ["nordlyssepteret", 1], ["den_hvite_orns_bue", 1], ["nordlysets_hellige_klinge", 1]]},
				{"chance": 0.15, "pool": [["vokterens_hjerte", 1]]}]},
		"boss_rules": {
			"phases": [
				{"below": 0.7, "text": "Den falne vokteren hever et skjold av skygger!", "shield": 0.12, "shield_turns": 3,
					"weights": {"bolt": 45}},
				{"below": 0.4, "text": "Den falne vokteren roper: «Lyset sviktet meg. Nå skal mørket svikte deg!»",
					"shield": 0.14, "shield_turns": 3, "atk": 1.15, "weights": {"morkeregn": 40, "bolt": 40}},
			],
		},
	}

	# =====================================================================
	# Phase 10: Askelandet (level 40-70)
	# =====================================================================
	M["askeulv"] = {"name": "Askeulv", "family": "beist", "model": "WOLF",
		"desc": "En grå ulv med glør i pelsen. Den har levd så lenge i asken at den puster røyk.",
		"look": {"fur": "5a524c", "fur_dark": "2e2826", "belly": "7a706a", "eye": "ff8a2a"},
		"mult": {"hp": 0.95, "atk": 1.05, "def": 0.9, "spd": 1.2},
		"actions": [
			_a("bitt", "Glødende bitt", "%s biter med glødende tenner!", 1.0, "bite", {"weight": 55, "status": ["brann", 0.25]}),
			_a("rive", "Riv", "%s river etter deg med klørne!", 0.65, "claws", {"hits": 2, "weight": 30, "cd": 1, "status": ["blodning", 0.25]}),
			_a("hyl", "Askehyl", "%s hyler, og asken virvler rundt deg!", 1.35, "heavy_bite", {"weight": 15, "cd": 3, "crit": 0.15}),
		],
		"loot": {"gold": 1.0, "drops": [{"item": "askepels", "chance": 0.5}]},
	}
	M["svovelkryper"] = {"name": "Svovelkryper", "family": "beist", "model": "SPIDER",
		"desc": "En gul edderkopp på størrelse med et barn. Bittet er fullt av svovelgift.",
		"look": {"body": "8a7a2a", "dark": "3a3418", "marks": "e8d84a", "eye": "ffea4a"},
		"mult": {"hp": 0.9, "atk": 1.0, "def": 0.95, "spd": 1.1},
		"actions": [
			_a("bitt", "Giftbitt", "%s biter, og giften brenner!", 1.0, "bite", {"weight": 55, "status": ["gift", 0.4]}),
			_a("spytt", "Svovelspytt", "%s spytter svovel mot deg!", 1.1, "spell", {"weight": 30, "cd": 1, "magic": true, "element": "gift", "status": ["gift", 0.5]}),
			_a("spinn", "Klissent spinn", "%s spinner en klebrig tråd rundt deg!", 0.6, "claws", {"weight": 15, "cd": 3, "status": ["frost", 0.5, 2]}),
		],
		"loot": {"gold": 1.0, "drops": [{"item": "svovelstein", "chance": 0.55}]},
	}
	M["glodand"] = {"name": "Glødånd", "family": "and", "model": "SPIRIT",
		"desc": "En flakkende ånd av glør og aske. Den brenner alt den rører ved.",
		"look": {"body": "ff9a4a", "core": "fff0c0", "wisps": "ff5a1a"},
		"mult": {"hp": 0.8, "atk": 1.1, "def": 0.8, "spd": 1.15},
		"actions": [
			_a("ildpil", "Ildpil", "%s kaster en pil av ild!", 1.0, "shadow", {"weight": 55, "magic": true, "element": "ild", "status": ["brann", 0.35]}),
			_a("glod", "Glødregn", "%s lar glør regne over deg!", 0.8, "smite", {"weight": 30, "cd": 2, "magic": true, "element": "ild", "aoe": true}),
			_a("flamme", "Flammekyss", "%s blusser opp i en hvit flamme!", 1.5, "shadow", {"weight": 15, "cd": 3, "magic": true, "element": "ild", "crit": 0.1}),
		],
		"loot": {"gold": 0.9, "drops": [{"item": "askeessens", "chance": 0.45}]},
	}
	M["askekultist"] = {"name": "Askekultist", "family": "menneske", "model": "HUMANOID",
		"desc": "En av Askefyrstens tilbedere. Ansiktet er smurt inn med aske, og hendene brenner.",
		"look": {"armor": 1, "headgear": 2, "weapon": 1, "cape": true, "bulk": 0.94,
			"primary": "4a2a22", "secondary": "2a1a16", "accent": "ff7a2a", "cape_color": "6a1a10",
			"skin": "8a7a70", "hair": "2a2220", "aura": "ff7a2a"},
		"mult": {"hp": 0.9, "atk": 1.1, "def": 0.85, "spd": 1.0},
		"actions": [
			_a("ildkule", "Ildkule", "%s kaster en ildkule!", 1.05, "shadow", {"weight": 50, "magic": true, "element": "ild", "status": ["brann", 0.3]}),
			_a("kniv", "Offerkniv", "%s stikker med en svart kniv!", 0.9, "slash", {"weight": 30, "status": ["blodning", 0.3]}),
			_a("forbannelse", "Askeforbannelse", "%s mumler en forbannelse over deg!", 0.6, "spell", {"weight": 20, "cd": 3, "magic": true, "status": ["svekket", 0.5]}),
		],
		"loot": {"gold": 1.3, "drops": [{"item": "askeessens", "chance": 0.3}, {"item": "kultistsegl", "chance": 0.55}]},
	}
	M["lavagolem"] = {"name": "Lavagolem", "family": "konstrukt", "model": "GOLEM",
		"desc": "En kjempe av størknet lava med flytende ild i sprekkene. Hvert skritt svir bakken.",
		"look": {"body": "3a302c", "dark": "1e1918", "core": "ff6a1a", "crystals": "ff9a3a"},
		"mult": {"hp": 1.45, "atk": 1.05, "def": 1.35, "spd": 0.75, "xp": 1.4},
		"actions": [
			_a("slag", "Lavaslag", "%s slår med en glødende neve!", 1.0, "slam", {"weight": 50, "status": ["brann", 0.3]}),
			_a("utbrudd", "Utbrudd", "%s sprekker opp, og lava spruter ut!", 1.2, "slam", {"weight": 25, "cd": 2, "aoe": true, "magic": true, "element": "ild"}),
			_a("stein", "Glødende stein", "%s kaster en glødende stein!", 1.4, "rock", {"weight": 25, "cd": 2, "status": ["sarbar", 0.3]}),
		],
		"loot": {"gold": 1.6, "drops": [{"item": "lavakjerne", "chance": 0.4}]},
	}
	M["obsidianridder"] = {"name": "Obsidianridder", "family": "vandod", "model": "HUMANOID",
		"desc": "En ridder i rustning av svart glass. Under hjelmen er det bare glør igjen.",
		"look": {"armor": 3, "headgear": 3, "weapon": 3, "cape": true, "bulk": 1.15,
			"primary": "1e1a24", "secondary": "2e2834", "accent": "ff4a6a", "cape_color": "4a1a22",
			"skin": "3a302c", "hair": "1a1416", "aura": "ff4a6a", "ghost": "ff6a5a"},
		"mult": {"hp": 1.25, "atk": 1.05, "def": 1.45, "spd": 0.85, "xp": 1.3},
		"actions": [
			_a("hogg", "Glasshogg", "%s hugger med et sverd av svart glass!", 1.0, "heavy_slash", {"weight": 50, "status": ["blodning", 0.3]}),
			_a("skjold", "Skjoldstøt", "%s støter med skjoldet!", 0.8, "slam", {"weight": 25, "cd": 1, "status": ["sarbar", 0.3]}),
			_a("dom", "Obsidiandom", "%s hever sverdet ...", 1.8, "heavy_slash", {"weight": 25, "cd": 3, "min_round": 2, "crit": 0.15,
				"charge": "%s hever sverdet, og glasset begynner å gløde ..."}),
		],
		"loot": {"gold": 1.6, "drops": [{"item": "obsidianskar", "chance": 0.55}]},
	}
	M["ildprest"] = {"name": "Ildprest", "family": "menneske", "model": "HUMANOID",
		"desc": "En prest som vokter ilden i fjellet. Han helbreder sine egne og brenner alle andre.",
		"look": {"armor": 1, "headgear": 1, "weapon": 1, "cape": true, "bulk": 0.94,
			"primary": "8a2a1a", "secondary": "3a1a14", "accent": "ffc04a", "cape_color": "a03a1a",
			"skin": "c8906a", "hair": "1a1210", "aura": "ffb04a"},
		"mult": {"hp": 0.95, "atk": 1.05, "def": 0.9, "spd": 1.0, "xp": 1.15},
		"actions": [
			_a("flamme", "Hellig flamme", "%s kaller ned en søyle av ild!", 1.1, "smite", {"weight": 45, "magic": true, "element": "ild", "status": ["brann", 0.35]}),
			_a("helbred", "Askens velsignelse", "%s ber til ilden, og flammene leger ham!", 0.5, "spell", {"weight": 25, "cd": 3, "heal": 0.15, "magic": true, "element": "ild"}),
			_a("bolt", "Glødebolt", "%s kaster en bolt av glør!", 0.95, "shadow", {"weight": 30, "magic": true, "element": "ild"}),
		],
		"loot": {"gold": 1.5, "drops": [{"item": "kultistsegl", "chance": 0.4}, {"item": "askeessens", "chance": 0.35}]},
	}
	M["askekjempe"] = {"name": "Askekjempe", "family": "kjempe", "model": "TROLL",
		"desc": "En kjempe som har sovet i asken i hundre år. Huden er grå som stein, og øynene gløder.",
		"look": {"skin": "6a625c", "skin_dark": "3e3834", "cloth": "3a2a22", "beard": "2a2422", "weapon": "club"},
		"scale": 1.1,
		"mult": {"hp": 1.6, "atk": 1.15, "def": 1.15, "spd": 0.8, "xp": 1.5},
		"actions": [
			_a("klubbe", "Kjempeslag", "%s slår med en enorm klubbe!", 1.0, "slam", {"weight": 50}),
			_a("trakk", "Askestamp", "%s stamper i bakken så asken eksploderer!", 1.15, "slam", {"weight": 30, "cd": 2, "aoe": true, "status": ["svekket", 0.35]}),
			_a("kast", "Steinkast", "%s kaster en stor stein!", 1.5, "rock", {"weight": 20, "cd": 3, "status": ["sarbar", 0.35]}),
		],
		"loot": {"gold": 1.8, "drops": [{"item": "askepels", "chance": 0.4}, {"item": "lavakjerne", "chance": 0.25}]},
	}
	M["flammedrake"] = {"name": "Flammedrake", "family": "drage", "model": "DRAKE",
		"desc": "En voksen drake med skjell som glør. Den har bodd i krateret siden før Glødhavn ble bygget.",
		"look": {"body": "c84a1a", "dark": "6a1e10", "belly": "ffc06a", "wing": "8a2a14", "eye": "fff0a0", "breath": "ff8a2a"},
		"scale": 1.15,
		"mult": {"hp": 1.55, "atk": 1.1, "def": 1.1, "spd": 1.0, "xp": 1.6},
		"actions": [
			_a("bitt", "Drakebitt", "%s biter med glødende tenner!", 1.0, "bite", {"weight": 40}),
			_a("hale", "Halesveip", "%s slår med halen!", 0.85, "slam", {"weight": 25, "cd": 1, "aoe": true}),
			_a("ildande", "Ildånde", "%s trekker pusten ...", 2.0, "breath",
				{"weight": 35, "enrage": 55, "cd": 3, "min_round": 2, "magic": true, "element": "ild",
				"charge": "%s trekker pusten, og skjellene begynner å gløde ...", "status": ["brann", 0.6]}),
		],
		"loot": {"gold": 2.2, "drops": [{"item": "drakeskjell", "chance": 0.6, "count": [1, 2]}],
			"gear_rolls": [{"chance": 0.04, "pool": [["dragebeinsamulett", 1]]}]},
	}
	M["svovelmoren"] = {"name": "Svovelmoren", "family": "beist", "model": "SPIDER", "boss": true,
		"desc": "Mor til alle svovelkryperne. Hun er stor som et hus, og giften hennes kan smelte stein.",
		"look": {"body": "a8902a", "dark": "4a3a14", "marks": "fff04a", "eye": "ff4a2a"},
		"scale": 1.7,
		"mult": {"hp": 2.6, "atk": 1.05, "def": 1.05, "spd": 1.0, "xp": 10.0},
		"actions": [
			_a("bitt", "Giftbitt", "%s biter med enorme kjever!", 1.0, "heavy_bite", {"weight": 40, "status": ["gift", 0.6]}),
			_a("spytt", "Svovelregn", "%s spytter svovel over hele hulen!", 1.0, "spell", {"weight": 30, "cd": 2, "aoe": true, "magic": true, "element": "gift", "status": ["gift", 0.45]}),
			_a("nett", "Kokongnett", "%s kaster et nett av klissen silke ...", 1.6, "claws",
				{"weight": 30, "enrage": 40, "cd": 4, "min_round": 2, "charge": "%s løfter forbeina, og tråder skinner i mørket ...", "status": ["frost", 0.7, 2]}),
		],
		"potion": [1.0, 2],
		"respawn": 1200.0,
		"loot": {"gold": 10.0, "drops": [
				{"item": "svovelmorens_giftkjertel", "chance": 1.0},
				{"item": "svovelstein", "chance": 1.0, "count": [2, 4]}],
			"gear": {"chance": 1.0, "rarity": [0, 10, 50, 36, 4]},
			"gear_rolls": [{"chance": 0.3, "pool": [["askeklyveren", 1], ["askegloedens_stav", 1], ["svovelbuen", 1], ["askevokterens_sverd", 1]]},
				{"chance": 0.2, "pool": [["askeringen", 1]]}]},
		"boss_rules": {
			"phases": [
				{"below": 0.6, "text": "Svovelmoren skriker, og eggene i veggene sprekker!", "summon": true, "atk": 1.1},
				{"below": 0.3, "text": "Svovelmoren blir rasende! Giften drypper fra kjevene.", "atk": 1.2, "speed": 1.1, "weights": {"spytt": 45}},
			],
			"summon": {"name": "Svovelkryper", "power": 0.3, "turns": 3, "text": "En ung svovelkryper biter etter deg!"},
		},
	}
	M["obsidianvokteren"] = {"name": "Obsidianvokteren", "family": "konstrukt", "model": "GOLEM", "boss": true,
		"desc": "Tårnets vokter, hogd av ett eneste stykke svart glass. Runene i brystet brenner med Askefyrstens ild.",
		"look": {"body": "1e1a24", "dark": "0e0c12", "core": "ff4a6a", "crystals": "c070ff"},
		"scale": 1.6,
		"mult": {"hp": 2.9, "atk": 1.05, "def": 1.15, "spd": 0.9, "xp": 14.0},
		"actions": [
			_a("slag", "Glassneve", "%s slår med en neve av obsidian!", 1.0, "slam", {"weight": 40, "status": ["blodning", 0.35]}),
			_a("skar", "Skårstorm", "%s sender skarpe glasskår i alle retninger!", 1.05, "rock", {"weight": 30, "cd": 2, "aoe": true, "status": ["blodning", 0.3]}),
			_a("rune", "Runebrann", "%s lar runene flamme opp ...", 2.0, "smite",
				{"weight": 30, "enrage": 40, "cd": 4, "min_round": 3, "magic": true, "element": "ild", "aoe": true, "pierce": 0.5,
				"charge": "%s lar runene i brystet flamme opp, og luften dirrer ...", "status": ["brann", 0.5]}),
		],
		"potion": [1.0, 3],
		"respawn": 1800.0,
		"loot": {"gold": 14.0, "drops": [
				{"item": "vokterens_runekjerne", "chance": 1.0},
				{"item": "obsidianskar", "chance": 1.0, "count": [2, 4]}],
			"gear": {"chance": 1.0, "rarity": [0, 0, 40, 50, 10]},
			"gear_rolls": [
				{"chance": 0.6, "pool": [["glodhjertet", 1], ["glodsmed_hjelm", 1], ["glodsmed_brystpanser", 1], ["glodsmed_hansker", 1], ["glodsmed_bukser", 1],
					["morkeglassets_stav", 1], ["askevever_hjelm", 1], ["askevever_brystpanser", 1], ["askevever_hansker", 1], ["askevever_bukser", 1],
					["ildfuglens_bue", 1], ["ildfugl_hjelm", 1], ["ildfugl_brystpanser", 1], ["ildfugl_hansker", 1], ["ildfugl_bukser", 1],
					["daggryets_klinge", 1], ["solvokter_hjelm", 1], ["solvokter_brystpanser", 1], ["solvokter_hansker", 1], ["solvokter_bukser", 1]]},
				{"chance": 0.2, "pool": [["lavahjertet", 1]]}]},
		"boss_rules": {
			"phases": [
				{"below": 0.65, "text": "Obsidianvokteren dekker seg med et skall av glass!", "shield": 0.12, "shield_turns": 3, "weights": {"skar": 45}},
				{"below": 0.35, "text": "Sprekker brer seg over Obsidianvokteren. Ilden inni den blusser opp!", "atk": 1.2, "speed": 1.15, "weights": {"rune": 45}},
			],
		},
	}
	M["askefyrsten"] = {"name": "Askefyrsten", "family": "and", "model": "FALLEN_GUARDIAN", "boss": true,
		"desc": "En gang var han fyrste over et rikt land. Nå er han bare aske, ild og hat, og han vil at hele verden skal brenne.",
		"look": {"armor": "3a2422", "trim": "ffb04a", "glow": "ff5a1a", "wings": "2a1a18", "eye": "fff0a0"},
		"scale": 1.15,
		"mult": {"hp": 3.3, "atk": 1.1, "def": 1.1, "spd": 1.05, "xp": 24.0},
		"actions": [
			_a("sverd", "Flammesverd", "%s hugger med et sverd av ild!", 1.0, "heavy_slash", {"weight": 40, "status": ["brann", 0.35]}),
			_a("bolt", "Askekomet", "%s kaster en komet av aske og ild!", 1.15, "shadow", {"weight": 30, "cd": 1, "magic": true, "element": "ild", "status": ["svekket", 0.3]}),
			_a("inferno", "Inferno", "%s sprer vingene ...", 1.7, "smite",
				{"weight": 25, "enrage": 35, "cd": 4, "min_round": 3, "magic": true, "element": "ild", "aoe": true, "pierce": 0.3,
				"charge": "%s sprer vingene, og hele krateret begynner å brenne ...", "status": ["brann", 0.6]}),
		],
		"potion": [1.0, 3],
		"respawn": 2400.0,
		"loot": {"gold": 20.0, "drops": [
				{"item": "askefyrstens_krone", "chance": 1.0},
				{"item": "lavakjerne", "chance": 1.0, "count": [2, 3]},
				{"item": "drakeskjell", "chance": 0.6, "count": [1, 2]}],
			"gear": {"chance": 1.0, "rarity": [0, 0, 20, 55, 25]},
			"gear_rolls": [
				{"chance": 1.0, "pool": [["glodsmed_hjelm", 1], ["glodsmed_brystpanser", 1], ["glodsmed_hansker", 1], ["glodsmed_bukser", 1],
					["askevever_hjelm", 1], ["askevever_brystpanser", 1], ["askevever_hansker", 1], ["askevever_bukser", 1],
					["ildfugl_hjelm", 1], ["ildfugl_brystpanser", 1], ["ildfugl_hansker", 1], ["ildfugl_bukser", 1],
					["solvokter_hjelm", 1], ["solvokter_brystpanser", 1], ["solvokter_hansker", 1], ["solvokter_bukser", 1]]},
				{"chance": 0.35, "pool": [["verdensbrenneren", 1], ["stjernefallets_stav", 1], ["himmelskytteren", 1], ["evighetens_lys", 1]]},
				{"chance": 0.25, "pool": [["dragebeinsamulett", 1]]}]},
		"boss_rules": {
			"phases": [
				{"below": 0.7, "text": "Askefyrsten roper: «Kom, mine glør! Brenn denne inntrengeren!»", "summon": true, "atk": 1.1},
				{"below": 0.45, "text": "Askefyrsten hever et skjold av flammer!", "shield": 0.14, "shield_turns": 3, "weights": {"bolt": 45}},
				{"below": 0.2, "text": "Askefyrsten brøler: «Alt skal bli aske!» Ilden rundt ham blir hvit.", "atk": 1.25, "speed": 1.15,
					"weights": {"inferno": 45}},
			],
			"summon": {"name": "Glødånd", "power": 0.3, "turns": 3, "text": "En glødånd svever inn og brenner deg!"},
		},
	}

	for id: String in M:
		M[id]["id"] = id
	_all = M
	return _all


static func find(id: String) -> Dictionary:
	return all().get(id, {})
