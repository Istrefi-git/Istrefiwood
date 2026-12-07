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
##     {type: "visit",   area: id,               text}  enter the place (area_catalog.gd)
##   tier:      enkel / flertrinn / vanskelig / kjede / kjede_slutt / hoved:
##              decides the XP from the level (quest_log.gd quest_xp)
##   rewards: {gold, items: [[id, count]], class_items: {class id: item id}}
##            (xp: fixed XP, only for quests without a tier)
##   offer / accept / progress / complete: dialogue lines ({navn}, {klasse})
##   talk_lines: {npc id: lines said when a "talk" objective is done there}

## Names of the quest givers (npc_id -> name shown in the quest log).
const NPC_NAMES := {
	"maren": "Eldste Maren",
	"torstein": "Våpenhandler Torstein",
	"ragna": "Rustningsmaker Ragna",
	"liv": "Urtekone Liv",
	"vakt": "Landsbyvakt Bjørn",
	"jeger": "Jeger Sigrid",
	"smed": "Smed Halvard",
	"ingrid": "Landsbyboer Ingrid",
	"torvik": "Vaktkaptein Torvik",
	"ylva": "Jeger Ylva",
	"aslak": "Lærde Aslak",
	"gudrun": "Gudrun",
	"eivind": "Vakt Eivind",
	"brage": "Smed Brage",
	"solveig": "Alkymist Solveig",
	"hakon": "Gruvearbeider Håkon",
	"eirik": "Pilegrim Eirik",
	"ragnhild": "Jarl Ragnhild",
}

const QUESTS := {
	"et_nytt_ansikt": {
		"tier": "enkel",
		"title": "Et nytt ansikt",
		"summary": "Hils på landsbyvakten ved porten.",
		"description": "Eldste Maren vil at du skal hilse på Landsbyvakt Bjørn ved porten. Han vet mer enn noen om farene rundt Greenvale.",
		"giver": "maren",
		"turn_in": "vakt",
		"level": 1,
		"min_level": 1,
		"objectives": [{"type": "talk", "npc": "vakt", "text": "Snakk med Landsbyvakt Bjørn"}],
		"rewards": {"gold": 15},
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
		"tier": "enkel",
		"title": "Problemer i skogen",
		"summary": "Beseir 5 gobliner.",
		"description": "Goblinene har tatt over det forlatte huset vest i landsbyen og plager alle som går forbi. Landsbyvakt Bjørn vil at noen tynner ut flokken.",
		"giver": "vakt",
		"level": 2,
		"min_level": 1,
		"objectives": [{"type": "kill", "monster": "goblin", "count": 5, "text": "Gobliner beseiret"}],
		"rewards": {"gold": 40, "items": [["helsedrikk", 2]]},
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
		"tier": "enkel",
		"title": "Forsyninger til smeden",
		"summary": "Finn 3 metallbiter og gi dem til smeden.",
		"description": "Goblinene har stjålet metallet til Smed Halvard. Han trenger 3 metallbiter tilbake for å kunne smi verktøy til landsbyen. Goblinene bærer dem på seg, og noe kan ligge igjen i det forlatte huset.",
		"giver": "smed",
		"level": 2,
		"min_level": 2,
		"objectives": [{"type": "collect", "item": "metallbit", "count": 3, "text": "Metallbiter funnet"}],
		"rewards": {"gold": 35},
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
		"tier": "enkel",
		"title": "Ulveproblemet",
		"summary": "Beseir 3 ulver.",
		"description": "Ulvene fra hulen i øst har begynt å ta sauer fra beitene. Jeger Sigrid vil at noen viser dem at Greenvale ikke er et lett bytte.",
		"giver": "jeger",
		"level": 4,
		"min_level": 3,
		"objectives": [{"type": "kill", "monster": "ulv", "count": 3, "text": "Ulver beseiret"}],
		"rewards": {"gold": 60, "class_items": {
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
		"tier": "flertrinn",
		"title": "Den tapte amuletten",
		"summary": "Finn Ingrids amulett i skogen.",
		"description": "Ingrid mistet morens sølvamulett da hun plukket bær i Skogvokterens lund. Amuletten har en blå stein som lyser svakt. Den bør ligge et sted nær inngangen til lunden.",
		"giver": "ingrid",
		"level": 4,
		"min_level": 4,
		"objectives": [{"type": "collect", "item": "solvamulett", "count": 1, "text": "Amuletten funnet"}],
		"rewards": {"gold": 30, "items": [["lykkeanheng", 1]]},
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
		"tier": "hoved",
		"title": "Skogens vokter",
		"summary": "Beseir Skogvokteren i lunden.",
		"description": "Hjertesteinen flimrer fordi Skogvokteren i nord har blitt syk og rasende. Eldste Maren ber deg om å beseire den, slik at skogen kan finne fred igjen.",
		"giver": "maren",
		"level": 8,
		"min_level": 6,
		"requires": ["ulveproblemet"],
		"objectives": [{"type": "kill", "monster": "skogvokter", "count": 1, "text": "Skogvokteren beseiret"}],
		"rewards": {"gold": 200, "items": [["vokterring", 1]]},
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
	# --- Fase 6: Ravnedalen, Frostheim og nordlandene ---
	"graapels_jakt": {
		"tier": "vanskelig",
		"title": "Jakten på Gråpels",
		"summary": "Fell den store ulven Gråpels i Ravnedalen.",
		"description": "En enorm grå ulv, kalt Gråpels av jegerne, leder flokkene i Ravnedalen nord for Greenvale. Jeger Sigrid vil ha den felt før den lærer ulvene å angripe landsbyen.",
		"giver": "jeger",
		"level": 16,
		"min_level": 14,
		"requires": ["ulveproblemet"],
		"objectives": [{"type": "kill", "monster": "grapels", "count": 1, "text": "Gråpels felt"}],
		"rewards": {"gold": 180, "class_items": {
			"kriger": "kriger_vapen_15", "magiker": "magiker_vapen_15", "jeger": "jeger_vapen_15", "paladin": "paladin_vapen_15"}},
		"offer": [
			"Husker du ulvene fra hiet, {navn}? De var valper mot den jeg snakker om nå.",
			"Oppe i Ravnedalen, nordøst for landsbyen, går en ulv så stor som en okse. Vi kaller den Gråpels.",
			"Den har samlet flokkene. Før eller siden kommer de hit. Vil du jakte den med meg i tankene?",
		],
		"accept": ["Ravnedalen ligger nordøst for torget. Gråpels holder til vest i dalen, mellom de døde trærne."],
		"progress": ["Gråpels er sterkere enn noen ulv du har møtt. Ha helsedrikker klare."],
		"complete": [
			"Du felte Gråpels? Jeg hørte hylene helt hit i natt, og så ble det stille.",
			"Ta dette våpenet. Jeg smidde det for den dagen noen fortjente det.",
		],
	},
	"grimtanns_fall": {
		"tier": "vanskelig",
		"title": "Grimtanns fall",
		"summary": "Beseir orkehøvdingen Grimtann og ta med tannen hans som bevis.",
		"description": "Orkehøvdingen Grimtann har slått leir innerst i Ravnedalen og plyndrer handelsveien nordover. Landsbyvakt Bjørn vil ha bevis på at han er borte: Grimtanns berømte tann.",
		"giver": "vakt",
		"level": 19,
		"min_level": 17,
		"requires": ["problemer_i_skogen"],
		"objectives": [
			{"type": "kill", "monster": "grimtann", "count": 1, "text": "Grimtann beseiret"},
			{"type": "collect", "item": "grimtanns_tann", "count": 1, "text": "Grimtanns tann"},
		],
		"rewards": {"gold": 300, "items": [["helsedrikk", 3]]},
		"offer": [
			"{navn}. Det kommer ingen handelsmenn fra nord lenger. Vet du hvorfor?",
			"En ork som kaller seg Grimtann har tatt veien gjennom Ravnedalen. Han bærer en tann rundt halsen, stor som en dolk.",
			"Beseir ham og ta med tannen, så vet jeg at det er gjort. Er du med?",
		],
		"accept": ["Grimtann holder til i den nordlige enden av dalen. Han slår hardt, men han er treg."],
		"progress": ["Ingen tann, ingen lønn. Det er ikke fordi jeg ikke stoler på deg, men kongen vil ha bevis."],
		"complete": [
			"Den tannen ... ja. Det er Grimtanns. Den lukter fortsatt ork.",
			"Handelsveien er åpen igjen takket være deg. Her er belønningen, og noe for sårene.",
		],
	},
	"veien_nordover": {
		"tier": "hoved",
		"title": "Veien nordover",
		"summary": "Reis til Frostheim og meld deg for Vaktkaptein Torvik.",
		"description": "Eldste Maren har fått brev fra Frostheim i nord: skyggene sprer seg, og byen trenger hjelp. Hun ber deg reise dit og melde deg for Vaktkaptein Torvik ved byporten.",
		"giver": "maren",
		"turn_in": "torvik",
		"level": 20,
		"min_level": 20,
		"requires": ["skogens_vokter"],
		"objectives": [
			{"type": "visit", "area": "frostheim", "text": "Reis til Frostheim"},
			{"type": "talk", "npc": "torvik", "text": "Meld deg for Vaktkaptein Torvik"},
		],
		"rewards": {"gold": 150, "items": [["manadrikk", 2]]},
		"offer": [
			"En ravn kom med brev i natt, {navn}. Fra Jarl Ragnhild i Frostheim.",
			"Det samme mørket som gjorde Skogvokteren syk, sprer seg i nord. De trenger noen som deg.",
			"Følg veien sør ut av landsbyen. Meld deg for Vaktkaptein Torvik når du kommer fram.",
		],
		"accept": ["Kle deg varmt. Og husk: Greenvale vil alltid være hjemmet ditt."],
		"progress": ["Veien mot Frostheim går ut fra sørenden av landsbyen. Torvik står ved byporten."],
		"talk_lines": {"torvik": [
			"Fra Greenvale, sier du? Maren skrev at du ville komme.",
			"Godt. Vi trenger hvert sverd vi kan få, {navn}.",
		]},
		"complete": [
			"Velkommen til Frostheim. Det er kaldt her, men folket er varmt.",
			"Ta denne lønnen fra jarlen. Og snakk med meg igjen, jeg har allerede arbeid til deg.",
		],
	},
	"skygger_i_skogen": {
		"tier": "flertrinn",
		"title": "Skygger i skogen",
		"summary": "Beseir 6 skyggeulver og 4 mørke gobliner i Skyggeskogen.",
		"description": "Vaktkaptein Torvik har mistet tre patruljer i Skyggeskogen vest for byen. Skyggeulver og mørke gobliner jakter på alt som beveger seg. Han vil at du renser stiene.",
		"giver": "torvik",
		"level": 22,
		"min_level": 20,
		"objectives": [
			{"type": "kill", "monster": "skyggeulv", "count": 6, "text": "Skyggeulver beseiret"},
			{"type": "kill", "monster": "mork_goblin", "count": 4, "text": "Mørke gobliner beseiret"},
		],
		"rewards": {"gold": 260, "items": [["helsedrikk", 2]]},
		"offer": [
			"Skyggeskogen var vår beste jaktmark. Nå kommer ingen patruljer tilbake derfra.",
			"Ulver med øyne som glør, og gobliner som har byttet ut kniven med svart magi.",
			"Rens stiene for meg, {navn}. Seks ulver og fire gobliner, så kan mine menn gå der igjen.",
		],
		"accept": ["Gå gjennom vestporten. Hold deg på stiene, og se deg over skulderen."],
		"progress": ["Skogen er fortsatt full av skygger. Ikke gi deg nå."],
		"complete": [
			"Patruljen fant stiene tomme i morges. Det har ikke skjedd på månedsvis.",
			"Du har vår takk. Her er betalingen fra vaktstyrken.",
		],
	},
	"den_savnede_gruvearbeideren": {
		"tier": "kjede",
		"title": "Den savnede gruvearbeideren",
		"summary": "Finn Gudruns mann Håkon dypt nede i den forlatte gruven.",
		"description": "Gudruns mann Håkon gikk inn i den forlatte gruven i Skyggeskogen for å hente sølv og kom aldri tilbake. De siste som så ham, sa at han gikk ned mot gruvedypet. Hun ber deg lete etter ham.",
		"giver": "gudrun",
		"level": 25,
		"min_level": 24,
		"objectives": [
			{"type": "visit", "area": "gruvedypet", "text": "Finn veien ned til gruvedypet"},
			{"type": "talk", "npc": "hakon", "text": "Finn Håkon"},
		],
		"rewards": {"gold": 200, "items": [["helsedrikk", 2], ["manadrikk", 1]]},
		"offer": [
			"Unnskyld ... er du eventyreren fra sør? Jeg heter Gudrun.",
			"Mannen min, Håkon, gikk inn i den gamle gruven i Skyggeskogen for ti dager siden. Han skulle bare hente litt sølv i de dype sjaktene.",
			"Ingen tør gå etter ham. Vil du lete? Bare si at han lever ...",
		],
		"accept": ["Gruven ligger nord i Skyggeskogen. Gruvedypet er innerst, bak sjakten i nord. Takk, takk!"],
		"progress": ["Har du funnet ham? Han gikk ned mot gruvedypet ..."],
		"talk_lines": {"hakon": [
			"Gudrun sendte deg? Å, Gudrun ... Hun har ikke gitt opp.",
			"Si til henne at jeg lever. Jeg kommer meg ikke forbi monstrene alene, men nå vet hun det i det minste.",
		]},
		"complete": [
			"Han lever! Å, Håkon ... Takk, {navn}. Jeg kan aldri betale deg nok.",
			"Ta dette. Det er alt vi har spart, men det er ditt.",
		],
	},
	"malm_til_smia": {
		"tier": "enkel",
		"title": "Malm til smia",
		"summary": "Skaff 8 jernmalm og 2 sølvmalm til Smed Brage.",
		"description": "Smed Brage har ikke fått malm siden gruven ble stengt. Uten jern kan ikke byens vakter få nye rustninger. Gruvemonstrene bærer malm på seg.",
		"giver": "brage",
		"level": 23,
		"min_level": 21,
		"objectives": [
			{"type": "collect", "item": "jernmalm", "count": 8, "text": "Jernmalm"},
			{"type": "collect", "item": "solvmalm", "count": 2, "text": "Sølvmalm"},
		],
		"rewards": {"gold": 380},
		"offer": [
			"Kald esse, tom ambolt. Det er hva som skjer når gruven stenger, {navn}.",
			"Goblinene og de mørke arbeiderne der nede sitter på malmen min. Åtte jern og to sølv, så kan jeg smi igjen.",
		],
		"accept": ["Steinmonstrene har også malm i seg. Slå hardt, det er det de forstår."],
		"progress": ["Åtte jernmalm og to sølvmalm. Esse er fortsatt kald."],
		"complete": [
			"Det er god malm! Kjenn tyngden. Nå skal det gløde i smia igjen.",
			"Her er betalingen. Og du vet hvor du finner meg om du trenger utstyr.",
		],
	},
	"gruvens_herre": {
		"tier": "kjede_slutt",
		"title": "Gruvens herre",
		"summary": "Beseir Gruvens herre i gruvedypet.",
		"description": "Håkon forteller om en kjempe av stein og jern som har våknet i gruvedypet. Så lenge den lever, kommer ingen ut av gruven i live.",
		"giver": "hakon",
		"level": 28,
		"min_level": 24,
		"requires": ["den_savnede_gruvearbeideren"],
		"objectives": [{"type": "kill", "monster": "gruvens_herre", "count": 1, "text": "Gruvens herre beseiret"}],
		"rewards": {"gold": 600, "class_items": {
			"kriger": "frostbitt", "magiker": "vinterens_arkanstav", "jeger": "vintervindens_bue", "paladin": "frostlysets_klinge"}},
		"offer": [
			"Vi gravde for dypt, {navn}. Under den nederste sjakten fant vi en hall som ingen mennesker har bygd.",
			"Noe sov der. Nå går det rundt med en hammer like stor som en vogn. Gruvens herre, kalte de gamle den.",
			"Hvis du beseirer den, får du min gamle families våpen. Det er det beste jeg kan gi.",
		],
		"accept": ["Herren holder til i den store hallen innerst i gruvedypet. Når den løfter hammeren, så forsvar deg!"],
		"progress": ["Jeg hører den fortsatt. Bom ... bom ... Den sover ikke."],
		"complete": [
			"Stille. For første gang på uker er det helt stille der nede.",
			"Ta dette våpenet. Det har ligget i familien vår i fem slektsledd. Det er ditt nå.",
		],
	},
	"ulvepels_til_vinteren": {
		"tier": "enkel",
		"title": "Ulvepels til vinteren",
		"summary": "Skaff 6 frostpelser til Jeger Ylva.",
		"description": "Vinteren blir hard, og barna i Frostheim trenger varme klær. Jeger Ylva ber deg skaffe pels fra frostulvene på Frostfjellet.",
		"giver": "ylva",
		"level": 27,
		"min_level": 25,
		"objectives": [{"type": "collect", "item": "frostpels", "count": 6, "text": "Frostpelser"}],
		"rewards": {"gold": 320, "items": [["helsedrikk", 2]]},
		"offer": [
			"Du har sterke armer, {navn}. Jeg har et arbeid for dem.",
			"Frostulvene på fjellet har den tykkeste pelsen i nord. Seks pelser holder barna i byen varme hele vinteren.",
		],
		"accept": ["Frostfjellet ligger nord for byen. Ulvene jakter i flokk, så ikke gå deg vill."],
		"progress": ["Seks pelser. Barna fryser allerede om nettene."],
		"complete": [
			"Fine pelser! Hele og tykke. Du er en bedre jeger enn du ser ut som.",
			"Ta betalingen. Barna i Frostheim kommer til å huske deg i vinter.",
		],
	},
	"trollet_ved_passet": {
		"tier": "vanskelig",
		"title": "Trollene ved passet",
		"summary": "Beseir 2 frosttroll på Frostfjellet.",
		"description": "To frosttroll har begynt å kaste steiner på karavanene som kommer over fjellet. Vakt Eivind ved nordporten vil ha dem fjernet.",
		"giver": "eivind",
		"level": 34,
		"min_level": 32,
		"objectives": [{"type": "kill", "monster": "frosttroll", "count": 2, "text": "Frosttroll beseiret"}],
		"rewards": {"gold": 520, "items": [["trolltannamulett", 1]]},
		"offer": [
			"Hørte du det braket i går? Det var et frosttroll som veltet en karavane.",
			"Det er to av dem nå. Store som hus og dumme som stein, men de slår som et snøskred.",
			"Fjern dem, {navn}, så skal du få noe vi fant i en troll-hule for lenge siden.",
		],
		"accept": ["Trollene holder til høyt oppe på Frostfjellet, vest og nord. Ikke la dem treffe deg to ganger på rad."],
		"progress": ["Trollene kaster fortsatt stein. Jeg kan høre dem herfra."],
		"complete": [
			"Begge to? Da får karavanene endelig komme fram.",
			"Ta denne amuletten. Den er laget av en trolltann, og den gjør bæreren seig som et troll.",
		],
	},
	"isdragens_unge": {
		"tier": "vanskelig",
		"title": "Isdragens unge",
		"summary": "Beseir isdrageungen på Frostfjellet.",
		"description": "Jeger Ylva har sett spor etter en ung isdrage høyt oppe på Frostfjellet. Den er ennå ung, men om den får vokse, kan den legge hele Frostheim øde.",
		"giver": "ylva",
		"level": 38,
		"min_level": 35,
		"requires": ["ulvepels_til_vinteren"],
		"objectives": [{"type": "kill", "monster": "isdrageunge", "count": 1, "text": "Isdrageungen beseiret"}],
		"rewards": {"gold": 750, "items": [["frostkrystallring", 1]]},
		"offer": [
			"Jeg så spor i snøen i går, {navn}. Klør like store som skjold.",
			"En isdrage. Ung ennå, men den vokser for hver vinter. Om ti år brenner den byen vår med is.",
			"Det må gjøres nå, mens den fortsatt kan beseires. Er du modig nok?",
		],
		"accept": ["Den har reiret sitt øst på fjellet, under isbreen. Kle deg varmt, pusten dens fryser blod."],
		"progress": ["Dragen vokser for hver dag som går."],
		"complete": [
			"Isdrageungen er borte? Da sover Frostheim tryggere i mange år framover.",
			"Denne ringen fant vi i reiret til en gammel drage for lenge siden. Isen i den tar aldri slutt.",
		],
	},
	"solveigs_essens": {
		"tier": "flertrinn",
		"title": "Solveigs essens",
		"summary": "Skaff 5 skyggeessenser og 3 åndestøv til Alkymist Solveig.",
		"description": "Alkymist Solveig vil lage en drikk som beskytter byens vakter mot skyggemagi. Hun trenger essens fra skyggevesener og støv fra skogsånder.",
		"giver": "solveig",
		"level": 26,
		"min_level": 22,
		"objectives": [
			{"type": "collect", "item": "skyggeessens", "count": 5, "text": "Skyggeessenser"},
			{"type": "collect", "item": "andestov", "count": 3, "text": "Åndestøv"},
		],
		"rewards": {"gold": 280, "items": [["manadrikk", 3], ["helsedrikk", 2]]},
		"offer": [
			"Å, en kunde! Eller ... nei, du ser ut som en som kan hjelpe meg med noe annet.",
			"Jeg prøver å brygge et vern mot skyggemagi. Fem skyggeessenser og tre klyper åndestøv, så skal jeg få det til.",
		],
		"accept": ["Skyggekrigere og mørke gobliner bærer essensen. Støvet finner du hos skogsåndene."],
		"progress": ["Fem essenser og tre åndestøv. Gryten min venter."],
		"complete": [
			"Perfekt! Se hvordan essensen virvler ... Dette blir min beste drikk noensinne.",
			"Ta noen drikker fra lageret som takk. Du kommer til å trenge dem der du skal.",
		],
	},
	"runene_i_ruinene": {
		"tier": "kjede",
		"title": "Runene i ruinene",
		"summary": "Undersøk de gamle ruinene, samle 3 runesteiner og stans 3 magiske konstrukter.",
		"description": "Lærde Aslak tror de gamle ruinene øst for byen skjuler sannheten om skyggene. De magiske konstruktene der har begynt å røre seg igjen. Han trenger runesteiner for å tyde inskripsjonene.",
		"giver": "aslak",
		"level": 33,
		"min_level": 31,
		"objectives": [
			{"type": "visit", "area": "ruiner", "text": "Finn de gamle ruinene"},
			{"type": "collect", "item": "runestein", "count": 3, "text": "Runesteiner"},
			{"type": "kill", "monster": "magisk_konstrukt", "count": 3, "text": "Magiske konstrukter stanset"},
		],
		"rewards": {"gold": 500, "items": [["manadrikk", 2]]},
		"offer": [
			"Ah, {navn}! Har du noen gang lurt på hvor skyggene kommer fra?",
			"Jeg tror svaret står skrevet i ruinene øst for byen. Men konstruktene der har våknet, og de liker ikke besøk.",
			"Ta med tre runesteiner, og stans tre av konstruktene, så kan jeg lese det de gamle skrev.",
		],
		"accept": ["Ruinene ligger øst for byen. Runesteinene bæres av vokterne der, så du må nok slåss for dem."],
		"progress": ["Tre runesteiner og tre konstrukter. Kunnskapen venter!"],
		"complete": [
			"Se her ... «Den som vokter templet, skal falle i skygge». Det er en advarsel!",
			"Templet under ruinene. Det er der skyggene kommer fra. Ta denne betalingen, og snakk med jarlen.",
		],
	},
	"templets_siste_vokter": {
		"tier": "hoved",
		"title": "Templets siste vokter",
		"summary": "Finn Pilegrim Eirik i Skyggetempelet og beseir Den falne vokteren.",
		"description": "Jarl Ragnhild vet nå at skyggene kommer fra templet under ruinene. Den gamle vokteren av templet har falt i mørket. Hun ber deg finne pilegrimen Eirik i templet og gjøre slutt på vokteren én gang for alle.",
		"giver": "ragnhild",
		"level": 40,
		"min_level": 35,
		"requires": ["runene_i_ruinene", "gruvens_herre"],
		"objectives": [
			{"type": "talk", "npc": "eirik", "text": "Finn Pilegrim Eirik i Skyggetempelet"},
			{"type": "kill", "monster": "den_falne_vokteren", "count": 1, "text": "Den falne vokteren beseiret"},
		],
		"rewards": {"gold": 1200, "class_items": {
			"kriger": "fjellknuseren", "magiker": "nordlyssepteret", "jeger": "den_hvite_orns_bue", "paladin": "nordlysets_hellige_klinge"}},
		"offer": [
			"{navn}. Aslak har fortalt meg alt. Skyggene kommer fra templet under ruinene.",
			"Templets vokter skulle beskytte oss. Nå er det den som sender mørket ut over landet.",
			"En pilegrim ved navn Eirik dro dit for å be. Finn ham, og gjør slutt på vokteren. Frostheims skjebne ligger i dine hender.",
		],
		"accept": ["Måtte nordlyset lyse over deg. Kom tilbake som en helt, eller ikke i det hele tatt."],
		"progress": ["Templet ligger under ruinene. Eirik vet veien til den indre helligdommen."],
		"talk_lines": {"eirik": [
			"Jarlen sendte deg? Da er det fortsatt håp.",
			"Vokteren venter i den indre helligdommen, bak porten i nord. Når den løfter et skjold av skygge, må du slå hardere.",
		]},
		"complete": [
			"Mørket letter. Jeg kan se det fra vinduet: nordlyset er tilbake over fjellet.",
			"Du har reddet Frostheim, {navn}. Ta dette våpenet fra jarlens eget skattkammer. Ingen har fortjent det mer.",
		],
	},
}
