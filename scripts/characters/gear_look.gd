extends RefCounted
## The hero's appearance with the worn gear: a copy of the class look whose
## colours follow the equipped items (armour colours the body, a good
## weapon tints the metal trim in its rarity colour). Pass the result to
## character_model.gd apply_class().

const ItemData := preload("res://scripts/data/item_data.gd")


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
	return look


## Changes whenever the look would change (to skip needless rebuilds).
static func key_for(character: RefCounted) -> String:
	var eq: RefCounted = character.equipment
	return "%s|%s|%s|%s|%s" % [character.class_id, eq.slots["brystpanser"], eq.slots["bukser"], eq.slots["vapen"], eq.slots["hjelm"]]
