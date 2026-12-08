extends RefCounted
## Indoor combat places (phase 8): since phase 8 no monster walks free in the
## open world. Every monster that used to stand in the open wilds lives in
## one of these caves, camps, ruins and boss rooms, behind an entrance
## circle in its wild area. The battle circles keep their old ids, levels,
## monsters, loot and XP; only the place they stand in has changed.
##
## Same format as area_catalog.gd (area_registry.gd reads both). Extra
## layout key:
##   "intro": {"encounter": id, "speaker": name, "lines": [..]}
##            shown as a dialogue when the hero enters while that monster
##            is there (bosses introduce themselves).

const AREAS := {
	# =====================================================================
	# GREENVALE - the guardian's own chamber under its grove (level 10)
	# =====================================================================
	"vokterens_kammer": {
		"display_name": "Vokterens kammer",
		"subtitle": "~ under de eldgamle røttene våker Skogvokteren ~",
		"kind": "dungeon", "theme": "rotkammer",
		"parent": "skogvokterens_lund", "entrance_position": Vector2(-3.5, -6.0), "return_position": Vector2(-1.4, -3.0),
		"size": Vector2(26, 24), "camera_distance": 19.0,
		"exit_position": Vector2(0, 9.4), "start_position": Vector2(0, 7.6),
		"arena": "cave",
		"layout": {
			"rooms": [
				{"id": "rotgang", "c": Vector2(0, 7), "s": Vector2(6, 6), "kind": "roots"},
				{"id": "kammer", "c": Vector2(0, -3), "s": Vector2(16, 11), "kind": "boss"},
			],
			"halls": [[Vector2(0, 4.5), Vector2(0, 2.0), 3.0]],
			"lights": [Vector2(0, 7), Vector2(-5.5, -3), Vector2(5.5, -3), Vector2(0, -7)],
			"intro": {"encounter": "lund_skogvokter", "speaker": "Skogvokteren",
				"lines": ["Røttene knaker. Noe eldgammelt våkner i mørket.",
					"«Du har trådt inn i mitt kammer, lille vandrer. Skogen tåler ingen inntrengere.»"]},
		},
		"encounters": [
			{"id": "lund_skogvokter", "monster": "skogvokter", "level": 10, "position": Vector2(0, -4)},
		],
	},

	# =====================================================================
	# RAVNEDALEN (level 10-19)
	# =====================================================================
	"goblinleiren": {
		"display_name": "Goblinleiren",
		"subtitle": "~ under palisaden har goblinene gravd seg en hel leir ~",
		"kind": "dungeon", "theme": "leir",
		"parent": "ravnedalen", "entrance_position": Vector2(-3.4, -14.4), "return_position": Vector2(-2.4, -11.8),
		"size": Vector2(44, 40), "camera_distance": 20.0,
		"exit_position": Vector2(0, 18.2), "start_position": Vector2(0, 15.8),
		"arena": "cave",
		"layout": {
			"rooms": [
				{"id": "inngang", "c": Vector2(0, 15), "s": Vector2(12, 8), "kind": "camp"},
				{"id": "storleir", "c": Vector2(0, 1), "s": Vector2(18, 12), "kind": "tents"},
				{"id": "vest", "c": Vector2(-16.5, -1), "s": Vector2(9, 10), "kind": "storage"},
				{"id": "ost", "c": Vector2(16.5, -1), "s": Vector2(9, 10), "kind": "tents"},
				{"id": "hovding", "c": Vector2(0, -14), "s": Vector2(14, 8), "kind": "boss"},
			],
			"halls": [
				[Vector2(0, 11.5), Vector2(0, 6.5), 3.2], [Vector2(-8.5, 0), Vector2(-12.5, 0), 3.0],
				[Vector2(8.5, 0), Vector2(12.5, 0), 3.0], [Vector2(0, -4.5), Vector2(0, -10.5), 3.2],
			],
			"lights": [Vector2(0, 15), Vector2(-5, 1), Vector2(5, 1), Vector2(-16.5, -1), Vector2(16.5, -1), Vector2(0, -14)],
		},
		"signs": [{"text": "Grimtanns hall", "position": Vector2(3.4, -11.4), "rot": -20.0}],
		"encounters": [
			{"id": "rd_goblin_1", "monster": "goblin", "level": 10, "position": Vector2(3.5, 12.5)},
			{"id": "rd_goblin_2", "monster": "goblin", "level": 11, "position": Vector2(-4, 2)},
			{"id": "rd_sjaman_1", "monster": "goblinsjaman", "level": 15, "position": Vector2(16.5, -3)},
			{"id": "rd_kriger_1", "monster": "goblinkriger", "level": 16, "position": Vector2(-16.5, -2.5)},
			{"id": "rd_kriger_2", "monster": "goblinkriger", "level": 17, "position": Vector2(-4.5, -13.5)},
			{"id": "rd_sjaman_2", "monster": "goblinsjaman", "level": 18, "position": Vector2(4.5, -13.5)},
		],
	},
	"grimtanns_hall": {
		"display_name": "Grimtanns hall",
		"subtitle": "~ goblinhøvdingens trone av bein og stjålet jern ~",
		"kind": "dungeon", "theme": "leir",
		"parent": "goblinleiren", "entrance_position": Vector2(0, -16.4), "return_position": Vector2(0, -12.8),
		"size": Vector2(26, 24), "camera_distance": 19.0,
		"exit_position": Vector2(0, 9.4), "start_position": Vector2(0, 7.6),
		"arena": "cave",
		"layout": {
			"rooms": [
				{"id": "forgang", "c": Vector2(0, 7), "s": Vector2(6, 6), "kind": "camp"},
				{"id": "hall", "c": Vector2(0, -3), "s": Vector2(16, 11), "kind": "boss"},
			],
			"halls": [[Vector2(0, 4.5), Vector2(0, 2.0), 3.0]],
			"lights": [Vector2(0, 7), Vector2(-5.5, -3), Vector2(5.5, -3), Vector2(0, -7)],
			"intro": {"encounter": "rd_grimtann", "speaker": "Grimtann",
				"lines": ["«Hvem våger å trampe inn i hallen min?»",
					"«Ravnedalen er MIN! Kom an, så skal du få smake øksa!»"]},
		},
		"encounters": [
			{"id": "rd_grimtann", "monster": "grimtann", "level": 19, "position": Vector2(0, -4)},
		],
	},
	"ulvehulen": {
		"display_name": "Ulvehulen",
		"subtitle": "~ ravnedalens ulver søker ly i det kalde berget ~",
		"kind": "dungeon", "theme": "hule",
		"parent": "ravnedalen", "entrance_position": Vector2(-21.0, -15.6), "return_position": Vector2(-20.0, -13.2),
		"size": Vector2(40, 34), "camera_distance": 20.0,
		"exit_position": Vector2(0, 15.2), "start_position": Vector2(0, 13.0),
		"arena": "cave",
		"layout": {
			"rooms": [
				{"id": "munning", "c": Vector2(0, 12), "s": Vector2(10, 8)},
				{"id": "vesthi", "c": Vector2(-11, 0), "s": Vector2(12, 10), "kind": "den"},
				{"id": "osthi", "c": Vector2(10, -1), "s": Vector2(11, 10), "kind": "den"},
				{"id": "dyp", "c": Vector2(0, -11), "s": Vector2(12, 8), "kind": "nest"},
			],
			"halls": [
				[Vector2(0, 8.5), Vector2(0, -7.5), 3.0], [Vector2(-5.5, 0.5), Vector2(-1.5, 0.5), 3.0],
				[Vector2(1.5, -0.5), Vector2(4.5, -0.5), 3.0],
			],
			"lights": [Vector2(0, 12), Vector2(-11, 0), Vector2(10, -1), Vector2(0, -11), Vector2(0, 2)],
		},
		"encounters": [
			{"id": "rd_ulv_1", "monster": "ulv", "level": 10, "position": Vector2(-12, 1)},
			{"id": "rd_ulv_2", "monster": "ulv", "level": 12, "position": Vector2(10.5, -2)},
			{"id": "rd_ulv_3", "monster": "ulv", "level": 13, "position": Vector2(-3, -11)},
		],
	},
	"grapels_hi": {
		"display_name": "Gråpels' hi",
		"subtitle": "~ flokkens eldste har hulens dypeste kammer for seg selv ~",
		"kind": "dungeon", "theme": "hule",
		"parent": "ulvehulen", "entrance_position": Vector2(3.0, -12.4), "return_position": Vector2(3.0, -9.4),
		"size": Vector2(26, 24), "camera_distance": 19.0,
		"exit_position": Vector2(0, 9.4), "start_position": Vector2(0, 7.6),
		"arena": "cave",
		"layout": {
			"rooms": [
				{"id": "gang", "c": Vector2(0, 7), "s": Vector2(6, 6)},
				{"id": "hi", "c": Vector2(0, -3), "s": Vector2(16, 11), "kind": "boss"},
			],
			"halls": [[Vector2(0, 4.5), Vector2(0, 2.0), 3.0]],
			"lights": [Vector2(0, 7), Vector2(-5.5, -3), Vector2(5.5, -3)],
			"intro": {"encounter": "rd_grapels", "speaker": "Gråpels",
				"lines": ["Et dypt knurr fyller hulen. To gule øyne lyser i mørket.",
					"Gråpels, flokkens eldste, reiser seg for å forsvare hiet sitt!"]},
		},
		"encounters": [
			{"id": "rd_grapels", "monster": "grapels", "level": 16, "position": Vector2(0, -4)},
		],
	},
	"roverskjulet": {
		"display_name": "Røverskjulet",
		"subtitle": "~ under det falne huset gjemmer røverne byttet sitt ~",
		"kind": "house",
		"parent": "ravnedalen", "entrance_position": Vector2(-19.0, 6.6), "return_position": Vector2(-19.4, 10.4),
		"size": Vector2(16, 13), "camera_distance": 18.0,
		"exit_position": Vector2(4.5, 4.9), "start_position": Vector2(4.5, 3.3),
		"arena": "house",
		"encounters": [
			{"id": "rd_rover_1", "monster": "rover", "level": 13, "position": Vector2(-3.5, 2)},
			{"id": "rd_rover_2", "monster": "rover", "level": 14, "position": Vector2(2.5, -2.5)},
			{"id": "rd_rover_3", "monster": "rover", "level": 15, "position": Vector2(-3.5, -3.2)},
		],
	},

	# =====================================================================
	# SKYGGENES SKOG (level 20-29)
	# =====================================================================
	"skyggehulen": {
		"display_name": "Skyggehulen",
		"subtitle": "~ skyggeulver og mørke gobliner deler den fiolette dypet ~",
		"kind": "dungeon", "theme": "skyggehule",
		"parent": "skyggeskog", "entrance_position": Vector2(-9.0, -11.2), "return_position": Vector2(-8.8, -8.6),
		"size": Vector2(44, 38), "camera_distance": 20.0,
		"exit_position": Vector2(0, 16.2), "start_position": Vector2(0, 14.0),
		"arena": "cave",
		"layout": {
			"rooms": [
				{"id": "forhule", "c": Vector2(0, 13), "s": Vector2(12, 8)},
				{"id": "ulvehall", "c": Vector2(-12, 1), "s": Vector2(14, 11), "kind": "den"},
				{"id": "goblinleir", "c": Vector2(12, 0), "s": Vector2(13, 11), "kind": "tents"},
				{"id": "dyp", "c": Vector2(0, -12), "s": Vector2(16, 9), "kind": "nest"},
			],
			"halls": [
				[Vector2(0, 9.5), Vector2(0, -7.5), 3.2], [Vector2(-5.5, 1), Vector2(-1.6, 1), 3.0],
				[Vector2(1.6, 0), Vector2(5.5, 0), 3.0],
			],
			"lights": [Vector2(0, 13), Vector2(-12, 1), Vector2(12, 0), Vector2(0, -12), Vector2(0, 2)],
		},
		"encounters": [
			{"id": "sk_ulv_1", "monster": "skyggeulv", "level": 20, "position": Vector2(-14, 3)},
			{"id": "sk_ulv_2", "monster": "skyggeulv", "level": 21, "position": Vector2(-9.5, -2)},
			{"id": "sk_gob_1", "monster": "mork_goblin", "level": 21, "position": Vector2(10, 2)},
			{"id": "sk_gob_2", "monster": "mork_goblin", "level": 22, "position": Vector2(14, -2.5)},
			{"id": "sk_ulv_3", "monster": "skyggeulv", "level": 23, "position": Vector2(-4.5, -12)},
			{"id": "sk_gob_3", "monster": "mork_goblin", "level": 25, "position": Vector2(4.5, -12)},
		],
	},
	"glemte_tempel": {
		"display_name": "Det glemte tempelet",
		"subtitle": "~ bak steinporten ligger et tempel skogen har slukt ~",
		"kind": "dungeon", "theme": "ruin",
		"parent": "skyggeskog", "entrance_position": Vector2(12.0, -11.0), "return_position": Vector2(10.0, -8.4),
		"size": Vector2(48, 42), "camera_distance": 20.0,
		"exit_position": Vector2(0, 19.2), "start_position": Vector2(0, 17.0),
		"arena": "ruins",
		"layout": {
			"rooms": [
				{"id": "forhall", "c": Vector2(0, 16), "s": Vector2(12, 8), "kind": "statues"},
				{"id": "hovedhall", "c": Vector2(0, 1), "s": Vector2(18, 13)},
				{"id": "vestkrypt", "c": Vector2(-16, 0), "s": Vector2(10, 12), "kind": "crypt"},
				{"id": "ostkrypt", "c": Vector2(16, 0), "s": Vector2(10, 12), "kind": "crypt"},
				{"id": "alter", "c": Vector2(0, -14), "s": Vector2(16, 9), "kind": "statues"},
			],
			"halls": [
				[Vector2(0, 12.5), Vector2(0, 7), 3.2], [Vector2(-8.5, 0), Vector2(-11.5, 0), 3.0],
				[Vector2(8.5, 0), Vector2(11.5, 0), 3.0], [Vector2(0, -5), Vector2(0, -9.5), 3.2],
			],
			"lights": [Vector2(0, 16), Vector2(-5, 1), Vector2(5, 1), Vector2(-16, 0), Vector2(16, 0), Vector2(0, -14)],
		},
		"encounters": [
			{"id": "sk_and_1", "monster": "skogsand", "level": 23, "position": Vector2(-4, 2.5)},
			{"id": "sk_and_2", "monster": "skogsand", "level": 24, "position": Vector2(4, -1.5)},
			{"id": "sk_kriger_1", "monster": "skyggekriger", "level": 25, "position": Vector2(-16, 2)},
			{"id": "sk_kriger_2", "monster": "skyggekriger", "level": 26, "position": Vector2(16, 2)},
			{"id": "sk_jeger_1", "monster": "forbannet_jeger", "level": 27, "position": Vector2(-5, -12.5)},
			{"id": "sk_jeger_2", "monster": "forbannet_jeger", "level": 28, "position": Vector2(5, -12.5)},
			{"id": "sk_kriger_3", "monster": "skyggekriger", "level": 29, "position": Vector2(0, -16)},
		],
	},

	# =====================================================================
	# FROSTFJELLENE (level 25-38)
	# =====================================================================
	"isgrotten": {
		"display_name": "Isgrotten",
		"subtitle": "~ blått lys, evig frost og noe som rører seg i isen ~",
		"kind": "dungeon", "theme": "isgrotte",
		"parent": "frostfjell", "entrance_position": Vector2(-25.4, -21.2), "return_position": Vector2(-23.8, -18.8),
		"size": Vector2(46, 40), "camera_distance": 20.0,
		"exit_position": Vector2(0, 18.2), "start_position": Vector2(0, 16.0),
		"arena": "isgrotte",
		"layout": {
			"rooms": [
				{"id": "munning", "c": Vector2(0, 15), "s": Vector2(12, 8), "kind": "ice"},
				{"id": "isfall", "c": Vector2(-13, 2), "s": Vector2(14, 12), "kind": "ice"},
				{"id": "golemhall", "c": Vector2(12, 1), "s": Vector2(14, 12)},
				{"id": "dyp", "c": Vector2(0, -12), "s": Vector2(16, 10), "kind": "ice"},
			],
			"halls": [
				[Vector2(0, 11.5), Vector2(0, -7.5), 3.2], [Vector2(-6.5, 2), Vector2(-1.6, 2), 3.0],
				[Vector2(1.6, 1), Vector2(5.5, 1), 3.0],
			],
			"lights": [Vector2(0, 15), Vector2(-13, 2), Vector2(12, 1), Vector2(0, -12), Vector2(0, 3)],
		},
		"encounters": [
			{"id": "ff_ulv_1", "monster": "frostulv", "level": 25, "position": Vector2(-14, 4)},
			{"id": "ff_ulv_2", "monster": "frostulv", "level": 26, "position": Vector2(-10, -1)},
			{"id": "ff_golem_1", "monster": "isgolem", "level": 30, "position": Vector2(11, 3)},
			{"id": "ff_golem_2", "monster": "isgolem", "level": 32, "position": Vector2(15, -2)},
			{"id": "ff_ulv_3", "monster": "frostulv", "level": 28, "position": Vector2(-4.5, -12)},
			{"id": "ff_golem_3", "monster": "isgolem", "level": 35, "position": Vector2(4.5, -12.5)},
		],
	},
	"trollgruven": {
		"display_name": "Trollgruven",
		"subtitle": "~ dvergene gravde her en gang. Nå hugger trollene malm ~",
		"kind": "dungeon", "theme": "gruve",
		"parent": "frostfjell", "entrance_position": Vector2(14.0, 2.8), "return_position": Vector2(14.4, 5.4),
		"size": Vector2(48, 40), "camera_distance": 20.0,
		"exit_position": Vector2(0, 18.2), "start_position": Vector2(0, 16.0),
		"arena": "mine",
		"layout": {
			"rooms": [
				{"id": "inngang", "c": Vector2(0, 15), "s": Vector2(12, 8), "kind": "camp"},
				{"id": "kryss", "c": Vector2(0, 1), "s": Vector2(14, 10)},
				{"id": "malm", "c": Vector2(-16, 0), "s": Vector2(10, 12), "kind": "ore"},
				{"id": "lager", "c": Vector2(16, 1), "s": Vector2(10, 10), "kind": "storage"},
				{"id": "trollhall", "c": Vector2(0, -13), "s": Vector2(18, 10)},
			],
			"halls": [
				[Vector2(0, 11.5), Vector2(0, 5.5), 3.4], [Vector2(-6.5, 0), Vector2(-11.5, 0), 3.0],
				[Vector2(6.5, 1), Vector2(11.5, 1), 3.0], [Vector2(0, -3.5), Vector2(0, -8.5), 3.4],
			],
			"rails": [[Vector2(0, 11), Vector2(0, -8)], [Vector2(-7, 0), Vector2(-15, 0)]],
			"lights": [Vector2(0, 15), Vector2(0, 1), Vector2(-16, 0), Vector2(16, 1), Vector2(-5, -13), Vector2(5, -13)],
		},
		"encounters": [
			{"id": "ff_ork_1", "monster": "fjellork", "level": 27, "position": Vector2(3.5, 2)},
			{"id": "ff_ork_2", "monster": "fjellork", "level": 29, "position": Vector2(-16, 2.5)},
			{"id": "ff_ork_3", "monster": "fjellork", "level": 31, "position": Vector2(16, -0.5)},
			{"id": "ff_troll_1", "monster": "frosttroll", "level": 34, "position": Vector2(-5, -13)},
			{"id": "ff_troll_2", "monster": "frosttroll", "level": 36, "position": Vector2(5, -13)},
		],
		"pickups": [
			{"id": "tg_malm", "item": "jernmalm", "count": 3, "position": Vector2(-19.5, -4)},
		],
	},
	"isdragens_reir": {
		"display_name": "Isdragens reir",
		"subtitle": "~ et frossent kammer, glatt som glass og kaldt som døden ~",
		"kind": "dungeon", "theme": "isgrotte",
		"parent": "frostfjell", "entrance_position": Vector2(25.1, -22.8), "return_position": Vector2(23.8, -20.4),
		"size": Vector2(26, 24), "camera_distance": 19.0,
		"exit_position": Vector2(0, 9.4), "start_position": Vector2(0, 7.6),
		"arena": "isgrotte",
		"layout": {
			"rooms": [
				{"id": "gang", "c": Vector2(0, 7), "s": Vector2(6, 6), "kind": "ice"},
				{"id": "reir", "c": Vector2(0, -3), "s": Vector2(16, 11), "kind": "boss"},
			],
			"halls": [[Vector2(0, 4.5), Vector2(0, 2.0), 3.0]],
			"lights": [Vector2(0, 7), Vector2(-5.5, -3), Vector2(5.5, -3), Vector2(0, -7)],
			"intro": {"encounter": "ff_drake", "speaker": "Isdrageungen",
				"lines": ["Isen knaker. En kald pust feier gjennom kammeret.",
					"Isdrageungen sprer vingene og skriker. Den vil ikke dele reiret sitt!"]},
		},
		"encounters": [
			{"id": "ff_drake", "monster": "isdrageunge", "level": 38, "position": Vector2(0, -4)},
		],
	},

	# =====================================================================
	# DE GAMLE RUINENE (level 30-40)
	# =====================================================================
	"ruinhallen": {
		"display_name": "Ruinhallen",
		"subtitle": "~ de døde ridderne holder fortsatt vakt i de falne salene ~",
		"kind": "dungeon", "theme": "ruin",
		"parent": "ruiner", "entrance_position": Vector2(20.5, 14.0), "return_position": Vector2(17.4, 16.0),
		"size": Vector2(42, 36), "camera_distance": 20.0,
		"exit_position": Vector2(0, 16.6), "start_position": Vector2(0, 14.6),
		"arena": "ruins",
		"layout": {
			"rooms": [
				{"id": "forhall", "c": Vector2(0, 13.5), "s": Vector2(12, 8), "kind": "statues"},
				{"id": "ridderhall", "c": Vector2(0, 0), "s": Vector2(18, 12), "kind": "crypt"},
				{"id": "gravkammer", "c": Vector2(-15, -1), "s": Vector2(10, 12), "kind": "crypt"},
			],
			"halls": [[Vector2(0, 10), Vector2(0, 5.5), 3.2], [Vector2(-8.5, 0), Vector2(-10.5, 0), 3.0]],
			"lights": [Vector2(0, 13.5), Vector2(-5, 0), Vector2(5, 0), Vector2(-15, -1)],
		},
		"encounters": [
			{"id": "ru_ridder_1", "monster": "forbannet_ridder", "level": 30, "position": Vector2(-4, 1.5)},
			{"id": "ru_ridder_2", "monster": "forbannet_ridder", "level": 31, "position": Vector2(4, -2)},
			{"id": "ru_and_1", "monster": "gravand", "level": 35, "position": Vector2(-15, 1.5)},
			{"id": "ru_and_2", "monster": "gravand", "level": 37, "position": Vector2(-15, -4)},
		],
	},
	"runekrypten": {
		"display_name": "Runekrypten",
		"subtitle": "~ et underjordisk tempel der runene fortsatt brenner ~",
		"kind": "dungeon", "theme": "tempel",
		"parent": "ruiner", "entrance_position": Vector2(-17.2, -15.2), "return_position": Vector2(-15.4, -12.8),
		"size": Vector2(46, 40), "camera_distance": 20.0,
		"exit_position": Vector2(0, 18.2), "start_position": Vector2(0, 16.0),
		"arena": "temple",
		"layout": {
			"rooms": [
				{"id": "trapp", "c": Vector2(0, 15), "s": Vector2(12, 8), "kind": "shrine"},
				{"id": "runehall", "c": Vector2(0, 1), "s": Vector2(18, 12)},
				{"id": "vest", "c": Vector2(-16, 0), "s": Vector2(10, 12), "kind": "statues"},
				{"id": "ost", "c": Vector2(16, 0), "s": Vector2(10, 12), "kind": "shrine"},
				{"id": "dyp", "c": Vector2(0, -13), "s": Vector2(18, 10), "kind": "statues"},
			],
			"halls": [
				[Vector2(0, 11.5), Vector2(0, 6.5), 3.2], [Vector2(-8.5, 0), Vector2(-11.5, 0), 3.0],
				[Vector2(8.5, 0), Vector2(11.5, 0), 3.0], [Vector2(0, -4.5), Vector2(0, -8.5), 3.2],
			],
			"lights": [Vector2(0, 15), Vector2(-5, 1), Vector2(5, 1), Vector2(-16, 0), Vector2(16, 0), Vector2(0, -13)],
		},
		"encounters": [
			{"id": "ru_vokter_1", "monster": "ruinvokter", "level": 32, "position": Vector2(-4, 2.5)},
			{"id": "ru_vokter_2", "monster": "ruinvokter", "level": 33, "position": Vector2(4, -1.5)},
			{"id": "ru_konstr_1", "monster": "magisk_konstrukt", "level": 34, "position": Vector2(-16, 2)},
			{"id": "ru_konstr_2", "monster": "magisk_konstrukt", "level": 35, "position": Vector2(16, 2)},
			{"id": "ru_eld_1", "monster": "eldgammel_vokter", "level": 38, "position": Vector2(-5, -13)},
			{"id": "ru_eld_2", "monster": "eldgammel_vokter", "level": 40, "position": Vector2(5, -13)},
		],
	},

	# =====================================================================
	# ASKESLETTA (level 40-50)
	# =====================================================================
	"svovelgrotta": {
		"display_name": "Svovelgrotta",
		"subtitle": "~ gule damper, glødende sprekker og noe som kryper i mørket ~",
		"kind": "dungeon", "theme": "lavagrotte",
		"parent": "askesletta", "entrance_position": Vector2(-29.2, -18.4), "return_position": Vector2(-27.6, -16.1),
		"size": Vector2(46, 40), "camera_distance": 20.0,
		"exit_position": Vector2(0, 18.2), "start_position": Vector2(0, 15.8),
		"arena": "lava",
		"layout": {
			"rooms": [
				{"id": "inngang", "c": Vector2(0, 15), "s": Vector2(12, 8), "kind": "lava"},
				{"id": "hovedhule", "c": Vector2(0, 1), "s": Vector2(18, 12)},
				{"id": "vest", "c": Vector2(-16.5, -1), "s": Vector2(9, 10), "kind": "nest"},
				{"id": "ost", "c": Vector2(16.5, -1), "s": Vector2(9, 10), "kind": "lava"},
				{"id": "dyp", "c": Vector2(0, -14), "s": Vector2(14, 8), "kind": "lava"},
			],
			"halls": [
				[Vector2(0, 11.5), Vector2(0, 6.5), 3.2], [Vector2(-8.5, 0), Vector2(-12.5, 0), 3.0],
				[Vector2(8.5, 0), Vector2(12.5, 0), 3.0], [Vector2(0, -4.5), Vector2(0, -10.5), 3.2],
			],
			"lights": [Vector2(0, 15), Vector2(-5, 1), Vector2(5, 1), Vector2(-16.5, -1), Vector2(16.5, -1), Vector2(0, -14)],
		},
		"signs": [{"text": "Svovelmorens reir", "position": Vector2(7.6, -12.4), "rot": -20.0}],
		"encounters": [
			{"id": "sv_kryp_1", "monster": "svovelkryper", "level": 41, "position": Vector2(3.5, 12.5)},
			{"id": "sv_kryp_2", "monster": "svovelkryper", "level": 42, "position": Vector2(-4, 2)},
			{"id": "sv_and_1", "monster": "glodand", "level": 43, "position": Vector2(4, 1)},
			{"id": "sv_ulv_1", "monster": "askeulv", "level": 44, "position": Vector2(-16.5, -2.5)},
			{"id": "sv_ulv_2", "monster": "askeulv", "level": 44, "position": Vector2(-14, 1)},
			{"id": "sv_kryp_3", "monster": "svovelkryper", "level": 45, "position": Vector2(16.5, -3)},
			{"id": "sv_and_2", "monster": "glodand", "level": 46, "position": Vector2(-4.5, -13.5)},
			{"id": "sv_kryp_4", "monster": "svovelkryper", "level": 47, "position": Vector2(4.5, -13.5)},
		],
		"chests": [
			{"id": "sv_kiste_vest", "tier": "vanlig", "position": Vector2(-19.5, 3), "rot": 90.0},
			{"id": "sv_kiste_ost", "tier": "sjelden", "position": Vector2(19.5, 3), "rot": -90.0},
		],
	},
	"svovelmorens_reir": {
		"display_name": "Svovelmorens reir",
		"subtitle": "~ veggene er dekket av egg, og luften smaker gift ~",
		"kind": "dungeon", "theme": "lavagrotte",
		"parent": "svovelgrotta", "entrance_position": Vector2(5.0, -16.6), "return_position": Vector2(3.0, -14.4),
		"requires_level": 47,
		"size": Vector2(26, 24), "camera_distance": 19.0,
		"exit_position": Vector2(0, 9.4), "start_position": Vector2(0, 7.6),
		"arena": "lava",
		"layout": {
			"rooms": [
				{"id": "gang", "c": Vector2(0, 7), "s": Vector2(6, 6), "kind": "nest"},
				{"id": "reir", "c": Vector2(0, -3), "s": Vector2(16, 11), "kind": "boss"},
			],
			"halls": [[Vector2(0, 4.5), Vector2(0, 2.0), 3.0]],
			"lights": [Vector2(0, 7), Vector2(-5.5, -3), Vector2(5.5, -3), Vector2(0, -7)],
			"intro": {"encounter": "sm_boss", "speaker": "Svovelmoren",
				"lines": ["Noe enormt beveger seg i taket. Tråder glitrer gult i lyset fra lavaen.",
					"Svovelmoren senker seg ned foran deg. Åtte øyne gløder. Hun har ventet på mat."]},
		},
		"encounters": [
			{"id": "sm_boss", "monster": "svovelmoren", "level": 50, "position": Vector2(0, -4)},
		],
		"chests": [
			{"id": "sm_kiste_boss", "tier": "boss", "position": Vector2(0, -7.4), "boss": "sm_boss"},
		],
	},
	"askeleiren": {
		"display_name": "Askeleiren",
		"subtitle": "~ kultistene har gravd seg ned under asken for å tilbe ilden ~",
		"kind": "dungeon", "theme": "leir",
		"parent": "askesletta", "entrance_position": Vector2(2.6, -23.9), "return_position": Vector2(3.6, -21.2),
		"requires_level": 43,
		"size": Vector2(44, 40), "camera_distance": 20.0,
		"exit_position": Vector2(0, 18.2), "start_position": Vector2(0, 15.8),
		"arena": "lava",
		"layout": {
			"rooms": [
				{"id": "inngang", "c": Vector2(0, 15), "s": Vector2(12, 8), "kind": "camp"},
				{"id": "storleir", "c": Vector2(0, 1), "s": Vector2(18, 12), "kind": "tents"},
				{"id": "vest", "c": Vector2(-16.5, -1), "s": Vector2(9, 10), "kind": "lava"},
				{"id": "ost", "c": Vector2(16.5, -1), "s": Vector2(9, 10), "kind": "tents"},
				{"id": "alter", "c": Vector2(0, -14), "s": Vector2(14, 8), "kind": "boss"},
			],
			"halls": [
				[Vector2(0, 11.5), Vector2(0, 6.5), 3.2], [Vector2(-8.5, 0), Vector2(-12.5, 0), 3.0],
				[Vector2(8.5, 0), Vector2(12.5, 0), 3.0], [Vector2(0, -4.5), Vector2(0, -10.5), 3.2],
			],
			"lights": [Vector2(0, 15), Vector2(-5, 1), Vector2(5, 1), Vector2(-16.5, -1), Vector2(16.5, -1), Vector2(0, -14)],
		},
		"signs": [{"text": "Ildalteret", "position": Vector2(3.4, -11.4), "rot": -20.0}],
		"encounters": [
			{"id": "al_kult_1", "monster": "askekultist", "level": 45, "position": Vector2(3.5, 12.5)},
			{"id": "al_kult_2", "monster": "askekultist", "level": 46, "position": Vector2(-4, 2)},
			{"id": "al_ulv_1", "monster": "askeulv", "level": 46, "position": Vector2(4, 2)},
			{"id": "al_golem_1", "monster": "lavagolem", "level": 47, "position": Vector2(-16.5, -2.5)},
			{"id": "al_kult_3", "monster": "askekultist", "level": 48, "position": Vector2(16.5, -3)},
			{"id": "al_and_1", "monster": "glodand", "level": 48, "position": Vector2(18, 1)},
			{"id": "al_golem_2", "monster": "lavagolem", "level": 49, "position": Vector2(-4.5, -13.5)},
			{"id": "al_kult_4", "monster": "askekultist", "level": 50, "position": Vector2(4.5, -13.5)},
			{"id": "al_and_2", "monster": "glodand", "level": 50, "position": Vector2(0, -15.5)},
		],
		"chests": [
			{"id": "al_kiste_vest", "tier": "sjelden", "position": Vector2(-19.5, 3), "rot": 90.0},
			{"id": "al_kiste_alter", "tier": "dungeon", "position": Vector2(-5.5, -16.6), "rot": 0.0},
		],
	},

	# =====================================================================
	# ILDFJELLET (level 55-70)
	# =====================================================================
	"obsidiantarnet": {
		"display_name": "Obsidiantårnet",
		"subtitle": "~ et tårn av svart glass, bygget for å holde ilden fanget ~",
		"kind": "dungeon", "theme": "obsidian",
		"parent": "ildfjellet", "entrance_position": Vector2(-14, -14.6), "return_position": Vector2(-14, -12.0),
		"requires_level": 54,
		"size": Vector2(52, 52), "camera_distance": 20.0,
		"exit_position": Vector2(0, 21.8), "start_position": Vector2(0, 19),
		"arena": "obsidian",
		"layout": {
			"rooms": [
				{"id": "trappefot", "c": Vector2(0, 19), "s": Vector2(10, 8), "kind": "shrine"},
				{"id": "glasshall", "c": Vector2(0, 4), "s": Vector2(14, 10)},
				{"id": "vest", "c": Vector2(-19, 4), "s": Vector2(9, 9), "kind": "shrine"},
				{"id": "ost", "c": Vector2(19, 4), "s": Vector2(9, 9), "kind": "statues"},
				{"id": "forkammer", "c": Vector2(0, -10), "s": Vector2(12, 6), "kind": "shrine"},
				{"id": "vokterhall", "c": Vector2(0, -19.5), "s": Vector2(20, 10), "kind": "boss"},
				{"id": "skattkammer", "c": Vector2(19, -17), "s": Vector2(8, 7), "kind": "hidden"},
			],
			"halls": [
				[Vector2(0, 15), Vector2(0, 9), 3.2], [Vector2(-7, 4), Vector2(-14.5, 4), 3.0],
				[Vector2(7, 4), Vector2(14.5, 4), 3.0], [Vector2(0, -1), Vector2(0, -7), 3.4],
				[Vector2(0, -13), Vector2(0, -14.5), 4.0], [Vector2(19, -0.5), Vector2(19, -13.5), 2.6],
			],
			"secrets": [{"id": "glassvegg", "at": Vector2(19, -6), "axis": "z", "w": 2.6, "hidden": ["skattkammer"],
				"text": "Glasset sprekker med en lys klang. Bak det ligger tårnets skattkammer!"}],
			"lights": [Vector2(0, 19), Vector2(-4, 4), Vector2(4, 4), Vector2(-19, 4), Vector2(19, 4), Vector2(0, -10),
				Vector2(-7, -19), Vector2(7, -19), Vector2(19, -17)],
		},
		"signs": [{"text": "Vokterens hall", "position": Vector2(4.4, -8.0), "rot": -20.0}],
		"npcs": [
			{"id": "gorm", "name": "Forsker Gorm", "look": "laerd", "position": Vector2(4.2, 20.6), "rot": 200.0,
				"first": ["Endelig, et levende ansikt! Jeg har sittet fast her nede i tre dager.",
					"Tårnet ble bygget for å holde Askefyrsten fanget i fjellet. Vokteren skulle sørge for det.",
					"Men vokteren tjener fyrsten nå. Så lenge den står, er døra til krateret åpen."],
				"lines": ["Vokteren står i hallen øverst. Når den dekker seg med glass, må du slå gjennom skallet.",
					"Den østlige gangen har en vegg av glass som ikke henger sammen med resten. Jeg har hørt et ekko bak den."]},
		],
		"encounters": [
			{"id": "ot_ridder_1", "monster": "obsidianridder", "level": 55, "position": Vector2(-3, 5)},
			{"id": "ot_prest_1", "monster": "ildprest", "level": 55, "position": Vector2(4, 3)},
			{"id": "ot_ridder_2", "monster": "obsidianridder", "level": 56, "position": Vector2(-19, 5)},
			{"id": "ot_kjempe_1", "monster": "askekjempe", "level": 57, "position": Vector2(19, 6)},
			{"id": "ot_prest_2", "monster": "ildprest", "level": 57, "position": Vector2(17, 3)},
			{"id": "ot_ridder_3", "monster": "obsidianridder", "level": 58, "position": Vector2(-3, -10)},
			{"id": "ot_prest_3", "monster": "ildprest", "level": 58, "position": Vector2(3.5, -10.5)},
			{"id": "ot_kjempe_2", "monster": "askekjempe", "level": 59, "position": Vector2(5, -11)},
			{"id": "ot_boss", "monster": "obsidianvokteren", "level": 60, "position": Vector2(0, -19.5)},
		],
		"chests": [
			{"id": "ot_kiste_boss", "tier": "boss", "position": Vector2(0, -23), "boss": "ot_boss"},
			{"id": "ot_kiste_skjult", "tier": "skjult", "position": Vector2(21.5, -19), "rot": -90.0},
			{"id": "ot_kiste_vest", "tier": "dungeon", "position": Vector2(-22, 7), "rot": 90.0},
		],
	},
	"drakeredet": {
		"display_name": "Flammedrakenes rede",
		"subtitle": "~ beinrester, glødende egg og varmen fra drakenes pust ~",
		"kind": "dungeon", "theme": "lavagrotte",
		"parent": "ildfjellet", "entrance_position": Vector2(23.2, -13.9), "return_position": Vector2(22.4, -11.2),
		"requires_level": 58,
		"size": Vector2(46, 40), "camera_distance": 20.0,
		"exit_position": Vector2(0, 18.2), "start_position": Vector2(0, 16.0),
		"arena": "lava",
		"layout": {
			"rooms": [
				{"id": "trapp", "c": Vector2(0, 15), "s": Vector2(12, 8), "kind": "lava"},
				{"id": "drakehall", "c": Vector2(0, 1), "s": Vector2(18, 12)},
				{"id": "vest", "c": Vector2(-16, 0), "s": Vector2(10, 12), "kind": "nest"},
				{"id": "ost", "c": Vector2(16, 0), "s": Vector2(10, 12), "kind": "lava"},
				{"id": "dyp", "c": Vector2(0, -13), "s": Vector2(18, 10), "kind": "lava"},
			],
			"halls": [
				[Vector2(0, 11.5), Vector2(0, 6.5), 3.2], [Vector2(-8.5, 0), Vector2(-11.5, 0), 3.0],
				[Vector2(8.5, 0), Vector2(11.5, 0), 3.0], [Vector2(0, -4.5), Vector2(0, -8.5), 3.2],
			],
			"lights": [Vector2(0, 15), Vector2(-5, 1), Vector2(5, 1), Vector2(-16, 0), Vector2(16, 0), Vector2(0, -13)],
		},
		"encounters": [
			{"id": "dr_drake_1", "monster": "flammedrake", "level": 60, "position": Vector2(-4, 2.5)},
			{"id": "dr_kult_1", "monster": "askekultist", "level": 61, "position": Vector2(4, -1.5)},
			{"id": "dr_and_1", "monster": "glodand", "level": 61, "position": Vector2(3, 3)},
			{"id": "dr_drake_2", "monster": "flammedrake", "level": 62, "position": Vector2(-16, 2)},
			{"id": "dr_kjempe_1", "monster": "askekjempe", "level": 63, "position": Vector2(16, 2)},
			{"id": "dr_and_2", "monster": "glodand", "level": 63, "position": Vector2(14, -2)},
			{"id": "dr_drake_3", "monster": "flammedrake", "level": 64, "position": Vector2(-5, -13)},
			{"id": "dr_drake_4", "monster": "flammedrake", "level": 66, "position": Vector2(5, -13)},
		],
		"chests": [
			{"id": "dr_kiste_reir", "tier": "dungeon", "position": Vector2(-19.5, 4.5), "rot": 90.0},
			{"id": "dr_kiste_skatt", "tier": "magisk", "position": Vector2(19.5, 4.5), "rot": -90.0},
		],
	},
	"ildfjellets_hjerte": {
		"display_name": "Ildfjellets hjerte",
		"subtitle": "~ krateret der Askefyrsten venter på at verden skal brenne ~",
		"kind": "dungeon", "theme": "lavagrotte",
		"parent": "ildfjellet", "entrance_position": Vector2(2, -26.8), "return_position": Vector2(2, -24.2),
		"requires_level": 64,
		"size": Vector2(40, 40), "camera_distance": 20.0,
		"exit_position": Vector2(0, 17.2), "start_position": Vector2(0, 15.2),
		"arena": "lava",
		"layout": {
			"rooms": [
				{"id": "port", "c": Vector2(0, 14), "s": Vector2(10, 8), "kind": "lava"},
				{"id": "gang", "c": Vector2(0, 2), "s": Vector2(12, 8), "kind": "lava"},
				{"id": "vest", "c": Vector2(-13, 2), "s": Vector2(8, 8), "kind": "lava"},
				{"id": "ost", "c": Vector2(13, 2), "s": Vector2(8, 8), "kind": "nest"},
				{"id": "krater", "c": Vector2(0, -11), "s": Vector2(22, 12), "kind": "boss"},
			],
			"halls": [
				[Vector2(0, 10), Vector2(0, 6), 3.2], [Vector2(-6, 2), Vector2(-9, 2), 3.0],
				[Vector2(6, 2), Vector2(9, 2), 3.0], [Vector2(0, -2), Vector2(0, -5), 3.6],
			],
			"lights": [Vector2(0, 14), Vector2(0, 2), Vector2(-13, 2), Vector2(13, 2), Vector2(-7, -11), Vector2(7, -11), Vector2(0, -15)],
			"intro": {"encounter": "ih_boss", "speaker": "Askefyrsten",
				"lines": ["Varmen slår mot deg som en vegg. Langt der inne reiser en skikkelse av aske og ild seg.",
					"«Så du er den som har slukket mine voktere. Kom nærmere, lille gnist. Jeg skal vise deg hva ekte ild er.»"]},
		},
		"encounters": [
			{"id": "ih_ridder_1", "monster": "obsidianridder", "level": 66, "position": Vector2(-3, 2)},
			{"id": "ih_drake_1", "monster": "flammedrake", "level": 66, "position": Vector2(3, 2)},
			{"id": "ih_golem_1", "monster": "lavagolem", "level": 67, "position": Vector2(-13, 2)},
			{"id": "ih_kjempe_1", "monster": "askekjempe", "level": 68, "position": Vector2(13, 2)},
			{"id": "ih_prest_1", "monster": "ildprest", "level": 68, "position": Vector2(12, 4)},
			{"id": "ih_boss", "monster": "askefyrsten", "level": 70, "position": Vector2(0, -12)},
		],
		"chests": [
			{"id": "ih_kiste_boss", "tier": "boss", "position": Vector2(0, -15.6), "boss": "ih_boss"},
		],
	},
}
