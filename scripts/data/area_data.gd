extends Resource
## A place behind an entrance circle in Greenvale (a house or a dungeon) and
## the battle circles inside it. Monster levels are fixed per circle: they
## belong to the place, not to the player's level.

enum Kind { HOUSE, CAVE, GROVE }

@export var id := ""
@export var display_name := ""
## Shown under the name when entering.
@export var subtitle := ""
@export var kind: Kind = Kind.HOUSE

@export_group("Greenvale")
## Centre of the entrance circle in Greenvale (x, z).
@export var entrance_position := Vector2.ZERO
## Where the player stands in Greenvale after leaving (x, z).
@export var return_position := Vector2.ZERO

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
