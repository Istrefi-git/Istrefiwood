extends Resource
## Monsters placed in an area, each with a fixed level. Monster levels belong
## to the area and do not change with the player's level.
## Each entry: {"id": unique spawn id, "monster": monster id, "level": int,
##              "position": Vector2 (x, z)}

@export var area_name := ""
@export var spawns: Array = []
