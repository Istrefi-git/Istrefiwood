extends RefCounted
## Every quest as plain data. quest_log.gd runs them; npc.gd shows them.
## Add a quest by adding an entry here (and, if it is a new person, an NPC
## in main.tscn with the matching npc_id).
##
## Keys:
##   title, summary (one line), description
##   giver:     npc_id of who offers it
##   turn_in:   npc_id of who takes it back (default: the giver)
##   level:     recommended level (shown in the quest log)
##   min_level: offered from this level
##   requires:  quest ids that must be completed first
##   objectives: list of
##     {type: "kill",    monster: id, count: n, text}
##     {type: "collect", item: id,    count: n, text}  items are taken at hand-in
##     {type: "talk",    npc: id,                text}
##   rewards: {xp, gold, items: [[id, count]], class_items: {class id: item id}}
##   offer / accept / progress / complete: dialogue lines ({navn}, {klasse})
##   talk_lines: {npc id: lines said when a "talk" objective is done there}

## Names of the quest givers (npc_id -> name shown in the quest log).
const NPC_NAMES := {
	"maren": "Eldste Maren",
	"vakt": "Landsbyvakt Bjørn",
	"jeger": "Jeger Sigrid",
	"smed": "Smed Halvard",
	"ingrid": "Landsbyboer Ingrid",
}

const QUESTS := {
	"et_nytt_ansikt": {
		"title": "Et nytt ansikt",
		"summary": "Hils på landsbyvakten ved porten.",
		"description": "Eldste Maren vil at du skal hilse på Landsbyvakt Bjørn ved porten. Han vet mer enn noen om farene rundt Greenvale.",
		"giver": "maren",
		"turn_in": "vakt",
		"level": 1,
		"min_level": 1,
		"objectives": [{"type": "talk", "npc": "vakt", "text": "Snakk med Landsbyvakt Bjørn"}],
		"rewards": {"xp": 40, "gold": 15},
		"offer": [
			"Før du drar ut, {navn}: gå og hils på Landsbyvakt Bjørn ved porten i sør.",
			"Han har holdt vakt i tjue år og vet hvor farene lurer. Vil du gjøre det?",
		],
		"accept": ["Takk. Bjørn er brysk, men hjertet hans er av gull."],
		"progress": ["Bjørn står ved porten i sør. Du kan ikke gå glipp av ham."],
		"talk_lines": {"vakt": [
			"Så Maren har sendt deg? Hun har et godt øye for folk.",
			"Velkommen, {navn}. En {klasse} kan vi trenge her, skal jeg si deg.",
		]},
		"complete": ["Her, ta noen mynter for bryet. Kom tilbake til meg, jeg har mer arbeid til deg."],
	},
	"problemer_i_skogen": {
		"title": "Problemer i skogen",
		"summary": "Beseir 5 gobliner.",
		"description": "Goblinene har tatt over det forlatte huset vest i landsbyen og plager alle som går forbi. Landsbyvakt Bjørn vil at noen tynner ut flokken.",
		"giver": "vakt",
		"level": 2,
		"min_level": 1,
		"objectives": [{"type": "kill", "monster": "goblin", "count": 5, "text": "Gobliner beseiret"}],
		"rewards": {"xp": 150, "gold": 40, "items": [["helsedrikk", 2]]},
		"offer": [
			"Gobliner, {navn}. De har tatt over det gamle huset i vest og hulen i øst.",
			"Hver natt stjeler de fra lagrene våre. Kan du beseire fem av dem?",
		],
		"accept": ["Bra! Huset ligger rett vest for torget. Gå gjennom den gylne runesirkelen."],
		"progress": ["Fortsatt gobliner der ute? Tynn ut flokken, så skal du få betalt."],
		"complete": [
			"Fem gobliner! Det blir stille netter i Greenvale en stund nå.",
			"Her er lønnen din, og et par helsedrikker fra lageret. Du har fortjent dem.",
		],
	},
	"forsyninger_til_smeden": {
		"title": "Forsyninger til smeden",
		"summary": "Finn 3 metallbiter og gi dem til smeden.",
		"description": "Goblinene har stjålet metallet til Smed Halvard. Han trenger 3 metallbiter tilbake for å kunne smi verktøy til landsbyen. Goblinene bærer dem på seg, og noe kan ligge igjen i det forlatte huset.",
		"giver": "smed",
		"level": 2,
		"min_level": 2,
		"objectives": [{"type": "collect", "item": "metallbit", "count": 3, "text": "Metallbiter funnet"}],
		"rewards": {"xp": 130, "gold": 35},
		"offer": [
			"Hm? Ja, jeg er smeden. Eller, jeg var det, før goblinene stjal alt metallet mitt.",
			"Skaff meg tre metallbiter. Goblinene har dem på seg, og noe ligger sikkert slengt i det forlatte huset.",
		],
		"accept": ["Tre biter. Ikke mer, ikke mindre. Ambolten min venter."],
		"progress": ["Har du metallet mitt? Jeg trenger tre biter."],
		"complete": [
			"Ja! Det er mitt jern, det kjenner jeg igjen. Rustent, men godt.",
			"Ta denne betalingen. Nå kan smia i Greenvale gløde igjen.",
		],
	},
	"ulveproblemet": {
		"title": "Ulveproblemet",
		"summary": "Beseir 3 ulver.",
		"description": "Ulvene fra hulen i øst har begynt å ta sauer fra beitene. Jeger Sigrid vil at noen viser dem at Greenvale ikke er et lett bytte.",
		"giver": "jeger",
		"level": 4,
		"min_level": 3,
		"objectives": [{"type": "kill", "monster": "ulv", "count": 3, "text": "Ulver beseiret"}],
		"rewards": {"xp": 260, "gold": 60, "class_items": {
			"kriger": "ulvebaneoks", "magiker": "manesolvstav", "jeger": "ulvehylsbue", "paladin": "morgenlys"}},
		"offer": [
			"Du har rykte på deg, {navn}. Bra. Jeg trenger noen med mot.",
			"Ulvene fra hiet i øst tar sauene våre. Beseir tre av dem, så skal du få noe fra mitt eget våpenlager.",
		],
		"accept": ["Hiet ligger øst for torget. Pass deg for de store gråe."],
		"progress": ["Ulvene er sultne og sinte. Ikke undervurder dem."],
		"complete": [
			"Tre ulver! Sauene kan beite i fred igjen.",
			"Som lovet: et våpen fra lageret mitt. Det passer en {klasse} som deg.",
		],
	},
	"den_tapte_amuletten": {
		"title": "Den tapte amuletten",
		"summary": "Finn Ingrids amulett i skogen.",
		"description": "Ingrid mistet morens sølvamulett da hun plukket bær i Skogvokterens lund. Amuletten har en blå stein som lyser svakt. Den bør ligge et sted nær inngangen til lunden.",
		"giver": "ingrid",
		"level": 4,
		"min_level": 4,
		"objectives": [{"type": "collect", "item": "solvamulett", "count": 1, "text": "Amuletten funnet"}],
		"rewards": {"xp": 300, "gold": 30, "items": [["lykkeanheng", 1]]},
		"offer": [
			"Å, unnskyld ... jeg er litt lei meg. Jeg mistet amuletten til mor i skogen.",
			"Det var i Skogvokterens lund, nær inngangen. Men ulvene ... jeg tør ikke gå tilbake. Kan du finne den?",
		],
		"accept": ["Tusen takk! Den har en blå stein som lyser. Du ser den sikkert i mørket."],
		"progress": ["Har du sett den? En sølvamulett med en blå stein ..."],
		"complete": [
			"Det er den! Å, mor ... Tusen, tusen takk, {navn}.",
			"Ta dette anhenget. Det har passet på familien vår lenge. Nå skal det passe på deg.",
		],
	},
	"skogens_vokter": {
		"title": "Skogens vokter",
		"summary": "Beseir Skogvokteren i lunden.",
		"description": "Hjertesteinen flimrer fordi Skogvokteren i nord har blitt syk og rasende. Eldste Maren ber deg om å beseire den, slik at skogen kan finne fred igjen.",
		"giver": "maren",
		"level": 8,
		"min_level": 6,
		"requires": ["ulveproblemet"],
		"objectives": [{"type": "kill", "monster": "skogvokter", "count": 1, "text": "Skogvokteren beseiret"}],
		"rewards": {"xp": 900, "gold": 200, "items": [["vokterring", 1]]},
		"offer": [
			"{navn} ... nå vet jeg hvorfor Hjertesteinen flimrer.",
			"Skogvokteren i lunden nord for landsbyen har blitt syk. Raseriet dens tapper lyset fra steinen.",
			"Det er farlig, men du har vokst. Vil du gi skogen fred?",
		],
		"accept": ["Måtte Hjertesteinens lys gå med deg. Gå gjennom porten i nord."],
		"progress": ["Skogvokteren venter innerst i lunden. Gjør deg klar før du går."],
		"complete": [
			"Hjertesteinen lyser klarere enn på mange år. Du har reddet Greenvale, {navn}.",
			"Denne ringen ble funnet ved røttene for lenge siden. Den hører hjemme hos en helt.",
		],
	},
}
