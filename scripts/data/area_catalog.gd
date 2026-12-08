extends RefCounted
## The places of the north as plain data (phase 6): Frostheim with its
## houses, the wilds, the dungeons. area_registry.gd turns every entry into an
## area_data.gd resource (keys = its fields; "kind" may be given as a word).
##
## Houses in a town's layout that name an "area" get their door circle and
## return point automatically (area_registry.gd: _link_doors), so a house and
## its inside can never drift apart.

const AREAS := {
	# =====================================================================
	# FROSTHEIM - the white city of the north (level 20-40 hub)
	# =====================================================================
	"frostheim": {
		"display_name": "Frostheim",
		"subtitle": "~ nordens hvite by, der faklene brenner mot vinteren ~",
		"kind": "town", "theme": "frostheim", "is_town": true,
		"parent": "", "entrance_position": Vector2(0, 21.6), "return_position": Vector2(0, 19.2),
		"entrance_label": "Veien mot Frostheim", "requires_level": 18,
		"size": Vector2(64, 60), "camera_distance": 25.0,
		"exit_position": Vector2(0, 27.3), "start_position": Vector2(0, 24.4),
		"arena": "snow",
		"layout": {
			"levels": "Nivå 20–40", "level_max": 20,
			"plaza": Vector2(0, -4), "plaza_radius": 8.5,
			"gates": {"north": "FROSTFJELLENE", "south": "FROSTHEIM", "west": "SKYGGENES SKOG", "east": "DE GAMLE RUINENE"},
			"houses": [
				{"pos": Vector2(-12, -17), "rot": 0.0, "size": Vector3(11, 8, 3.8), "area": "frostheim_hall",
					"sign": "Jarlens langhus", "banner": "2f5a8a", "path": 6.8},
				{"pos": Vector2(-25, -15), "rot": 0.0, "size": Vector3(7, 6, 3.0), "area": "frostheim_alkymist",
					"sign": "Solveigs urter", "wall": "8a9a92", "path": 5.8},
				{"pos": Vector2(12, -15), "rot": 0.0, "size": Vector3(8, 6.5, 3.2), "area": "frostheim_vapen",
					"sign": "Ulfs våpen", "banner": "8a2f2f", "path": 5.55},
				{"pos": Vector2(23, -15), "rot": 0.0, "size": Vector3(8, 6.5, 3.2), "area": "frostheim_rustning",
					"sign": "Jernskjoldet", "wall": "939aa6", "path": 5.55},
				{"pos": Vector2(-12, 7.5), "rot": 180.0, "size": Vector3(10, 7, 3.8), "area": "frostheim_vertshus",
					"sign": "Den frosne hjort", "roof": "6b3a2a", "path": 5.8},
				{"pos": Vector2(12, 7), "rot": 180.0, "size": Vector3(8, 6.5, 3.2), "area": "frostheim_smie",
					"sign": "Brages smie", "wall": "7d828a", "path": 5.55},
				{"pos": Vector2(-25, 7), "rot": 180.0, "size": Vector3(6.5, 5.5, 2.8), "path": 6.0, "area": "frostheim_ylva"},
				{"pos": Vector2(24, 7), "rot": 180.0, "size": Vector3(6.5, 5.5, 2.8), "path": 6.0, "area": "frostheim_aslak"},
				{"pos": Vector2(-11, 19.5), "rot": 90.0, "size": Vector3(6.5, 5.5, 2.8), "path": 6.3, "area": "frostheim_gudrun"},
				{"pos": Vector2(-22, 19.5), "rot": 90.0, "size": Vector3(6.5, 5.5, 2.8), "path": 2.5, "lit": false},
				{"pos": Vector2(11, 19.5), "rot": -90.0, "size": Vector3(6.5, 5.5, 2.8), "path": 5.8},
				{"pos": Vector2(22, 19.5), "rot": -90.0, "size": Vector3(6.5, 5.5, 2.8), "path": 2.5},
				{"pos": Vector2(-24, -26), "rot": 0.0, "size": Vector3(6.5, 5.5, 2.8), "path": 3.0},
				{"pos": Vector2(-12.5, -26), "rot": 0.0, "size": Vector3(6.0, 5.0, 2.6), "path": 1.2, "lit": false},
				{"pos": Vector2(12.5, -26), "rot": 0.0, "size": Vector3(6.5, 5.5, 2.8), "path": 3.0},
				{"pos": Vector2(24, -26), "rot": 0.0, "size": Vector3(6.5, 5.5, 2.8), "path": 3.0},
			],
		},
		"signs": [
			{"text": "Torget", "position": Vector2(-3.4, 16.5), "rot": 30.0},
			{"text": "Skyggenes skog", "position": Vector2(-20.5, -6.9), "rot": 30.0},
			{"text": "De gamle ruinene", "position": Vector2(19.5, -6.9), "rot": 30.0},
			{"text": "Frostfjellene", "position": Vector2(-3.6, -21.5), "rot": 30.0},
		],
		"npcs": [
			{"id": "torvik", "name": "Vaktkaptein Torvik", "look": "nordvakt", "position": Vector2(3.6, 22.6), "rot": 210.0,
				"first": [
					"Stans der! ... Å, en reisende fra sør. Det er sjelden noen kommer seg over passet i disse dager.",
					"Jeg er Torvik, kaptein for byvakten i Frostheim. Velkommen innenfor murene, {navn}.",
					"Men jeg skal ikke lyve for deg: skyggene har kommet nærmere. Ulvene i skogen vest for byen har fått øyne som gløder i mørket.",
					"Byen trenger sterke armer. En {klasse} som deg kan gjøre en forskjell her.",
				],
				"lines": [
					"Hold øynene åpne utenfor murene, {navn}.",
					"Nordporten fører til Frostfjellene. Der oppe overlever bare de sterkeste.",
					"Jarlen holder hoff i langhuset ved torget. Hun lytter til folk som har gjort seg fortjent til det.",
				]},
			{"id": "eivind", "name": "Vakt Eivind", "look": "nordvakt", "position": Vector2(3.8, -25.6), "rot": 200.0,
				"first": [
					"Nordporten er åpen, men jeg anbefaler den ikke. Frostfjellene er ingen søndagstur.",
					"Isgolemer, troll og verre ting. Kom tilbake når du har mer erfaring, så skal jeg slippe deg gjennom.",
				],
				"lines": [
					"Fjellpasset er stengt for alle under nivå 25. Jarlens ordre.",
					"Det sies at en ung isdrage har slått seg ned ved den gamle broen.",
				]},
		],
	},

	# =====================================================================
	# GREENVALE - shops and homes round the plaza (phase 9: the villagers
	# moved indoors). Door circles stand just in front of each house door.
	# =====================================================================
	"greenvale_vapen": {
		"display_name": "Torsteins våpen", "subtitle": "~ gode klinger for skogens farer ~",
		"kind": "house", "theme": "green_interior", "interior": "vapen", "door": true,
		"parent": "", "entrance_position": Vector2(-8.0, -4.15), "return_position": Vector2(-8.0, -2.75),
		"size": Vector2(12, 10), "camera_distance": 16.0,
		"exit_position": Vector2(3.2, 3.9), "start_position": Vector2(3.2, 2.4), "arena": "house",
		"npcs": [
			{"id": "torstein", "name": "Våpenhandler Torstein", "look": "kjopmann", "position": Vector2(-0.5, -2.4), "shop": "greenvale_vapen",
				"first": [],
				"lines": [
					"Et godt våpen er en god venn, {navn}. Ta en titt.",
					"Bedre klinger finner du nok i nord, men for skogen er dette det beste.",
				]},
		],
	},
	"greenvale_rustning": {
		"display_name": "Ragnas rustninger", "subtitle": "~ hjelmer, brynjer og skjold fra dalen ~",
		"kind": "house", "theme": "green_interior", "interior": "rustning", "door": true,
		"parent": "", "entrance_position": Vector2(-15.5, -4.65), "return_position": Vector2(-15.5, -3.25),
		"size": Vector2(12, 10), "camera_distance": 16.0,
		"exit_position": Vector2(3.2, 3.9), "start_position": Vector2(3.2, 2.4), "arena": "house",
		"npcs": [
			{"id": "ragna", "name": "Rustningsmaker Ragna", "look": "rustningsmaker", "position": Vector2(0.5, -2.4), "shop": "greenvale_rustning",
				"first": [],
				"lines": [
					"En goblinkniv stopper ikke ved en skjorte, {navn}. Kjøp noe solid.",
					"Hjelmer, brynjer, skjold. Alt sydd og smidd her i dalen.",
				]},
		],
	},
	"greenvale_alkymist": {
		"display_name": "Livs urter", "subtitle": "~ drikker, urter og eliksirer ~",
		"kind": "house", "theme": "green_interior", "interior": "alkymist", "door": true,
		"parent": "", "entrance_position": Vector2(16.0, -5.3), "return_position": Vector2(16.0, -3.9),
		"size": Vector2(12, 10), "camera_distance": 16.0,
		"exit_position": Vector2(3.2, 3.9), "start_position": Vector2(3.2, 2.4), "arena": "house",
		"npcs": [
			{"id": "liv", "name": "Urtekone Liv", "look": "alkymist", "position": Vector2(0.0, -2.4), "shop": "greenvale_alkymist",
				"first": [],
				"lines": [
					"Drikker for sår og tretthet, og eliksirer for de modige.",
					"Har du materialer, kan jeg brygge noe sterkere til deg, {navn}.",
				]},
		],
	},
	"greenvale_vertshus": {
		"display_name": "Den gylne kjelen", "subtitle": "~ honningte, stuing og varme rykter ~",
		"kind": "house", "theme": "green_interior", "interior": "vertshus", "door": true,
		"parent": "", "entrance_position": Vector2(8.5, -4.9), "return_position": Vector2(8.5, -3.5),
		"size": Vector2(14, 11), "camera_distance": 17.0,
		"exit_position": Vector2(3.5, 4.3), "start_position": Vector2(3.5, 2.8), "arena": "house",
		"npcs": [
			{"id": "hilde", "name": "Vertinne Hilde", "look": "vert", "position": Vector2(2.0, -3.4),
				"first": [],
				"lines": [
					"Velkommen til Den gylne kjelen! Sett deg ned og hvil beina.",
					"Honningteen er laget på blomstene fra engene rundt Greenvale.",
					"Eventyrere som deg forteller de beste historiene, {navn}.",
				]},
			{"id": "ingrid", "name": "Landsbyboer Ingrid", "look": "bonde", "position": Vector2(-1.6, 0.4), "rot": 200.0,
				"first": [],
				"lines": [
					"Det er så fint her i Greenvale når sola skinner.",
					"Har du smakt honningteen her på Den gylne kjelen? Den er himmelsk.",
				]},
		],
	},
	"greenvale_jakt": {
		"display_name": "Sigrids jakthytte", "subtitle": "~ skinn, buer og spor fra skogen ~",
		"kind": "house", "theme": "green_interior", "interior": "jakt", "door": true,
		"parent": "", "entrance_position": Vector2(8.5, 5.15), "return_position": Vector2(8.5, 3.75),
		"size": Vector2(12, 10), "camera_distance": 16.0,
		"exit_position": Vector2(3.2, 3.9), "start_position": Vector2(3.2, 2.4), "arena": "house",
		"npcs": [
			{"id": "jeger", "name": "Jeger Sigrid", "look": "jeger", "position": Vector2(0.8, -1.0), "rot": 20.0,
				"first": [],
				"lines": [
					"Fersk ulvespor ved hiet i øst. De blir dristigere.",
					"En god jeger lytter mer enn hun snakker, {navn}.",
				]},
		],
	},

	# --- Houses in Frostheim (door circles are linked from the layout) ---
	"frostheim_gudrun": {
		"display_name": "Gudruns hus", "subtitle": "~ et lys i vinduet for den som er borte ~",
		"kind": "house", "theme": "frost_interior", "interior": "hjem",
		"size": Vector2(12, 10), "camera_distance": 16.0,
		"exit_position": Vector2(3.2, 3.9), "start_position": Vector2(3.2, 2.4), "arena": "house",
		"npcs": [
			{"id": "gudrun", "name": "Gudrun", "look": "bybo", "position": Vector2(1.6, -1.6), "rot": 200.0,
				"first": [
					"Unnskyld ... du er ikke fra Frostheim, er du? Du har sett mye, kanskje?",
					"Mannen min, Håkon, arbeider i den gamle gruven i skogen. Han skulle vært hjemme for åtte dager siden.",
					"Ingen vil gå og lete. Alle sier at skogen er forbannet nå.",
				],
				"lines": [
					"Hver kveld setter jeg et lys i vinduet til Håkon.",
					"Den gamle gruven ligger dypt inne i Skyggenes skog. Det sies at noe har tatt den over.",
				]},
		],
	},
	"frostheim_ylva": {
		"display_name": "Ylvas jakthytte", "subtitle": "~ skinn og buer ved skogens port ~",
		"kind": "house", "theme": "frost_interior", "interior": "jakt",
		"size": Vector2(12, 10), "camera_distance": 16.0,
		"exit_position": Vector2(3.2, 3.9), "start_position": Vector2(3.2, 2.4), "arena": "house",
		"npcs": [
			{"id": "ylva", "name": "Jeger Ylva", "look": "ylva", "position": Vector2(0.8, -1.0), "rot": 20.0,
				"first": [
					"Stille ... hører du det? Ingenting. Ikke en fugl. Slik har skogen vært i tre måner nå.",
					"Jeg heter Ylva. Jeg har jaktet i Skyggenes skog siden jeg var en jentunge, men nå kjenner jeg den ikke igjen.",
					"Trærne står svartere, tåken ligger tyngre, og dyrene ... de har blitt noe annet.",
				],
				"lines": [
					"Vestporten fører rett inn i Skyggenes skog. Gå aldri dit uten en helsedrikk i beltet.",
					"Frostulvene oppe i fjellet jakter i flokk. Ta dem én om gangen.",
				]},
		],
	},
	"frostheim_aslak": {
		"display_name": "Aslaks studerkammer", "subtitle": "~ gamle skrifter og runer fra ruinene ~",
		"kind": "house", "theme": "frost_interior", "interior": "studie",
		"size": Vector2(12, 10), "camera_distance": 16.0,
		"exit_position": Vector2(3.2, 3.9), "start_position": Vector2(3.2, 2.4), "arena": "house",
		"npcs": [
			{"id": "aslak", "name": "Lærde Aslak", "look": "laerd", "position": Vector2(0.8, 0.0), "rot": 200.0,
				"first": [
					"Ah! En som ikke ser på meg som en gal gammel mann. Velkommen, velkommen!",
					"Aslak, lærd og samler av gamle skrifter. Jeg studerer ruinene øst for byen - restene av et rike som var gammelt da Frostheim var ung.",
					"Runene der borte har begynt å lyse om natten, {navn}. Noe våkner under steinene. Noe som har sovet i tusen år.",
				],
				"lines": [
					"Østporten fører til De gamle ruinene. Vær forsiktig med statuene - ikke alle er bare stein.",
					"Det sies at Skyggetempelet under ruinene ble bygget for å holde noe inne, ikke ute.",
				]},
		],
	},
	"frostheim_vapen": {
		"display_name": "Ulfs våpen", "subtitle": "~ stål for alle som tør å bruke det ~",
		"kind": "house", "theme": "frost_interior", "interior": "vapen",
		"size": Vector2(14, 11), "camera_distance": 17.0,
		"exit_position": Vector2(3.5, 4.3), "start_position": Vector2(3.5, 2.8), "arena": "house",
		"npcs": [
			{"id": "ulf", "name": "Våpensmed Ulf", "look": "kjopmann", "position": Vector2(-0.5, -3.0), "shop": "frostheim_vapen",
				"first": [
					"Velkommen til Ulfs våpen! Det beste stålet nord for fjellene, og det sier ikke bare jeg.",
					"Jeg har klinger for krigere, staver for magikere, buer for jegere og hellige sverd for paladiner.",
					"Men utstyret mitt er ikke for nybegynnere. Du må ha kjent kampens tyngde før du kan bære det.",
				],
				"lines": [
					"Se deg om, {navn}. Alt her er smidd i Frostheim.",
					"Våpnene med frostrunen biter hardere enn kulden selv.",
				]},
		],
	},
	"frostheim_rustning": {
		"display_name": "Jernskjoldet", "subtitle": "~ rustninger som tåler nordens vinter ~",
		"kind": "house", "theme": "frost_interior", "interior": "rustning",
		"size": Vector2(14, 11), "camera_distance": 17.0,
		"exit_position": Vector2(3.5, 4.3), "start_position": Vector2(3.5, 2.8), "arena": "house",
		"npcs": [
			{"id": "astrid", "name": "Astrid Jernskjold", "look": "rustningsmaker", "position": Vector2(1.5, -3.0), "shop": "frostheim_rustning",
				"first": [
					"En rustning er ikke bare metall, reisende. Den er løftet om at du kommer hjem igjen.",
					"Jeg er Astrid. Min far smidde rustningen til jarlens livvakt, og hans far før ham.",
					"Hjelmer, brynjer, bukser, støvler og hansker - for tunge og lette skuldre, og kapper for de som kaster magi.",
				],
				"lines": [
					"Et helt sett gir mer enn delene hver for seg. Det er gammel nordisk smiekunst.",
					"Kom tilbake når du trenger noe bedre, {navn}.",
				]},
		],
	},
	"frostheim_alkymist": {
		"display_name": "Solveigs urter", "subtitle": "~ drikker, salver og gamle oppskrifter ~",
		"kind": "house", "theme": "frost_interior", "interior": "alkymist",
		"size": Vector2(13, 10), "camera_distance": 16.0,
		"exit_position": Vector2(3.2, 3.8), "start_position": Vector2(3.2, 2.4), "arena": "house",
		"npcs": [
			{"id": "solveig", "name": "Alkymist Solveig", "look": "alkymist", "position": Vector2(0.5, -2.8), "shop": "frostheim_alkymist",
				"first": [
					"Pass deg for kjelen, kjære. Den biter hvis du kommer for nær.",
					"Solveig heter jeg, og jeg har blandet drikker her i snart femti vintre.",
					"Helsedrikker, manadrikker og et par sterkere ting for den som har gull og mot.",
				],
				"lines": [
					"Skyggeessens ... det er det jeg trenger mest om dagen. Skogen er full av den nå.",
					"En sterk helsedrikk kan redde livet ditt i Skyggetempelet.",
				]},
		],
	},
	"frostheim_vertshus": {
		"display_name": "Den frosne hjort", "subtitle": "~ varm mjød, varme sanger og varme rykter ~",
		"kind": "house", "theme": "frost_interior", "interior": "vertshus",
		"size": Vector2(16, 12), "camera_distance": 18.0,
		"exit_position": Vector2(5.0, 4.7), "start_position": Vector2(5.0, 3.2), "arena": "house",
		"npcs": [
			{"id": "gunnar", "name": "Vert Gunnar", "look": "vert", "position": Vector2(3.0, -3.8), "shop": "frostheim_vertshus",
				"first": [
					"Inn med deg, inn med deg! Lukk døra, kulda spiser varmen min.",
					"Gunnar, vert på Den frosne hjort. Her får du mjød, stuing og alle ryktene i byen.",
					"Trenger du noe til reisen, har jeg litt av hvert bak disken.",
				],
				"lines": [
					"Sies at gruvearbeiderne hørte trommer dypt nede i gruven før de forsvant.",
					"En skål for helten fra sør! ... Det er deg, {navn}.",
				]},
			{"id": "sigvard", "name": "Skalden Sigvard", "look": "laerd", "position": Vector2(-5.2, 1.0), "rot": 70.0,
				"first": [
					"Sett deg, fremmede, og hør sagaen om Frostheim!",
					"For tusen år siden sto et tempel der ruinene ligger nå. En vokter ble satt til å holde mørket fanget under steinene.",
					"Men selv voktere blir trette. Og når en vokter faller ... da faller også muren mot mørket.",
					"Det er bare en gammel sang, sier de. Men gamle sanger har en vane med å bli sanne.",
				],
				"lines": [
					"Den falne vokteren ... jeg skriver fortsatt på det siste verset.",
					"Gruvens herre var en gang en mann, sier noen. En grådig mann som gravde for dypt.",
				]},
		],
	},
	"frostheim_smie": {
		"display_name": "Brages smie", "subtitle": "~ der jern blir til skjold og ringer ~",
		"kind": "house", "theme": "frost_interior", "interior": "smed",
		"size": Vector2(14, 11), "camera_distance": 17.0,
		"exit_position": Vector2(3.5, 4.3), "start_position": Vector2(3.5, 2.8), "arena": "house",
		"npcs": [
			{"id": "brage", "name": "Smed Brage", "look": "brage", "position": Vector2(1.5, -3.0), "shop": "frostheim_smed",
				"first": [
					"Hmf. Enda en eventyrer. Du har vel kommet for å kjøpe noe, ikke for å prate.",
					"Jeg er Brage. Jeg smir skjold, ringer og amuletter. Halvard i Greenvale lærte faget hos meg, om du kan tro det.",
					"Men jernet er i ferd med å ta slutt. Gruven er stengt, og malmen ligger der nede i mørket.",
				],
				"lines": [
					"Frostkrystaller fra fjellet gir stålet en egg som aldri sløves.",
					"Et godt skjold er verdt mer enn ti sverd, {navn}.",
				]},
		],
	},
	"frostheim_hall": {
		"display_name": "Jarlens langhus", "subtitle": "~ hjertet av Frostheim ~",
		"kind": "house", "theme": "frost_interior", "interior": "hall",
		"size": Vector2(18, 14), "camera_distance": 19.0,
		"exit_position": Vector2(5.5, 5.6), "start_position": Vector2(5.5, 4.0), "arena": "house",
		"npcs": [
			{"id": "ragnhild", "name": "Jarl Ragnhild", "look": "jarl", "position": Vector2(0.0, -3.5),
				"first": [
					"Så du er helten fra Greenvale. Ryktet ditt har nådd lenger nord enn du skulle tro.",
					"Jeg er Ragnhild, jarl av Frostheim. Min slekt har voktet denne byen i tolv generasjoner.",
					"Jeg skal være ærlig: vi står ved en avgrunn. Skygger i skogen, troll i fjellet og lys i ruinene som ingen kan forklare.",
					"Frostheim trenger noen som kan gå dit mine krigere ikke lenger våger å gå.",
				],
				"lines": [
					"Frostheim husker sine venner, {navn}.",
					"Snakk med folket mitt. Mange av dem trenger hjelp mer enn de tør å si.",
				]},
			{"id": "huskarl", "name": "Huskarl Bjarne", "look": "nordvakt", "position": Vector2(-3.2, -4.6), "rot": 40.0,
				"first": [],
				"lines": [
					"Jarlen har ikke sovet på tre netter. Bekymringene tynger henne.",
					"Oppfør deg, fremmede. Dette er jarlens hall.",
				]},
		],
	},
	# =====================================================================
	# RAVNEDALEN - Greenvale's outlands (level 10-19)
	# =====================================================================
	"ravnedalen": {
		"display_name": "Ravnedalen",
		"subtitle": "~ villmarken nord for Greenvale, der goblinene samler seg ~",
		"kind": "wilds", "theme": "utmark",
		"parent": "", "entrance_position": Vector2(19.0, -18.6), "return_position": Vector2(17.0, -16.6),
		"requires_level": 9,
		"size": Vector2(58, 50), "camera_distance": 24.0,
		"exit_position": Vector2(0, 22.4), "start_position": Vector2(0, 20.0),
		"arena": "forest",
		"layout": {
			"trees": 70, "rocks": 22, "props": 14,
			"paths": [
				[Vector2(0, 25), Vector2(0, 10), 3.0], [Vector2(0, 10), Vector2(-13, 2), 2.6],
				[Vector2(0, 10), Vector2(13, 2), 2.6], [Vector2(-13, 2), Vector2(-8, -12), 2.4],
				[Vector2(13, 2), Vector2(9, -12), 2.4], [Vector2(-8, -12), Vector2(0, -10.5), 2.4],
				[Vector2(9, -12), Vector2(0, -10.5), 2.4], [Vector2(-13, 2), Vector2(-21, -12), 2.0],
			],
			"landmarks": [
				{"type": "camp", "pos": Vector2(0, -17.5), "radius": 7.0, "rot": 0.0},
				{"type": "ruin_house", "pos": Vector2(-19, 6), "rot": 25.0},
				{"type": "tower", "pos": Vector2(20, 12)},
				{"type": "pond", "pos": Vector2(19, -6), "radius": 3.4},
				{"type": "den", "pos": Vector2(-22, -18.5), "rot": 20.0},
				{"type": "fence", "pos": Vector2(-24, 10), "rot": 0.0, "length": 6.0},
				{"type": "campfire", "pos": Vector2(-13, 9)},
			],
		},
		"signs": [{"text": "Ravnedalen", "position": Vector2(-2.4, 18.0), "rot": 30.0}],
		# Phase 8: the monsters live in the caves and ruins behind the
		# entrances here (combat_area_catalog.gd). The wilds are safe.
		"chests": [
			{"id": "rd_kiste_hus", "tier": "vanlig", "position": Vector2(-16.5, 9.5), "rot": 200.0},
			{"id": "rd_kiste_taarn", "tier": "sjelden", "position": Vector2(17.5, 14.5), "rot": 160.0},
			{"id": "rd_kiste_leir", "tier": "magisk", "position": Vector2(4.5, -21.0), "rot": 200.0},
			{"id": "rd_kiste_hi", "tier": "skjult", "position": Vector2(-25.5, -21.0), "rot": 150.0},
		],
	},

	# =====================================================================
	# SKYGGENES SKOG - west of Frostheim (level 20-30)
	# =====================================================================
	"skyggeskog": {
		"display_name": "Skyggenes skog",
		"subtitle": "~ der tåken aldri letter og lysene lokker deg bort fra stien ~",
		"kind": "wilds", "theme": "skyggeskog",
		"parent": "frostheim", "entrance_position": Vector2(-28.8, -4.0), "return_position": Vector2(-26.4, -4.0),
		"requires_level": 20,
		"size": Vector2(60, 54), "camera_distance": 23.0,
		"exit_position": Vector2(27.2, 0), "start_position": Vector2(24.6, 0),
		"arena": "darkforest",
		"layout": {
			"trees": 85, "rocks": 14, "props": 18,
			"paths": [
				[Vector2(30, 0), Vector2(15, 2), 2.6], [Vector2(15, 2), Vector2(3, -4), 2.4],
				[Vector2(3, -4), Vector2(-10, -1), 2.4], [Vector2(-10, -1), Vector2(-19, 8), 2.2],
				[Vector2(3, -4), Vector2(-3, -15), 2.2], [Vector2(15, 2), Vector2(15, 14), 2.0],
				[Vector2(-10, -1), Vector2(-9, -10.5), 1.8], [Vector2(3, -4), Vector2(11, -9.5), 1.8],
			],
			"landmarks": [
				{"type": "ruin_house", "pos": Vector2(-20, 13), "rot": -20.0},
				{"type": "tower", "pos": Vector2(-24, -2)},
				{"type": "arch", "pos": Vector2(0, -9.5), "rot": 20.0},
				{"type": "shrine", "pos": Vector2(17, 19)},
				{"type": "mine_mouth", "pos": Vector2(-4, -22), "rot": 0.0},
				{"type": "grove", "pos": Vector2(-21, -16), "radius": 4.0, "rot": 60.0},
				{"type": "wisps", "pos": Vector2(-8, 16), "count": 3},
				{"type": "wisps", "pos": Vector2(10, -14), "count": 2},
				{"type": "ruin_house", "pos": Vector2(22, -15), "rot": 40.0},
				{"type": "cave_mouth", "pos": Vector2(-9, -14), "rot": 0.0},
				{"type": "arch", "pos": Vector2(12, -11), "rot": -40.0},
			],
		},
		"signs": [{"text": "Til gruven", "position": Vector2(1.0, -17.0), "rot": 20.0}],
		# Phase 8: the monsters live in the caves and ruins behind the
		# entrances here (combat_area_catalog.gd). The wilds are safe.
		"chests": [
			{"id": "sk_kiste_hus", "tier": "vanlig", "position": Vector2(-17.5, 16.5), "rot": 200.0},
			{"id": "sk_kiste_ruin", "tier": "sjelden", "position": Vector2(19.5, -17.5), "rot": 220.0},
			{"id": "sk_kiste_helligdom", "tier": "magisk", "position": Vector2(20.0, 20.5), "rot": 200.0},
			{"id": "sk_kiste_lund", "tier": "skjult", "position": Vector2(-23.0, -18.0), "rot": 120.0},
		],
	},

	# =====================================================================
	# FROSTFJELLENE - north of Frostheim (level 25-40)
	# =====================================================================
	"frostfjell": {
		"display_name": "Frostfjellene",
		"subtitle": "~ isvind, stup og troll som vokter passene ~",
		"kind": "wilds", "theme": "frostfjell",
		"parent": "frostheim", "entrance_position": Vector2(0, -27.2), "return_position": Vector2(0, -24.4),
		"requires_level": 25,
		"size": Vector2(64, 58), "camera_distance": 24.0,
		"exit_position": Vector2(0, 26.4), "start_position": Vector2(0, 23.8),
		"arena": "mountain",
		"layout": {
			"trees": 34, "rocks": 26, "props": 16,
			"paths": [
				[Vector2(0, 29), Vector2(0, 14), 2.8], [Vector2(0, 14), Vector2(-14, 8), 2.4],
				[Vector2(0, 14), Vector2(15, 6), 2.4], [Vector2(-14, 8), Vector2(-12, -2), 2.4],
				[Vector2(-12, -10), Vector2(-4, -16), 2.4], [Vector2(-4, -16), Vector2(12, -14), 2.2],
				[Vector2(-4, -16), Vector2(-20, -20), 2.2], [Vector2(12, -14), Vector2(20, -20), 1.6],
				[Vector2(15, 6), Vector2(14, 3), 2.0],
			],
			"landmarks": [
				{"type": "cliff", "from": Vector2(-32, 15), "to": Vector2(-9, 18), "height": 6.0, "thickness": 3.2},
				{"type": "cliff", "from": Vector2(24, 12), "to": Vector2(32, 14), "height": 6.0, "thickness": 3.2},
				{"type": "cliff", "from": Vector2(4, -2), "to": Vector2(28, -1), "height": 5.0, "thickness": 3.0},
				{"type": "chasm", "z": -6.0, "width": 4.0, "bridges": [-12.0]},
				{"type": "cliff", "from": Vector2(16, -8.5), "to": Vector2(15.8, -13.2), "height": 7.0, "thickness": 3.0},
				{"type": "cliff", "from": Vector2(15.3, -20.5), "to": Vector2(15, -27), "height": 7.0, "thickness": 3.0},
				{"type": "lake", "pos": Vector2(13, 18), "radius": 4.5},
				{"type": "cave_mouth", "pos": Vector2(-27, -24), "rot": 30.0},
				{"type": "cave_mouth", "pos": Vector2(26, -25.5), "rot": -20.0},
				{"type": "campfire", "pos": Vector2(-6, 21)},
				{"type": "mine_mouth", "pos": Vector2(14, 0.4), "rot": 0.0},
			],
		},
		"signs": [{"text": "Broen", "position": Vector2(-15.0, 0.0), "rot": 30.0}],
		# Phase 8: the monsters live in the caves and ruins behind the
		# entrances here (combat_area_catalog.gd). The wilds are safe.
		"chests": [
			{"id": "ff_kiste_leir", "tier": "vanlig", "position": Vector2(-9.0, 22.0), "rot": 160.0},
			{"id": "ff_kiste_sjo", "tier": "sjelden", "position": Vector2(19.5, 20.0), "rot": 200.0},
			{"id": "ff_kiste_reir", "tier": "magisk", "position": Vector2(28.8, -19.6), "rot": 200.0},
			{"id": "ff_kiste_hule", "tier": "skjult", "position": Vector2(-21.5, -23.5), "rot": 150.0},
		],
	},

	# =====================================================================
	# DE GAMLE RUINENE - east of Frostheim (level 30-40)
	# =====================================================================
	"ruiner": {
		"display_name": "De gamle ruinene",
		"subtitle": "~ restene av et rike som var gammelt før Frostheim ble bygget ~",
		"kind": "wilds", "theme": "ruiner",
		"parent": "frostheim", "entrance_position": Vector2(28.8, -4.0), "return_position": Vector2(26.4, -4.0),
		"requires_level": 30,
		"size": Vector2(60, 54), "camera_distance": 24.0,
		"exit_position": Vector2(-27.2, 0), "start_position": Vector2(-24.6, 0),
		"arena": "ruins",
		"layout": {
			"trees": 26, "rocks": 12, "props": 20,
			"paths": [
				[Vector2(-30, 0), Vector2(-4, 0), 3.4], [Vector2(-4, 0), Vector2(0, -9), 3.0],
				[Vector2(-4, 0), Vector2(14, 6), 2.4], [Vector2(14, 6), Vector2(20, 13), 2.0],
				[Vector2(-4, 0), Vector2(-8, 15), 2.4], [Vector2(0, -9), Vector2(-16, -15), 2.2],
				[Vector2(0, -9), Vector2(16, -15), 2.2], [Vector2(14, 6), Vector2(31, 0), 2.6],
			],
			"landmarks": [
				{"type": "columns", "from": Vector2(-24, 0), "to": Vector2(-8, 0), "spacing": 4.0, "offset": 3.0},
				{"type": "runes", "pos": Vector2(-4, 0), "radius": 3.0, "color": "b07aff"},
				{"type": "statue", "pos": Vector2(-8, -4.5), "rot": 30.0},
				{"type": "statue", "pos": Vector2(-8, 4.5), "rot": 150.0, "broken": true},
				{"type": "temple", "pos": Vector2(0, -17), "size": Vector2(12, 9), "rot": 0.0, "stairs": true},
				{"type": "temple", "pos": Vector2(-19, -20), "size": Vector2(8, 6), "rot": 20.0},
				{"type": "obelisk", "pos": Vector2(10, -6)},
				{"type": "obelisk", "pos": Vector2(-14, 9)},
				{"type": "walls", "pos": Vector2(20, 16), "size": Vector2(10, 8), "gaps": ["w"], "height": 2.6},
				{"type": "runes", "pos": Vector2(20, -17), "radius": 2.2, "color": "6af0ff"},
				{"type": "statue", "pos": Vector2(16, 0), "rot": -60.0, "broken": true},
			],
		},
		"signs": [{"text": "Skyggetempelet", "position": Vector2(-3.0, -8.0), "rot": 30.0},
			{"text": "Askelandet", "position": Vector2(23.5, -1.6), "rot": 30.0}],
		# Phase 8: the monsters live in the caves and ruins behind the
		# entrances here (combat_area_catalog.gd). The wilds are safe.
		"chests": [
			{"id": "ru_kiste_obelisk", "tier": "vanlig", "position": Vector2(12.5, -7.5), "rot": 200.0},
			{"id": "ru_kiste_runer", "tier": "sjelden", "position": Vector2(22.5, -18.5), "rot": 200.0},
			{"id": "ru_kiste_tempel", "tier": "magisk", "position": Vector2(-19.0, -20.0), "rot": 200.0},
			{"id": "ru_kiste_murer", "tier": "skjult", "position": Vector2(22.0, 17.5), "rot": 270.0},
		],
	},
	# =====================================================================
	# DEN FORLATTE GRUVEN - under Skyggenes skog (level 20-25)
	# =====================================================================
	"gruve": {
		"display_name": "Den forlatte gruven",
		"subtitle": "~ sjaktene ble stengt da gruvearbeiderne sluttet å komme opp ~",
		"kind": "dungeon", "theme": "gruve",
		"parent": "skyggeskog", "entrance_position": Vector2(-4, -19.6), "return_position": Vector2(-4, -17.4),
		"requires_level": 20,
		"size": Vector2(54, 48), "camera_distance": 20.0,
		"exit_position": Vector2(0, 20.8), "start_position": Vector2(0, 18.2),
		"arena": "mine",
		"layout": {
			"rooms": [
				{"id": "inngang", "c": Vector2(0, 17), "s": Vector2(12, 10), "kind": "camp"},
				{"id": "kryss", "c": Vector2(0, 0), "s": Vector2(14, 9)},
				{"id": "lager", "c": Vector2(-20, 1), "s": Vector2(9, 10), "kind": "storage"},
				{"id": "malm", "c": Vector2(19, -1), "s": Vector2(10, 12), "kind": "ore"},
				{"id": "skinnehall", "c": Vector2(0, -16), "s": Vector2(16, 8), "kind": "hall"},
				{"id": "skjult", "c": Vector2(-20, -17), "s": Vector2(8, 6), "kind": "hidden"},
			],
			"halls": [
				[Vector2(0, 12), Vector2(0, 4.5), 3.4], [Vector2(-7, 0), Vector2(-15.5, 0), 3.0],
				[Vector2(7, 0), Vector2(14, 0), 3.0], [Vector2(0, -4.5), Vector2(0, -12), 3.2],
				[Vector2(-20, -4), Vector2(-20, -14), 2.6], [Vector2(19, -7), Vector2(19, -16), 2.8],
				[Vector2(19, -16), Vector2(8, -16), 2.8],
			],
			"secrets": [{"id": "lagervegg", "at": Vector2(-20, -7), "axis": "z", "w": 2.6, "hidden": ["skjult"],
				"text": "Bak de råtne plankene skjuler det seg en gammel sjakt!"}],
			"rails": [[Vector2(0, 11), Vector2(0, -12)], [Vector2(8, -16), Vector2(19, -16)]],
			"lights": [Vector2(0, 15), Vector2(0, 0), Vector2(-20, 1), Vector2(19, -1), Vector2(0, -16),
				Vector2(-20, -17), Vector2(19, -11)],
		},
		"signs": [{"text": "Fare! Sjakten er stengt", "position": Vector2(3.6, 14.0), "rot": -20.0}],
		"encounters": [
			{"id": "gr_gob_1", "monster": "gruvegoblin", "level": 20, "position": Vector2(3, -1)},
			{"id": "gr_edd_1", "monster": "grotteedderkopp", "level": 21, "position": Vector2(-4, 1.5)},
			{"id": "gr_gob_2", "monster": "gruvegoblin", "level": 21, "position": Vector2(-21, 3)},
			{"id": "gr_arb_1", "monster": "mork_gruvearbeider", "level": 22, "position": Vector2(-17.5, -1)},
			{"id": "gr_stein_1", "monster": "steinmonster", "level": 23, "position": Vector2(20, -3)},
			{"id": "gr_gob_3", "monster": "gruvegoblin", "level": 22, "position": Vector2(17, 3)},
			{"id": "gr_edd_2", "monster": "grotteedderkopp", "level": 23, "position": Vector2(19, -12)},
			{"id": "gr_arb_2", "monster": "mork_gruvearbeider", "level": 24, "position": Vector2(-4, -16)},
			{"id": "gr_gob_4", "monster": "gruvegoblin", "level": 24, "position": Vector2(4, -14)},
			{"id": "gr_edd_3", "monster": "grotteedderkopp", "level": 25, "position": Vector2(-20, -17)},
		],
		"pickups": [
			{"id": "gr_krystall", "item": "glodende_krystall", "count": 1, "position": Vector2(-17.5, -18)},
			{"id": "gr_malm", "item": "jernmalm", "count": 3, "position": Vector2(22, -5)},
		],
		"chests": [
			{"id": "gr_kiste_lager", "tier": "vanlig", "position": Vector2(-23, 5), "rot": 90.0},
			{"id": "gr_kiste_malm", "tier": "sjelden", "position": Vector2(22, 4), "rot": -90.0},
			{"id": "gr_kiste_skjult", "tier": "skjult", "position": Vector2(-22, -18.5), "rot": 90.0},
		],
	},

	# =====================================================================
	# GRUVEDYPET - the lower level of the mine, lair of Gruvens herre (25-30)
	# =====================================================================
	"gruvedypet": {
		"display_name": "Gruvedypet",
		"subtitle": "~ her nede banker noe tungt mot fjellet ~",
		"kind": "dungeon", "theme": "gruve",
		"parent": "gruve", "entrance_position": Vector2(5.5, -17.5), "return_position": Vector2(3.5, -15),
		"requires_level": 24,
		"size": Vector2(52, 52), "camera_distance": 20.0,
		"exit_position": Vector2(0, 21.8), "start_position": Vector2(0, 19),
		"arena": "mine",
		"layout": {
			"rooms": [
				{"id": "ankomst", "c": Vector2(0, 19), "s": Vector2(10, 8), "kind": "camp"},
				{"id": "glod", "c": Vector2(0, 4), "s": Vector2(16, 8), "kind": "ore"},
				{"id": "reir", "c": Vector2(-20, 2), "s": Vector2(8, 12), "kind": "nest"},
				{"id": "leir", "c": Vector2(19, 4), "s": Vector2(8, 8), "kind": "camp"},
				{"id": "forkammer", "c": Vector2(0, -11), "s": Vector2(12, 6)},
				{"id": "bosshall", "c": Vector2(0, -19.5), "s": Vector2(20, 10), "kind": "boss"},
				{"id": "skatt", "c": Vector2(-20, -16), "s": Vector2(8, 7), "kind": "hidden"},
			],
			"halls": [
				[Vector2(0, 15), Vector2(0, 8), 3.2], [Vector2(-8, 4), Vector2(-16, 4), 3.0],
				[Vector2(8, 4), Vector2(15, 4), 3.0], [Vector2(0, 0), Vector2(0, -8), 3.4],
				[Vector2(0, -13), Vector2(0, -16), 4.0], [Vector2(-20, -4), Vector2(-20, -12.5), 2.6],
			],
			"secrets": [{"id": "reirvegg", "at": Vector2(-20, -6.5), "axis": "z", "w": 2.6, "hidden": ["skatt"],
				"text": "Spindelvevet rives, og steinene faller! En glemt skattekammer åpner seg."}],
			"rails": [[Vector2(0, 14), Vector2(0, 1)]],
			"lights": [Vector2(0, 19), Vector2(0, 4), Vector2(-20, 2), Vector2(19, 4), Vector2(0, -11),
				Vector2(-6, -19), Vector2(6, -19), Vector2(-20, -16)],
		},
		"signs": [{"text": "Gruvens herre - snu!", "position": Vector2(4.2, -9.0), "rot": -20.0}],
		"npcs": [
			{"id": "hakon", "name": "Gruvearbeider Håkon", "look": "gruvearbeider", "position": Vector2(21.5, 1.5), "rot": -110.0,
				"first": ["Du! Du er ikke en av dem... Takk og lov.",
					"Jeg har gjemt meg her nede i dagevis. Herren i dypet tok de andre.",
					"Han svinger en hammer så tung at fjellet skjelver. Når han blir såret, blir han bare villere."],
				"lines": ["Pass deg for jordskjelvet hans. Forsvar deg når han løfter hammeren!",
					"Bak edderkoppreiret i vest var det en gammel skattekiste. Veggen der lød hul."]},
		],
		"encounters": [
			{"id": "gd_stein_1", "monster": "steinmonster", "level": 25, "position": Vector2(-4, 5)},
			{"id": "gd_arb_1", "monster": "mork_gruvearbeider", "level": 26, "position": Vector2(5, 3)},
			{"id": "gd_edd_1", "monster": "grotteedderkopp", "level": 26, "position": Vector2(-21, 4)},
			{"id": "gd_edd_2", "monster": "grotteedderkopp", "level": 27, "position": Vector2(-19, -1)},
			{"id": "gd_gob_1", "monster": "gruvegoblin", "level": 27, "position": Vector2(17, 5)},
			{"id": "gd_stein_2", "monster": "steinmonster", "level": 28, "position": Vector2(-3, -10)},
			{"id": "gd_arb_2", "monster": "mork_gruvearbeider", "level": 29, "position": Vector2(3.5, -10.5)},
			{"id": "gd_stein_3", "monster": "steinmonster", "level": 30, "position": Vector2(-20, -15)},
			{"id": "gd_boss", "monster": "gruvens_herre", "level": 30, "position": Vector2(0, -19.5)},
		],
		"pickups": [
			{"id": "gd_solv", "item": "solvmalm", "count": 2, "position": Vector2(6.5, 6)},
			{"id": "gd_krystall", "item": "glodende_krystall", "count": 1, "position": Vector2(-22.5, -13.5)},
		],
		"chests": [
			{"id": "gd_kiste_boss", "tier": "boss", "position": Vector2(0, -23), "boss": "gd_boss"},
			{"id": "gd_kiste_skjult", "tier": "skjult", "position": Vector2(-22, -18), "rot": 90.0},
			{"id": "gd_kiste_reir", "tier": "dungeon", "position": Vector2(-23, -2), "rot": 90.0},
		],
	},
	# =====================================================================
	# SKYGGETEMPELET - under De gamle ruinene (level 30-35)
	# =====================================================================
	"skyggetempel": {
		"display_name": "Skyggetempelet",
		"subtitle": "~ her ble lyset tilbedt, til vokteren vendte det ryggen ~",
		"kind": "dungeon", "theme": "tempel",
		"parent": "ruiner", "entrance_position": Vector2(0, -16.4), "return_position": Vector2(0, -13.4),
		"requires_level": 30,
		"size": Vector2(56, 52), "camera_distance": 20.0,
		"exit_position": Vector2(0, 21.8), "start_position": Vector2(0, 19.2),
		"arena": "temple",
		"layout": {
			"rooms": [
				{"id": "forhall", "c": Vector2(0, 19), "s": Vector2(12, 8), "kind": "shrine"},
				{"id": "hovedhall", "c": Vector2(0, 4), "s": Vector2(18, 12)},
				{"id": "vestkapell", "c": Vector2(-20, 6), "s": Vector2(9, 10), "kind": "shrine"},
				{"id": "ostkapell", "c": Vector2(20, 6), "s": Vector2(9, 10), "kind": "shrine"},
				{"id": "bibliotek", "c": Vector2(-19, -14), "s": Vector2(10, 9)},
				{"id": "trapperom", "c": Vector2(0, -14), "s": Vector2(12, 8)},
				{"id": "relikvie", "c": Vector2(20, -16), "s": Vector2(8, 7), "kind": "hidden"},
			],
			"halls": [
				[Vector2(0, 15), Vector2(0, 10), 3.4], [Vector2(-9, 5), Vector2(-15.5, 5), 3.0],
				[Vector2(9, 5), Vector2(15.5, 5), 3.0], [Vector2(0, -2), Vector2(0, -10), 3.4],
				[Vector2(-20, 1), Vector2(-20, -9.5), 2.8], [Vector2(-14, -14), Vector2(-6, -14), 2.8],
				[Vector2(20, 1), Vector2(20, -12.5), 2.6],
			],
			"secrets": [{"id": "kapellvegg", "at": Vector2(20, -5), "axis": "z", "w": 2.6, "hidden": ["relikvie"],
				"text": "Steinene i kapellveggen glir til side. Bak dem ligger et glemt relikviekammer!"}],
			"lights": [Vector2(-3, 19), Vector2(3, 19), Vector2(-5, 4), Vector2(5, 4), Vector2(-20, 6), Vector2(20, 6),
				Vector2(-19, -14), Vector2(0, -14), Vector2(20, -16)],
		},
		"signs": [{"text": "Bare de rene av hjertet", "position": Vector2(-3.8, 16.0), "rot": 20.0}],
		"npcs": [
			{"id": "eirik", "name": "Pilegrim Eirik", "look": "laerd", "position": Vector2(4.2, 20.6), "rot": 200.0,
				"first": ["Du kom ned trappene? Da er du modigere enn meg.",
					"Dette var et tempel for lyset en gang. Vokteren som skulle verne det, falt for skyggene.",
					"Prestene hans ber fremdeles der inne. Og bønnene deres er ikke til lyset lenger."],
				"lines": ["Vokteren venter i den indre helligdommen, under trapperommet.",
					"Kapellet i øst har en vegg som ikke stemmer med resten. Jeg har ikke turt å se nærmere."]},
		],
		"encounters": [
			{"id": "st_prest_1", "monster": "skyggeprest", "level": 30, "position": Vector2(-4, 6)},
			{"id": "st_ridder_1", "monster": "forbannet_ridder", "level": 31, "position": Vector2(4, 2)},
			{"id": "st_mag_1", "monster": "mork_magiker", "level": 31, "position": Vector2(-21, 8)},
			{"id": "st_prest_2", "monster": "skyggeprest", "level": 32, "position": Vector2(21, 8)},
			{"id": "st_vokter_1", "monster": "tempelvokter", "level": 33, "position": Vector2(-19, -14)},
			{"id": "st_ridder_2", "monster": "forbannet_ridder", "level": 33, "position": Vector2(3, -12.5)},
			{"id": "st_mag_2", "monster": "mork_magiker", "level": 34, "position": Vector2(-3.5, -15)},
			{"id": "st_prest_3", "monster": "skyggeprest", "level": 35, "position": Vector2(20, -15.5)},
		],
		"pickups": [
			{"id": "st_krystall", "item": "skyggekrystall", "count": 1, "position": Vector2(-22.5, -17)},
			{"id": "st_relikvie", "item": "hellig_relikvie", "count": 1, "position": Vector2(17.5, -18)},
		],
		"chests": [
			{"id": "st_kiste_vest", "tier": "vanlig", "position": Vector2(-23, 10), "rot": 90.0},
			{"id": "st_kiste_ost", "tier": "sjelden", "position": Vector2(23, 10), "rot": -90.0},
			{"id": "st_kiste_bibl", "tier": "magisk", "position": Vector2(-22.5, -11), "rot": 90.0},
			{"id": "st_kiste_skjult", "tier": "skjult", "position": Vector2(22.5, -18), "rot": -90.0},
		],
	},

	# =====================================================================
	# DEN INDRE HELLIGDOMMEN - the temple's depths, Den falne vokteren (35-40)
	# =====================================================================
	"helligdom": {
		"display_name": "Den indre helligdommen",
		"subtitle": "~ lyset brant her en gang. Nå brenner bare skyggene ~",
		"kind": "dungeon", "theme": "tempel",
		"parent": "skyggetempel", "entrance_position": Vector2(4.5, -16.5), "return_position": Vector2(2.5, -13),
		"requires_level": 35,
		"size": Vector2(52, 52), "camera_distance": 20.0,
		"exit_position": Vector2(0, 21.8), "start_position": Vector2(0, 19),
		"arena": "temple",
		"layout": {
			"rooms": [
				{"id": "trappefot", "c": Vector2(0, 19), "s": Vector2(10, 8), "kind": "shrine"},
				{"id": "sjelehall", "c": Vector2(0, 4), "s": Vector2(14, 10)},
				{"id": "vest", "c": Vector2(-19, 4), "s": Vector2(9, 9), "kind": "shrine"},
				{"id": "ost", "c": Vector2(19, 4), "s": Vector2(9, 9)},
				{"id": "forkammer", "c": Vector2(0, -10), "s": Vector2(12, 6), "kind": "shrine"},
				{"id": "tronsal", "c": Vector2(0, -19.5), "s": Vector2(20, 10), "kind": "boss"},
				{"id": "skattkammer", "c": Vector2(19, -17), "s": Vector2(8, 7), "kind": "hidden"},
			],
			"halls": [
				[Vector2(0, 15), Vector2(0, 9), 3.2], [Vector2(-7, 4), Vector2(-14.5, 4), 3.0],
				[Vector2(7, 4), Vector2(14.5, 4), 3.0], [Vector2(0, -1), Vector2(0, -7), 3.4],
				[Vector2(0, -13), Vector2(0, -14.5), 4.0], [Vector2(19, -0.5), Vector2(19, -13.5), 2.6],
			],
			"secrets": [{"id": "sjelevegg", "at": Vector2(19, -6), "axis": "z", "w": 2.6, "hidden": ["skattkammer"],
				"text": "Runene flammer opp, og veggen smuldrer. Templets skattkammer ligger åpent!"}],
			"lights": [Vector2(0, 19), Vector2(-4, 4), Vector2(4, 4), Vector2(-19, 4), Vector2(19, 4), Vector2(0, -10),
				Vector2(-7, -19), Vector2(7, -19), Vector2(19, -17)],
		},
		"signs": [{"text": "Vokterens tronsal", "position": Vector2(4.4, -8.0), "rot": -20.0}],
		"encounters": [
			{"id": "hd_vokter_1", "monster": "tempelvokter", "level": 35, "position": Vector2(-3, 5)},
			{"id": "hd_ridder_1", "monster": "forbannet_ridder", "level": 36, "position": Vector2(4, 3)},
			{"id": "hd_prest_1", "monster": "skyggeprest", "level": 36, "position": Vector2(-19, 5)},
			{"id": "hd_mag_1", "monster": "mork_magiker", "level": 37, "position": Vector2(19, 6)},
			{"id": "hd_vokter_2", "monster": "tempelvokter", "level": 38, "position": Vector2(-3, -10)},
			{"id": "hd_mag_2", "monster": "mork_magiker", "level": 38, "position": Vector2(3.5, -10.5)},
			{"id": "hd_prest_2", "monster": "skyggeprest", "level": 39, "position": Vector2(19, -16)},
			{"id": "hd_boss", "monster": "den_falne_vokteren", "level": 40, "position": Vector2(0, -19.5)},
		],
		"pickups": [
			{"id": "hd_krystall", "item": "skyggekrystall", "count": 2, "position": Vector2(-21.5, 1.5)},
			{"id": "hd_relikvie", "item": "hellig_relikvie", "count": 1, "position": Vector2(16.5, -18.5)},
		],
		"chests": [
			{"id": "hd_kiste_boss", "tier": "boss", "position": Vector2(0, -23), "boss": "hd_boss"},
			{"id": "hd_kiste_skjult", "tier": "skjult", "position": Vector2(21.5, -19), "rot": -90.0},
			{"id": "hd_kiste_vest", "tier": "dungeon", "position": Vector2(-22, 7), "rot": 90.0},
		],
	},

	# =====================================================================
	# GLØDHAVN - the ash-grey fortress town of Askelandet (level 40-70 hub)
	# =====================================================================
	"glodhavn": {
		"display_name": "Glødhavn",
		"subtitle": "~ den siste byen før ilden, der asken faller som snø ~",
		"kind": "town", "theme": "glodhavn", "is_town": true,
		"parent": "ruiner", "entrance_position": Vector2(27.4, 0.0), "return_position": Vector2(25.0, 0.0),
		"entrance_label": "Veien mot Askelandet", "requires_level": 40,
		"size": Vector2(60, 56), "camera_distance": 25.0,
		"exit_position": Vector2(0, 25.4), "start_position": Vector2(0, 22.6),
		"arena": "lava",
		"layout": {
			"levels": "Nivå 40–70", "level_max": 40,
			"plaza": Vector2(0, -3), "plaza_radius": 8.0,
			"gates": {"north": "ILDFJELLET", "south": "GLØDHAVN", "west": "ASKESLETTA", "east": "ØSTPORTEN"},
			"houses": [
				{"pos": Vector2(-12, -14), "rot": 0.0, "size": Vector3(9, 7, 3.6), "sign": "Brannvaktens hus", "banner": "8a2a1a", "path": 5.3},
				{"pos": Vector2(-23, -14), "rot": 0.0, "size": Vector3(7, 6, 3.0), "area": "glodhavn_alkymist",
					"sign": "Svovelkjelen", "wall": "6a5a52", "path": 5.8},
				{"pos": Vector2(12, -14), "rot": 0.0, "size": Vector3(8, 6.5, 3.2), "area": "glodhavn_vapen",
					"sign": "Glohammeren", "banner": "8a2a1a", "path": 5.55},
				{"pos": Vector2(23, -14), "rot": 0.0, "size": Vector3(8, 6.5, 3.2), "area": "glodhavn_rustning",
					"sign": "Askeskjoldet", "wall": "5a524c", "path": 5.55},
				{"pos": Vector2(-12, 6.5), "rot": 180.0, "size": Vector3(10, 7, 3.8), "area": "glodhavn_vertshus",
					"sign": "Den glødende gryte", "roof": "4a2a1a", "path": 5.8},
				{"pos": Vector2(12, 6.5), "rot": 180.0, "size": Vector3(8, 6.5, 3.2), "path": 4.2},
				{"pos": Vector2(-24, 6.5), "rot": 180.0, "size": Vector3(6.5, 5.5, 2.8), "path": 4.6},
				{"pos": Vector2(24, 6.5), "rot": 180.0, "size": Vector3(6.5, 5.5, 2.8), "path": 4.6, "lit": false},
				{"pos": Vector2(-11, 18), "rot": 90.0, "size": Vector3(6.5, 5.5, 2.8), "path": 5.8},
				{"pos": Vector2(-22, 18), "rot": 90.0, "size": Vector3(6.5, 5.5, 2.8), "path": 2.5, "lit": false},
				{"pos": Vector2(11, 18), "rot": -90.0, "size": Vector3(6.5, 5.5, 2.8), "path": 5.8},
				{"pos": Vector2(22, 18), "rot": -90.0, "size": Vector3(6.5, 5.5, 2.8), "path": 2.5},
				{"pos": Vector2(-24, -24), "rot": 0.0, "size": Vector3(6.5, 5.5, 2.8), "path": 3.0},
				{"pos": Vector2(12.5, -24), "rot": 0.0, "size": Vector3(6.5, 5.5, 2.8), "path": 3.0, "lit": false},
				{"pos": Vector2(24, -24), "rot": 0.0, "size": Vector3(6.5, 5.5, 2.8), "path": 3.0},
			],
		},
		"signs": [
			{"text": "Torget", "position": Vector2(-3.4, 15.0), "rot": 30.0},
			{"text": "Askesletta", "position": Vector2(-19.5, -5.9), "rot": 30.0},
			{"text": "Ildfjellet", "position": Vector2(-3.6, -20.0), "rot": 30.0},
		],
		"npcs": [
			{"id": "hedda", "name": "Brannvokter Hedda", "look": "nordvakt", "position": Vector2(3.6, 20.4), "rot": 210.0,
				"first": [
					"Hold deg unna gløden i rennesteinen, reisende. Den brenner gjennom støvler.",
					"Jeg er Hedda, kaptein for brannvokterne i Glødhavn. Velkommen til den siste byen før ilden, {navn}.",
					"Ryktet ditt kom hit før deg. Du gjorde slutt på Den falne vokteren. Da kan du kanskje hjelpe oss også.",
					"Asken faller tettere for hver dag. Noe våkner inne i Ildfjellet, og kultistene ute på sletta synger for det.",
				],
				"lines": [
					"Vestporten fører ut på Askesletta. Nordporten fører til Ildfjellet, men der slipper vi bare de sterkeste gjennom.",
					"Svovelkjelen og Glohammeren har det du trenger. Lageret ditt har vi også her, {navn}.",
					"Hver natt ser vi flammer fra krateret. Hver natt blir de litt høyere.",
				]},
			{"id": "kolbjorn", "name": "Askevismann Kolbjørn", "look": "laerd", "position": Vector2(-5.6, -11.2), "rot": 160.0,
				"first": [
					"Ah, en fremmed. Sett deg, sett deg. Asken bryr seg ikke om hvem du er, men det gjør jeg.",
					"Kolbjørn heter jeg. Jeg har lest steinene i dette landet i førti år.",
					"Det var en gang et rike her. En fyrste som ville eie ilden selv. Ilden eide ham til slutt.",
				],
				"lines": [
					"Obsidiantårnet ble bygget for å holde fyrsten fanget. Nå er det vokteren der som holder døra åpen.",
					"Askefyrsten ... jeg liker ikke å si navnet høyt. Det føles som om asken lytter.",
				]},
			{"id": "alva", "name": "Speider Alva", "look": "jeger", "position": Vector2(-24.6, -6.4), "rot": 120.0,
				"first": [
					"Shh. Hører du det? Nei? Det er fordi ulvene har sluttet å hyle. Da er de på jakt.",
					"Alva. Speider. Jeg holder øye med Askesletta for brannvokterne.",
					"Hver uke kommer det flere kultister og flere beist. Det er ikke lenger streifere, det er en invasjon.",
				],
				"lines": [
					"Askeleiren ligger sør på sletta. Svovelgrotta i vest. Begge er fulle av fiender.",
					"Jo flere vi stopper ute på sletta, jo færre kommer til murene.",
				]},
			{"id": "torgrim", "name": "Vakt Torgrim", "look": "nordvakt", "position": Vector2(3.8, -23.8), "rot": 200.0,
				"first": [
					"Nordporten fører til Ildfjellet. Jeg slipper ingen gjennom som ikke er klare for det.",
					"Drakene, kjempene og obsidianridderne der oppe er verre enn alt du har sett. Kom tilbake når du er sterkere.",
				],
				"lines": [
					"Ildfjellet er stengt for alle under nivå 54. Hedda har bestemt det.",
					"Det sies at Obsidiantårnet holder ilden i fjellet tilbake. Hvis tårnet faller ...",
				]},
		],
	},
	"glodhavn_vapen": {
		"display_name": "Glohammeren", "subtitle": "~ stål herdet i lava ~",
		"kind": "house", "theme": "frost_interior", "interior": "vapen",
		"size": Vector2(14, 11), "camera_distance": 17.0,
		"exit_position": Vector2(3.5, 4.3), "start_position": Vector2(3.5, 2.8), "arena": "house",
		"npcs": [
			{"id": "tyra", "name": "Smed Tyra Glohand", "look": "brage", "position": Vector2(-0.5, -3.0), "shop": "glodhavn_vapen",
				"first": [
					"Du ser på hendene mine? Arrene er fra lava. Det er det eneste som er varmt nok til stålet her.",
					"Tyra Glohand heter jeg. Jeg smir våpen for alle fire leirer: krigere, magikere, jegere og paladiner.",
					"Jeg kan også smi og oppgradere utstyret ditt. Ta med materialer, så skal du se.",
				],
				"lines": [
					"Våpnene mine biter med ild. Fiendene kjenner det lenge etter at kampen er over.",
					"De beste våpnene i Askelandet er ikke til salgs. De ligger hos bossene. Gå og hent dem, {navn}.",
				]},
		],
	},
	"glodhavn_rustning": {
		"display_name": "Askeskjoldet", "subtitle": "~ rustninger som tåler ild og trolldom ~",
		"kind": "house", "theme": "frost_interior", "interior": "rustning",
		"size": Vector2(14, 11), "camera_distance": 17.0,
		"exit_position": Vector2(3.5, 4.3), "start_position": Vector2(3.5, 2.8), "arena": "house",
		"npcs": [
			{"id": "bjarne", "name": "Rustningsmaker Bjarne", "look": "rustningsmaker", "position": Vector2(1.5, -3.0), "shop": "glodhavn_rustning",
				"first": [
					"Her i Askelandet holder ikke vanlig jern lenge. Ilden og trolldommen spiser det opp.",
					"Bjarne, rustningsmaker. Brystplatene og hjelmene mine gir deg motstand mot magi.",
					"Og trenger du mer plass til byttet ditt, har jeg sekker også.",
				],
				"lines": [
					"Eventyrersekken er den beste sekken jeg lager. Ti ekstra plasser.",
					"Brystplater og hjelmer fra nivå 45 og opp beskytter mot fiendens trolldom.",
				]},
		],
	},
	"glodhavn_alkymist": {
		"display_name": "Svovelkjelen", "subtitle": "~ drikker som lukter vondt og virker godt ~",
		"kind": "house", "theme": "frost_interior", "interior": "alkymist",
		"size": Vector2(13, 10), "camera_distance": 16.0,
		"exit_position": Vector2(3.2, 3.8), "start_position": Vector2(3.2, 2.4), "arena": "house",
		"npcs": [
			{"id": "runa", "name": "Alkymist Runa", "look": "alkymist", "position": Vector2(0.5, -2.8), "shop": "glodhavn_alkymist",
				"first": [
					"Ikke bry deg om lukten. Svovel lukter alltid slik. Man venner seg til det. Nesten.",
					"Runa heter jeg. Jeg brygger de sterkeste drikkene sør for krateret.",
					"Gift, brann, blødning ... Askelandet har mange måter å drepe deg på. Jeg har mange måter å holde deg i live.",
				],
				"lines": [
					"Svovelstein fra kryperne i grotta er gull verdt for meg.",
					"En overlegen helsedrikk er det eneste som redder deg når en drake puster på deg.",
				]},
		],
	},
	"glodhavn_vertshus": {
		"display_name": "Den glødende gryte", "subtitle": "~ krydret stuing, sterk mjød og varme rykter ~",
		"kind": "house", "theme": "frost_interior", "interior": "vertshus",
		"size": Vector2(16, 12), "camera_distance": 18.0,
		"exit_position": Vector2(5.0, 4.7), "start_position": Vector2(5.0, 3.2), "arena": "house",
		"npcs": [
			{"id": "sindre", "name": "Vert Sindre", "look": "vert", "position": Vector2(3.0, -3.8), "shop": "glodhavn_vertshus",
				"first": [
					"Velkommen til Den glødende gryte! Stuingen står på glør hele døgnet, bokstavelig talt.",
					"Sindre heter jeg. Senger, mat og rykter har jeg nok av.",
				],
				"lines": [
					"Sies at Svovelmoren har lagt egg i hele grotta. Jeg spiser ikke edderkoppsuppe lenger.",
					"En natt her, og du er klar for Ildfjellet. Eller i det minste uthvilt.",
				]},
			{"id": "eldbjorg", "name": "Skalden Eldbjørg", "look": "laerd", "position": Vector2(-5.2, 1.0), "rot": 70.0,
				"first": [
					"Sett deg, vandrer, og hør kvadet om Askefyrsten!",
					"Han ville eie ilden, og han gravde så dypt i fjellet at ilden fant ham først.",
					"Nå er han verken levende eller død. Bare aske som husker at den var en mann.",
					"Det sies at den som slår ham, får et våpen som er smidd av stjernene selv.",
				],
				"lines": [
					"Kvadet om Askefyrsten har ingen slutt ennå. Kanskje er det du som skal skrive den, {navn}.",
				]},
		],
	},

	# =====================================================================
	# ASKESLETTA - west of Glødhavn (level 40-50)
	# =====================================================================
	"askesletta": {
		"display_name": "Askesletta",
		"subtitle": "~ en grå slette der ingenting gror, og glørne aldri slukner ~",
		"kind": "wilds", "theme": "aske",
		"parent": "glodhavn", "entrance_position": Vector2(-26.8, -3.0), "return_position": Vector2(-24.4, -3.0),
		"requires_level": 40,
		"size": Vector2(84, 72), "camera_distance": 24.0,
		"exit_position": Vector2(39.2, 0), "start_position": Vector2(36.6, 0),
		"arena": "lava",
		"layout": {
			"trees": 46, "rocks": 30, "props": 18,
			"paths": [
				[Vector2(44, 0), Vector2(18, 0), 3.4], [Vector2(18, 0), Vector2(4, -6), 3.0],
				[Vector2(4, -6), Vector2(-14, -4), 2.8], [Vector2(-14, -4), Vector2(-27.6, -16.1), 2.4],
				[Vector2(4, -6), Vector2(4, -20), 2.6], [Vector2(18, 0), Vector2(22, 16), 2.4],
				[Vector2(-14, -4), Vector2(-20, 13), 2.4],
			],
			"landmarks": [
				{"type": "cave_mouth", "pos": Vector2(-31, -21), "rot": 35.0},
				{"type": "camp", "pos": Vector2(6, -27), "radius": 7.0, "rot": 0.0},
				{"type": "lava", "pos": Vector2(-2, 10), "radius": 3.5},
				{"type": "lava", "pos": Vector2(28, -14), "radius": 2.6},
				{"type": "lava", "pos": Vector2(-32, 20), "radius": 3.0},
				{"type": "lava_stream", "from": Vector2(-40, -2), "to": Vector2(-18, -32), "width": 1.8},
				{"type": "vent", "pos": Vector2(26, 20)},
				{"type": "vent", "pos": Vector2(14, -14)},
				{"type": "vent", "pos": Vector2(-8, 22)},
				{"type": "vent", "pos": Vector2(-26, 4)},
				{"type": "spire", "pos": Vector2(-20, 18), "height": 7.0},
				{"type": "spire", "pos": Vector2(-16.5, 21), "height": 5.0},
				{"type": "ruin_house", "pos": Vector2(31, 24), "rot": 20.0},
				{"type": "campfire", "pos": Vector2(34, 7)},
				{"type": "tower", "pos": Vector2(36, -12)},
			],
		},
		"signs": [
			{"text": "Askesletta", "position": Vector2(34, -3.4), "rot": 30.0},
			{"text": "Svovelgrotta", "position": Vector2(-22, -9.5), "rot": 30.0},
			{"text": "Askeleiren", "position": Vector2(7.6, -15), "rot": 30.0},
		],
		# The monsters live in the caves and the camp behind the entrances
		# here (combat_area_catalog.gd). The wilds are safe.
		"chests": [
			{"id": "as_kiste_leir", "tier": "vanlig", "position": Vector2(37.0, 9.5), "rot": 160.0},
			{"id": "as_kiste_lava", "tier": "sjelden", "position": Vector2(23.5, 21.5), "rot": 200.0},
			{"id": "as_kiste_spir", "tier": "magisk", "position": Vector2(-23.5, 15.5), "rot": 150.0},
			{"id": "as_kiste_hus", "tier": "skjult", "position": Vector2(32.5, 28.5), "rot": 200.0},
		],
	},

	# =====================================================================
	# ILDFJELLET - north of Glødhavn (level 55-70)
	# =====================================================================
	"ildfjellet": {
		"display_name": "Ildfjellet",
		"subtitle": "~ svart stein, elver av lava og et krater som puster ild ~",
		"kind": "wilds", "theme": "ildfjell",
		"parent": "glodhavn", "entrance_position": Vector2(0, -24.8), "return_position": Vector2(0, -22.2),
		"requires_level": 54,
		"size": Vector2(80, 76), "camera_distance": 24.0,
		"exit_position": Vector2(0, 35.4), "start_position": Vector2(0, 32.8),
		"arena": "lava",
		"layout": {
			"trees": 26, "rocks": 34, "props": 20,
			"paths": [
				[Vector2(0, 40), Vector2(0, 18), 3.2], [Vector2(0, 18), Vector2(-16, 8), 2.8],
				[Vector2(0, 18), Vector2(18, 6), 2.8], [Vector2(-16, 8), Vector2(-14, -11), 2.6],
				[Vector2(18, 6), Vector2(22.4, -11), 2.6], [Vector2(-16, 8), Vector2(0, -6), 2.4],
				[Vector2(0, -6), Vector2(2, -24), 2.6],
			],
			"landmarks": [
				{"type": "obsidian_tower", "pos": Vector2(-14, -20), "rot": 0.0},
				{"type": "cave_mouth", "pos": Vector2(24, -17), "rot": -15.0},
				{"type": "cave_mouth", "pos": Vector2(2, -30), "rot": 0.0},
				{"type": "lava_stream", "from": Vector2(-38, -2), "to": Vector2(10, -2), "width": 2.0},
				{"type": "lava_stream", "from": Vector2(14, 30), "to": Vector2(38, 22), "width": 1.6},
				{"type": "lava", "pos": Vector2(20, 22), "radius": 3.0},
				{"type": "lava", "pos": Vector2(-28, 22), "radius": 3.5},
				{"type": "lava", "pos": Vector2(-30, -24), "radius": 2.5},
				{"type": "lava", "pos": Vector2(32, -28), "radius": 2.5},
				{"type": "spire", "pos": Vector2(-25, -13), "height": 8.0},
				{"type": "spire", "pos": Vector2(-6, -18), "height": 6.0},
				{"type": "spire", "pos": Vector2(11, -21), "height": 7.0},
				{"type": "spire", "pos": Vector2(31, -6), "height": 6.0},
				{"type": "spire", "pos": Vector2(-31, 7), "height": 5.0},
				{"type": "cliff", "from": Vector2(-38, -35), "to": Vector2(-20, -35), "height": 7.0, "thickness": 3.0},
				{"type": "cliff", "from": Vector2(14, -35), "to": Vector2(38, -35), "height": 7.0, "thickness": 3.0},
				{"type": "vent", "pos": Vector2(8, 10)},
				{"type": "vent", "pos": Vector2(-24, 27)},
				{"type": "vent", "pos": Vector2(29, 12)},
				{"type": "vent", "pos": Vector2(-9, -27)},
				{"type": "campfire", "pos": Vector2(-6, 30)},
			],
		},
		"signs": [
			{"text": "Ildfjellet", "position": Vector2(-3.0, 30.5), "rot": 30.0},
			{"text": "Obsidiantårnet", "position": Vector2(-18.5, 4.0), "rot": 30.0},
			{"text": "Flammedrakenes rede", "position": Vector2(17.5, -4.0), "rot": -20.0},
			{"text": "Ildfjellets hjerte", "position": Vector2(-2.6, -12.0), "rot": 30.0},
		],
		"chests": [
			{"id": "if_kiste_leir", "tier": "vanlig", "position": Vector2(-9.5, 32.5), "rot": 160.0},
			{"id": "if_kiste_lava", "tier": "sjelden", "position": Vector2(26.0, 23.0), "rot": 200.0},
			{"id": "if_kiste_spir", "tier": "magisk", "position": Vector2(-27.5, -10.0), "rot": 150.0},
			{"id": "if_kiste_krater", "tier": "skjult", "position": Vector2(35.5, -31.0), "rot": 200.0},
		],
	},
}
