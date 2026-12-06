extends RefCounted
## The tutorial (phase 8): what the guide says and what the player tries out
## after each explanation. Pure data; tutorial_state.gd keeps the progress
## in the save, tutorial.gd shows it through the normal dialogue box.
##
## Each step:
##   id      name of the step
##   lines   what the guide says (short sentences, one per box)
##   task    the short task shown in the hint panel while it is open
##   done    when the task is done:
##             {"type": "move", "distance": m}   walk that far
##             {"type": "flag", "flag": id}      a saved flag is set
##             {"type": "event", "event": id}    the player did it (tutorial_state.gd EVENTS)
##             {"type": "quest", "event": id}    has taken a quest AND did the event
##           (no "done": the step ends when the guide has spoken)
##   target  npc_id of the villager to point at (a golden arrow), optional
##   choices the first step asks whether to go on or skip

const GUIDE_NAME := "Eventyrer Rune"
const GUIDE_ID := "veileder"
const GUIDE_LOOK := "veileder"
## Where the guide stands in Greenvale when not walking with the player.
const GUIDE_HOME := Vector3(-3.6, 0, 15.2)
## Where the guide comes from on the very first start.
const GUIDE_ARRIVE_FROM := Vector3(0.6, 0, 9.6)

const STEPS := [
	{"id": "velkommen",
		"lines": ["Hei der! Du må være den nye eventyreren. Velkommen til Greenvale, {navn}!",
			"Jeg heter Rune. Jeg har vandret i disse landene i mange år.",
			"Vil du at jeg viser deg det viktigste før du drar ut?"],
		"choices": ["Fortsett opplæringen", "Hopp over"]},
	{"id": "bevegelse",
		"lines": ["Først: å gå.",
			"På PC går du med WASD eller piltastene. Du kan også klikke på bakken.",
			"På mobil trykker du på bakken der du vil gå.",
			"Prøv selv! Gå en liten runde, så følger jeg etter."],
		"task": "Gå en liten runde", "done": {"type": "move", "distance": 7.0}},
	{"id": "snakke",
		"lines": ["Flott! Nå skal du lære å snakke med folk.",
			"Gå bort til noen og trykk E, Mellomrom eller SNAKK-knappen.",
			"Eldste Maren står på torget. Gå og hils på henne!"],
		"task": "Snakk med Eldste Maren", "done": {"type": "flag", "flag": "met_maren"}, "target": "maren"},
	{"id": "oppdrag",
		"lines": ["Ser du et gult ! over hodet til noen? Da har de et oppdrag til deg.",
			"Snakk med dem og velg «Godta oppdraget».",
			"Trykk J eller Oppdrag-knappen for å se oppdragene dine.",
			"Fremgangen ser du også øverst til høyre på skjermen.",
			"Et grått ? betyr at oppdraget pågår. Et grønt ? betyr at du kan levere det."],
		"task": "Godta et oppdrag og åpne oppdragsloggen (J)", "done": {"type": "quest", "event": "quests"}, "target": "maren"},
	{"id": "kamp",
		"lines": ["Nå litt om kamp.",
			"Monstrene holder til i huler, leirer og ruiner. Aldri her i landsbyen.",
			"Gå inn gjennom en gyllen sirkel. En rød sirkel er et monster: gå inn i den for å kjempe.",
			"Se på nivået over monsteret. Grønt er lett, gult er jevnt, rødt er farlig.",
			"I kampen velger du Angrip, en ferdighet eller Forsvar.",
			"Drikker gir deg helse og mana når det trengs.",
			"Ulvehiet ligger øst i landsbyen, og Det forlatte huset i vest.",
			"Vinn en kamp, så snakkes vi etterpå!"],
		"task": "Vinn en kamp (Ulvehiet eller Det forlatte huset)", "done": {"type": "event", "event": "battle"}},
	{"id": "inventar",
		"lines": ["Godt kjempet!",
			"Monstre gir XP, gull og noen ganger utstyr.",
			"Trykk I eller Inventar-knappen for å se sekken din.",
			"Trykk på utstyr for å ta det på deg. Bedre utstyr gir mer angrep og forsvar."],
		"task": "Åpne inventaret (I)", "done": {"type": "event", "event": "inventory"}},
	{"id": "butikk",
		"lines": ["Gullet ditt kan du bruke i butikkene rundt torget.",
			"Torstein selger våpen, Ragna rustning og Liv drikker.",
			"Du kan også selge ting du ikke trenger.",
			"Gå inn i Torsteins våpen, snakk med Torstein og velg «Handle»."],
		"task": "Åpne butikken til Torstein", "done": {"type": "event", "event": "shop"}, "target": "torstein"},
	{"id": "smie",
		"lines": ["Smed Halvard smir nytt utstyr av materialer du finner.",
			"Han kan også oppgradere utstyret ditt, fra +0 helt til +10.",
			"Snakk med Halvard, velg «Handle» og se på fanene Smi og Oppgrader."],
		"task": "Se på Smi eller Oppgrader hos Smed Halvard", "done": {"type": "event", "event": "craft"}, "target": "smed"},
	{"id": "kart",
		"lines": ["Til slutt: kartet.",
			"Trykk på Kart-knappen øverst, eller M på tastaturet.",
			"Der ser du hele verden, hvor du er, og hvilke steder du har funnet."],
		"task": "Åpne kartet (M)", "done": {"type": "event", "event": "map"}},
	{"id": "ferdig",
		"lines": ["Nå vet du det viktigste!",
			"Vil du høre noe på nytt, finner du meg ved porten.",
			"Lykke til der ute, {navn}!"]},
]
