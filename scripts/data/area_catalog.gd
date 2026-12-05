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
				{"pos": Vector2(-25, 7), "rot": 180.0, "size": Vector3(6.5, 5.5, 2.8), "path": 6.0},
				{"pos": Vector2(24, 7), "rot": 180.0, "size": Vector3(6.5, 5.5, 2.8), "path": 6.0, "lit": false},
				{"pos": Vector2(-11, 19.5), "rot": 90.0, "size": Vector3(6.5, 5.5, 2.8), "path": 6.3},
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
			{"id": "torvik", "name": "Vaktkaptein Torvik", "look": "nordvakt", "position": Vector2(3.6, 22.6), "rot": 210.0, "xp": 80,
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
			{"id": "ylva", "name": "Jeger Ylva", "look": "ylva", "position": Vector2(-26.2, -1.0), "rot": 120.0, "xp": 60,
				"first": [
					"Stille ... hører du det? Ingenting. Ikke en fugl. Slik har skogen vært i tre måner nå.",
					"Jeg heter Ylva. Jeg har jaktet i Skyggenes skog siden jeg var en jentunge, men nå kjenner jeg den ikke igjen.",
					"Trærne står svartere, tåken ligger tyngre, og dyrene ... de har blitt noe annet.",
				],
				"lines": [
					"Vestporten fører rett inn i Skyggenes skog. Gå aldri dit uten en helsedrikk i beltet.",
					"Frostulvene oppe i fjellet jakter i flokk. Ta dem én om gangen.",
				]},
			{"id": "aslak", "name": "Lærde Aslak", "look": "laerd", "position": Vector2(25.8, -1.2), "rot": -120.0, "xp": 60,
				"first": [
					"Ah! En som ikke ser på meg som en gal gammel mann. Velkommen, velkommen!",
					"Aslak, lærd og samler av gamle skrifter. Jeg studerer ruinene øst for byen - restene av et rike som var gammelt da Frostheim var ung.",
					"Runene der borte har begynt å lyse om natten, {navn}. Noe våkner under steinene. Noe som har sovet i tusen år.",
				],
				"lines": [
					"Østporten fører til De gamle ruinene. Vær forsiktig med statuene - ikke alle er bare stein.",
					"Det sies at Skyggetempelet under ruinene ble bygget for å holde noe inne, ikke ute.",
				]},
			{"id": "gudrun", "name": "Gudrun", "look": "bybo", "position": Vector2(-3.8, 3.6), "rot": 160.0, "xp": 40,
				"first": [
					"Unnskyld ... du er ikke fra Frostheim, er du? Du har sett mye, kanskje?",
					"Mannen min, Håkon, arbeider i den gamle gruven i skogen. Han skulle vært hjemme for åtte dager siden.",
					"Ingen vil gå og lete. Alle sier at skogen er forbannet nå.",
				],
				"lines": [
					"Hver kveld setter jeg et lys i vinduet til Håkon.",
					"Den gamle gruven ligger dypt inne i Skyggenes skog. Det sies at noe har tatt den over.",
				]},
			{"id": "eivind", "name": "Vakt Eivind", "look": "nordvakt", "position": Vector2(3.8, -25.6), "rot": 200.0, "xp": 30,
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

	# --- Houses in Frostheim (door circles are linked from the layout) ---
	"frostheim_vapen": {
		"display_name": "Ulfs våpen", "subtitle": "~ stål for alle som tør å bruke det ~",
		"kind": "house", "theme": "frost_interior", "interior": "vapen",
		"size": Vector2(14, 11), "camera_distance": 17.0,
		"exit_position": Vector2(3.5, 4.3), "start_position": Vector2(3.5, 2.8), "arena": "house",
		"npcs": [
			{"id": "ulf", "name": "Våpensmed Ulf", "look": "kjopmann", "position": Vector2(-0.5, -3.0), "shop": "frostheim_vapen", "xp": 40,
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
			{"id": "astrid", "name": "Astrid Jernskjold", "look": "rustningsmaker", "position": Vector2(1.5, -3.0), "shop": "frostheim_rustning", "xp": 40,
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
			{"id": "solveig", "name": "Alkymist Solveig", "look": "alkymist", "position": Vector2(0.5, -2.8), "shop": "frostheim_alkymist", "xp": 40,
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
			{"id": "gunnar", "name": "Vert Gunnar", "look": "vert", "position": Vector2(3.0, -3.8), "shop": "frostheim_vertshus", "xp": 40,
				"first": [
					"Inn med deg, inn med deg! Lukk døra, kulda spiser varmen min.",
					"Gunnar, vert på Den frosne hjort. Her får du mjød, stuing og alle ryktene i byen.",
					"Trenger du noe til reisen, har jeg litt av hvert bak disken.",
				],
				"lines": [
					"Sies at gruvearbeiderne hørte trommer dypt nede i gruven før de forsvant.",
					"En skål for helten fra sør! ... Det er deg, {navn}.",
				]},
			{"id": "sigvard", "name": "Skalden Sigvard", "look": "laerd", "position": Vector2(-5.2, 1.0), "rot": 70.0, "xp": 50,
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
			{"id": "brage", "name": "Smed Brage", "look": "brage", "position": Vector2(1.5, -3.0), "shop": "frostheim_smed", "xp": 40,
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
			{"id": "ragnhild", "name": "Jarl Ragnhild", "look": "jarl", "position": Vector2(0.0, -3.5), "xp": 100,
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
			{"id": "huskarl", "name": "Huskarl Bjarne", "look": "nordvakt", "position": Vector2(-3.2, -4.6), "rot": 40.0, "xp": 20,
				"first": [],
				"lines": [
					"Jarlen har ikke sovet på tre netter. Bekymringene tynger henne.",
					"Oppfør deg, fremmede. Dette er jarlens hall.",
				]},
		],
	},
}
