extends RefCounted
## Looks up items by id. Items are defined in item_catalog.gd and built
## into item_data.gd objects once, on first use.

const ItemCatalog := preload("res://scripts/data/item_catalog.gd")
const ItemData := preload("res://scripts/data/item_data.gd")
const GearCatalog := preload("res://scripts/data/gear_catalog.gd")

static var _items: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _items.is_empty():
		return
	for id: String in ItemCatalog.ITEMS.keys():
		_items[id] = ItemData.from_dict(id, ItemCatalog.ITEMS[id])
	var gear := GearCatalog.items()
	for id: String in gear:
		if not _items.has(id):
			_items[id] = ItemData.from_dict(id, gear[id])


## The item with this id, or null.
static func find(item_id: String) -> RefCounted:
	_ensure_loaded()
	return _items.get(item_id)


static func exists(item_id: String) -> bool:
	_ensure_loaded()
	return _items.has(item_id)


static func get_all() -> Array:
	_ensure_loaded()
	return _items.values()


static func max_stack(item_id: String) -> int:
	var item := find(item_id)
	return item.max_stack if item != null else 1
