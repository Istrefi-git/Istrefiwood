extends Resource
## A place behind an entrance circle: a house, a dungeon, a town or a stretch
## of wilderness, with the battle circles inside it. Monster levels are fixed
## per circle: they belong to the place, not to the player's level.
##
## Places form a tree: every place has a `parent` ("" = Greenvale) and its
## entrance circle stands in the parent. Leaving goes back to the parent.
## Defined either as .tres files or as dictionaries in area_catalog.gd.

enum Kind { HOUSE, CAVE, GROVE, TOWN, WILDS, DUNGEON }

@export var id := ""
@export var display_name := ""
## Shown under the name when entering.
@export var subtitle := ""
@export var kind: Kind = Kind.HOUSE
## Look of the place (builders): "" = by kind, or e.g. "frostheim",
## "frost_interior", "skyggeskog", "frostfjell", "ruiner", "gruve", "tempel".
@export var theme := ""
## Interior style for houses with a theme ("vapen", "rustning", "alkymist",
## "vertshus", "smed", "hall", "hjem").
@export var interior := ""
## Towns: a defeated hero wakes up in the nearest town above the place.
@export var is_town := false

@export_group("Inngang")
## The place this one is entered from ("" = Greenvale).
@export var parent := ""
## Centre of the entrance circle in the parent (x, z).
@export var entrance_position := Vector2.ZERO
## Where the player stands in the parent after leaving (x, z).
@export var return_position := Vector2.ZERO
## Text on the entrance circle instead of the name (e.g. "Veien mot Frostheim").
@export var entrance_label := ""
## Doors of houses get a small white-gold circle.
@export var door := false

@export_group("Krav")
## Lowest hero level allowed in (0 = none).
@export var requires_level := 0
## Quest that must be handed in first ("" = none).
@export var requires_quest := ""
## Quest that must at least be accepted (active, ready or done).
@export var requires_quest_started := ""
## Shown when the way is closed (otherwise built from the requirements).
@export var locked_text := ""

@export_group("Inne")
## Size of the place in metres (x, z), centred on the origin.
@export var size := Vector2(14, 12)
## Starting distance of the camera (closer than in Greenvale).
@export var camera_distance := 18.0
## Exit circle and the player's starting point (x, z).
@export var exit_position := Vector2.ZERO
@export var start_position := Vector2.ZERO
## Battle background: "house", "cave" or "forest".
@export var arena := "forest"
## Battle circles. Each: {"id": unique id, "monster": monster id,
## "level": int, "position": Vector2 (x, z)}
@export var encounters: Array = []
## Items lying on the ground. Each: {"id": unique id (saved when taken),
## "item": item id, "count": int, "position": Vector2 (x, z),
## "quest": quest id (optional: only shown while that quest needs it)}
@export var pickups: Array = []
## Villagers. Each: {"id", "name", "look", "position": Vector2, "rot": degrees,
## "first": [lines], "lines": [lines], "shop": shop id, "xp": int}
@export var npcs: Array = []
## Chests. Each: {"id", "tier" ("vanlig", "sjelden", "magisk", "skjult",
## "dungeon", "boss"), "position": Vector2, "rot": degrees,
## "boss": encounter id (boss chests appear once that boss is beaten),
## "requires_flag": flag (optional)}
@export var chests: Array = []
## Signposts. Each: {"text", "position": Vector2, "rot": degrees}
@export var signs: Array = []
## Hidden passages (dungeons): {"id", "position": Vector2, "size": Vector2,
## "rot": degrees}. A cracked wall that opens when inspected.
@export var secrets: Array = []
## Free-form layout data for the builder of the theme.
@export var layout: Dictionary = {}
