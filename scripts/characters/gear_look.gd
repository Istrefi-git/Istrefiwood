extends RefCounted
## The hero's appearance with the worn gear: a copy of the class look whose
## colours follow the equipped items, plus a "gear" description per slot
## that character_model.gd / gear_model.gd turn into real helmets, armour,
## boots, gloves, shields, jewellery and weapons. Pass the result to
## character_model.gd apply_class().

const ItemData := preload("res://scripts/data/item_data.gd")
const GearDesigns := preload("res://scripts/characters/gear_designs.gd")

const SLOTS := ["hjelm", "brystpanser", "bukser", "stovler", "hansker", "skjold", "tilbehor", "ring", "vapen"]


static func look_for(character: RefCounted) -> Resource:
	var cls: Resource = character.get_class_data()
	var look: Resource = cls.duplicate()
	var eq: RefCounted = character.equipment
	var chest: RefCounted = eq.item_in("brystpanser")
	if chest != null:
		look.primary_color = cls.primary_color.lerp(chest.color, 0.65)
	var legs: RefCounted = eq.item_in("bukser")
	if legs != null:
		look.secondary_color = cls.secondary_color.lerp(legs.color, 0.6)
	var weapon: RefCounted = eq.item_in("vapen")
	if weapon != null and weapon.rarity >= ItemData.Rarity.UNCOMMON:
		look.accent_color = cls.accent_color.lerp(weapon.rarity_color(), 0.6)
	var helm: RefCounted = eq.item_in("hjelm")
	if helm != null:
		look.cape_color = cls.cape_color.lerp(helm.color, 0.35)
	var gear := {}
	for slot: String in SLOTS:
		var item: RefCounted = eq.item_in(slot)
		if item != null:
			gear[slot] = _entry(item)
	# The model has one accessory: the amulet, or the ring when none is worn.
	if gear.has("ring"):
		if not gear.has("tilbehor"):
			gear["tilbehor"] = gear["ring"]
		gear.erase("ring")
	look.set_meta("gear", gear)
	return look


## What the model needs to know about one worn item.
static func _entry(item: RefCounted) -> Dictionary:
	var lvl: int = item.level_required
	var tier := 0 if lvl <= 15 else (1 if lvl <= 30 else 2)
	# Colours: the item's own colour, toned down so bright tiers do not look
	# like neon; trim is brass for plain items and the rarity colour (blue,
	# purple, orange, red) for the better ones.
	var col: Color = item.color.lerp(Color(0.78, 0.8, 0.85), 0.25).lightened(0.06)
	var trim := Color("c2a45c")
	if item.rarity >= ItemData.Rarity.RARE:
		trim = item.rarity_color().lightened(0.1)
	return {"id": item.id, "col": col, "trim": trim, "tier": tier, "icon": item.icon,
		"design": GearDesigns.design_for(item), "level": lvl, "upgrade": int(item.upgrade),
		"rarity": item.rarity, "glow": item.rarity >= ItemData.Rarity.EPIC or int(item.upgrade) >= 7,
		"frost": item.effects.has("frost")}


## Changes whenever the look would change (to skip needless rebuilds).
static func key_for(character: RefCounted) -> String:
	var eq: RefCounted = character.equipment
	var parts: Array[String] = [character.class_id]
	for slot: String in SLOTS:
		parts.append(str(eq.slots.get(slot, "")))
	return "|".join(parts)
