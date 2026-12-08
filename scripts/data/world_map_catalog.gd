extends RefCounted
## The illustrated world map (phase 8). Pure data: where every place sits on
## the map and what the land around it looks like. Everything else (names,
## descriptions, levels, the places inside, discovery) comes from the game's
## own area data (area_registry.gd), so the map follows the game.
##
## Map coordinates: 1250 x 700, north up. The relative positions follow the
## game: Ravnedalen and the guardian's grove lie north of Greenvale, the old
## house to the west and the wolves' den to the east; Frostheim is the city
## of the north, with Skyggenes skog to the west, Frostfjellene to the north
## and De gamle ruinene to the east (its gates say so). Phase 10: Askelandet
## lies beyond the ruins in the far east: Glødhavn, Askesletta and Ildfjellet.

const SIZE := Vector2(1250, 700)

## Map position of every place ("" = Greenvale). Places not listed here
## (the houses in Frostheim) are not drawn as markers; they are listed as
## important places in their town's info box.
const PLACES := {
	"": Vector2(470, 565),
	"forlatt_hus": Vector2(388, 572),
	"provearenaen": Vector2(418, 530),
	"ulvehiet": Vector2(552, 578),
	"skogvokterens_lund": Vector2(452, 492),
	"vokterens_kammer": Vector2(486, 470),
	"ravnedalen": Vector2(655, 452),
	"goblinleiren": Vector2(690, 405),
	"grimtanns_hall": Vector2(728, 384),
	"ulvehulen": Vector2(612, 404),
	"grapels_hi": Vector2(578, 382),
	"roverskjulet": Vector2(712, 492),
	"frostheim": Vector2(470, 272),
	"skyggeskog": Vector2(228, 290),
	"gruve": Vector2(205, 216),
	"gruvedypet": Vector2(168, 192),
	"skyggehulen": Vector2(160, 318),
	"glemte_tempel": Vector2(282, 232),
	"frostfjell": Vector2(470, 108),
	"isgrotten": Vector2(392, 86),
	"trollgruven": Vector2(548, 132),
	"isdragens_reir": Vector2(572, 64),
	"ruiner": Vector2(742, 278),
	"skyggetempel": Vector2(770, 214),
	"helligdom": Vector2(810, 192),
	"ruinhallen": Vector2(808, 316),
	"runekrypten": Vector2(700, 216),
	# Phase 10: Askelandet
	"glodhavn": Vector2(1010, 255),
	"askesletta": Vector2(905, 395),
	"svovelgrotta": Vector2(850, 432),
	"svovelmorens_reir": Vector2(820, 462),
	"askeleiren": Vector2(938, 458),
	"ildfjellet": Vector2(1072, 140),
	"obsidiantarnet": Vector2(1004, 108),
	"drakeredet": Vector2(1150, 152),
	"ildfjellets_hjerte": Vector2(1084, 66),
}

## Greenvale is not an area resource: its map entry is written here.
const GREENVALE := {
	"name": "Greenvale",
	"type": "Landsby",
	"desc": "En fredelig landsby under Hjertesteinen. Her bor handelsfolk, smeden og Eldste Maren, og her starter alle eventyr.",
	"important": ["Hjertesteinen på torget", "Eldste Maren på torget", "Smed Halvard ved essa", "Eventyrer Rune ved porten"],
}

## The land itself, drawn under the places.
## Mountains: [centre, size]. Forests: [centre, radius, kind]. Rivers: lines.
## Lakes: [centre, radii]. Roads: lines between places.
const MOUNTAINS := [
	[Vector2(300, 70), 46], [Vector2(352, 48), 58], [Vector2(420, 40), 50], [Vector2(520, 36), 62],
	[Vector2(610, 52), 54], [Vector2(668, 84), 44], [Vector2(330, 128), 38], [Vector2(612, 122), 40],
	[Vector2(460, 160), 30], [Vector2(250, 120), 34], [Vector2(710, 130), 32],
	[Vector2(905, 120), 40], [Vector2(950, 180), 34], [Vector2(80, 120), 40], [Vector2(60, 470), 30],
	[Vector2(880, 520), 34], [Vector2(980, 520), 28],
]
## Phase 10: volcanoes of Askelandet: [centre, size].
const VOLCANOES := [
	[Vector2(1084, 40), 58], [Vector2(1170, 92), 44], [Vector2(1196, 210), 36], [Vector2(990, 40), 34],
	[Vector2(1140, 330), 30],
]
const FORESTS := [
	[Vector2(228, 290), 118, "dark"], [Vector2(128, 380), 60, "dark"], [Vector2(300, 360), 46, "dark"],
	[Vector2(455, 500), 46, "green"], [Vector2(360, 610), 54, "green"], [Vector2(590, 630), 48, "green"],
	[Vector2(650, 450), 70, "green"], [Vector2(560, 470), 34, "green"], [Vector2(780, 470), 46, "green"],
	[Vector2(470, 200), 30, "snow"], [Vector2(380, 230), 36, "snow"], [Vector2(570, 220), 34, "snow"],
	[Vector2(1100, 270), 46, "ash"], [Vector2(880, 380), 40, "ash"], [Vector2(1010, 400), 34, "ash"],
]
const RIVERS := [
	[Vector2(600, 150), Vector2(612, 220), Vector2(590, 300), Vector2(606, 380), Vector2(580, 470), Vector2(548, 540), Vector2(530, 610)],
	[Vector2(372, 150), Vector2(350, 220), Vector2(318, 290), Vector2(300, 350), Vector2(250, 420), Vector2(180, 470)],
]
const LAKES := [
	[Vector2(528, 168), Vector2(30, 16), "ice"], [Vector2(530, 616), Vector2(26, 15), "water"],
	[Vector2(735, 470), Vector2(20, 12), "water"], [Vector2(170, 480), Vector2(36, 20), "water"],
]
const ROADS := [
	[Vector2(470, 565), Vector2(462, 470), Vector2(440, 380), Vector2(470, 272)],
	[Vector2(470, 565), Vector2(560, 520), Vector2(655, 452)],
	[Vector2(470, 272), Vector2(350, 280), Vector2(228, 290)],
	[Vector2(470, 272), Vector2(470, 108)],
	[Vector2(470, 272), Vector2(610, 270), Vector2(742, 278)],
	[Vector2(742, 278), Vector2(880, 272), Vector2(1010, 255)],
	[Vector2(1010, 255), Vector2(960, 330), Vector2(905, 395)],
	[Vector2(1010, 255), Vector2(1072, 140)],
]
## Outline of the land (the rest is sea).
const COAST := [
	Vector2(40, 60), Vector2(160, 30), Vector2(300, 20), Vector2(480, 12), Vector2(660, 18), Vector2(820, 40),
	Vector2(960, 30), Vector2(1100, 16), Vector2(1205, 50), Vector2(1236, 180), Vector2(1224, 300), Vector2(1180, 380),
	Vector2(1080, 430), Vector2(1010, 480), Vector2(990, 560), Vector2(940, 610), Vector2(820, 670),
	Vector2(640, 688), Vector2(470, 680), Vector2(300, 690), Vector2(150, 660), Vector2(40, 600), Vector2(18, 460),
	Vector2(36, 320), Vector2(14, 190),
]

## Name of each kind of place on the map.
const KIND_NAMES := {0: "Hus", 1: "Hule", 2: "Lund", 3: "By", 4: "Villmark", 5: "Kampområde"}
