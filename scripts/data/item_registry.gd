extends RefCounted
## Looks up items by id. Items are defined in item_catalog.gd and built
## into item_data.gd objects once, on first use.

const ItemCatalog := preload("res://scripts/data/item_catalog.gd")
const ItemData := preload("res://scripts/data/item_data.gd")
const GearCatalog := preload("res://scripts/data/gear_catalog.gd")
const CraftCatalog := preload("res://scripts/data/craft_catalog.gd")
const UpgradeRules := preload("res://scripts/data/upgrade_rules.gd")

static var _items: Dictionary = {}
## Upgraded pieces ("<id>+N", upgrade_rules.gd), built when first asked for.
static var _upgraded: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _items.is_empty():
		return
	for id: String in ItemCatalog.ITEMS.keys():
		_items[id] = ItemData.from_dict(id, ItemCatalog.ITEMS[id])
	var gear := GearCatalog.items()
	for id: String in gear:
		if not _items.has(id):
			_items[id] = ItemData.from_dict(id, gear[id])
	var crafted := CraftCatalog.items()
	for id: String in crafted:
		if not _items.has(id):
			_items[id] = ItemData.from_dict(id, crafted[id])


## The item with this id, or null.
static func find(item_id: String) -> RefCounted:
	_ensure_loaded()
	var item: RefCounted = _items.get(item_id)
	if item != null or not "+" in item_id:
		return item
	return _find_upgraded(item_id)


static func exists(item_id: String) -> bool:
	return find(item_id) != null


## "<plain id>+N" for gear with 1 <= N <= 10, else null.
static func _find_upgraded(item_id: String) -> RefCounted:
	if _upgraded.has(item_id):
		return _upgraded[item_id]
	var parts := UpgradeRules.split_id(item_id)
	var plain: RefCounted = _items.get(str(parts[0]))
	var level := int(parts[1])
	if plain == null or not plain.is_equipment() or level < 1 or level > UpgradeRules.MAX_UPGRADE \
			or UpgradeRules.id_for(plain.id, level) != item_id:
		return null
	var item: RefCounted = UpgradeRules.make(plain, level)
	_upgraded[item_id] = item
	return item


static func get_all() -> Array:
	_ensure_loaded()
	return _items.values()


static func max_stack(item_id: String) -> int:
	var item := find(item_id)
	return item.max_stack if item != null else 1
