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
	# --- Frostheim (phase 6) ---
	"jarl": {"armor": 3, "headgear": 0, "weapon": 3, "cape": true, "bulk": 1.12,
		"primary": "c9ced6", "secondary": "2f4a7a", "accent": "e3b448", "cape_color": "1f3f78", "skin": "e8b898", "hair": "c88a40", "aura": "ffe08a"},
	"nordvakt": {"armor": 0, "headgear": 0, "weapon": 3, "cape": true, "bulk": 1.1,
		"primary": "8d939c", "secondary": "6b4a30", "accent": "c9a35a", "cape_color": "8a2f2f", "skin": "e0aa86", "hair": "6a4a2a", "aura": "ffb0a0"},
	"alkymist": {"armor": 1, "headgear": 2, "weapon": 1, "cape": false, "bulk": 0.92,
		"primary": "3f7a5a", "secondary": "2a4a3a", "accent": "d8c070", "skin": "f0caa8", "hair": "e8e2d6", "aura": "8dffa0"},
	"vert": {"armor": 2, "headgear": 4, "weapon": 1, "cape": false, "bulk": 1.2,
		"primary": "8a5a3a", "secondary": "e8dcc0", "accent": "b08a50", "skin": "e2a882", "hair": "b8642a", "aura": "ffd080"},
	"brage": {"armor": 2, "headgear": 4, "weapon": 0, "cape": false, "bulk": 1.22,
		"primary": "4a3a30", "secondary": "2a201a", "accent": "8a9098", "skin": "c88a62", "hair": "d8d0c4", "aura": "ff9a50"},
	"kjopmann": {"armor": 2, "headgear": 2, "weapon": 3, "cape": true, "bulk": 1.0,
		"primary": "5a6a8a", "secondary": "3a2a20", "accent": "d9a943", "cape_color": "4a5a7a", "skin": "eab894", "hair": "2a2018", "aura": "c0d8ff"},
	"rustningsmaker": {"armor": 3, "headgear": 4, "weapon": 3, "cape": false, "bulk": 1.08,
		"primary": "b8c0ca", "secondary": "5a3a24", "accent": "c9a24a", "skin": "f0c4a0", "hair": "a83a2a", "aura": "ffd0a0"},
	"laerd": {"armor": 1, "headgear": 1, "weapon": 1, "cape": false, "bulk": 0.9,
		"primary": "6a3a7a", "secondary": "3a2048", "accent": "d9a943", "skin": "e8c0a0", "hair": "a0a0a8", "aura": "c8a0ff"},
	"gruvearbeider": {"armor": 2, "headgear": 4, "weapon": 4, "cape": false, "bulk": 1.1,
		"primary": "6a5a48", "secondary": "3a3028", "accent": "e0b04a", "skin": "d09a74", "hair": "3a2a1a", "aura": "ffd27a"},
	"ylva": {"armor": 2, "headgear": 2, "weapon": 2, "cape": true, "bulk": 0.96,
		"primary": "d8dde4", "secondary": "6b5a4a", "accent": "9fb8d0", "cape_color": "e8ecf2", "skin": "f2d0b4", "hair": "f0e8d8", "aura": "c8ecff"},
	# --- Phase 8: the tutorial guide, an experienced adventurer ---
	"veileder": {"armor": 2, "headgear": 2, "weapon": 3, "cape": true, "bulk": 1.02,
		"primary": "6a5440", "secondary": "3a4a5a", "accent": "d9a943", "cape_color": "7a2f2a", "skin": "d8a080", "hair": "8a6a4a", "aura": "ffe0a0"},
	"bybo": {"armor": 1, "headgear": 2, "weapon": 1, "cape": false, "bulk": 0.94,
		"primary": "7a4a5a", "secondary": "4a2a38", "accent": "d8c8a0", "skin": "f2c8a8", "hair": "c89848", "aura": "ffd0e0"},
}


func apply_preset(preset: String) -> void:
	apply_look(PRESETS.get(preset, PRESETS["maren"]))
	scale = Vector3.ONE * 1.2 # same world scale as the player


## Builds the model from a preset-style dictionary (also used for the
## human monsters of phase 6, see creature_model.gd).
func apply_look(p: Dictionary, combat: bool = false) -> void:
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
	apply_class(look, combat)
