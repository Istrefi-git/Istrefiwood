extends "res://scripts/characters/character_model.gd"
## Look of the villagers. Uses the same human model as the heroes; npc.gd
## picks the preset with apply_preset() (its exported `look`).
##   maren  - Elder Maren: robe, white hair, glowing staff
##   vakt   - the village guard: plate armour, great helm, sword and shield
##   jeger  - the hunter: leather and hood, bow
##   smed   - the smith: sturdy, bare-headed, a great blade on his back
##   bonde  - a villager: simple dress and a walking staff

const CharacterClassScript := preload("res://scripts/data/character_class.gd")

const PRESETS := {
	"maren": {"armor": 1, "headgear": 4, "weapon": 1, "cape": false, "bulk": 0.92,
		"primary": "3b4fa0", "secondary": "2c3b7a", "accent": "e0b04a", "skin": "e6b493", "hair": "ece8e2", "aura": "7dffb2"},
	"vakt": {"armor": 3, "headgear": 3, "weapon": 3, "cape": true, "bulk": 1.08,
		"primary": "aeb7c2", "secondary": "2f4f8a", "accent": "e0b04a", "cape_color": "2f5fa8", "skin": "d9a07a", "hair": "4a3020", "aura": "9fc8ff"},
	"jeger": {"armor": 2, "headgear": 2, "weapon": 2, "cape": true, "bulk": 0.96,
		"primary": "4f6a3a", "secondary": "6b4a2a", "accent": "c9a35a", "cape_color": "3a5a2a", "skin": "f0c8a0", "hair": "c0602a", "aura": "b5ff7a"},
	"smed": {"armor": 2, "headgear": 4, "weapon": 0, "cape": false, "bulk": 1.18,
		"primary": "5a4030", "secondary": "3a2a20", "accent": "b07a3a", "skin": "c8885a", "hair": "2a1a10", "aura": "ffb060"},
	"bonde": {"armor": 1, "headgear": 4, "weapon": 1, "cape": false, "bulk": 0.9,
		"primary": "b5506a", "secondary": "7a3048", "accent": "e8d0a0", "skin": "f2c29b", "hair": "d8a040", "aura": "ffd0e0"},
}


func apply_preset(preset: String) -> void:
	var p: Dictionary = PRESETS.get(preset, PRESETS["maren"])
	var look: Resource = CharacterClassScript.new()
	look.armor = int(p["armor"])
	look.headgear = int(p["headgear"])
	look.weapon = int(p["weapon"])
	look.has_cape = bool(p["cape"])
	look.bulk = float(p["bulk"])
	look.primary_color = Color(p["primary"])
	look.secondary_color = Color(p["secondary"])
	look.accent_color = Color(p["accent"])
	look.cape_color = Color(p.get("cape_color", "c0392b"))
	look.skin_color = Color(p["skin"])
	look.hair_color = Color(p["hair"])
	look.aura_color = Color(p["aura"])
	apply_class(look)
	scale = Vector3.ONE * 1.2 # same world scale as the player
