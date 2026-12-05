extends RefCounted
## The hero's bag: a list of slots, each holding one item id and a count.
## Potions, materials and quest items stack (up to the item's max_stack);
## gear always takes one slot per piece. Owned and saved by character_data.gd.

const ItemRegistry := preload("res://scripts/data/item_registry.gd")

const DEFAULT_CAPACITY := 30

var capacity := DEFAULT_CAPACITY
## Each entry: {"id": String, "count": int}. No empty entries.
var entries: Array = []


func count_of(item_id: String) -> int:
	var total := 0
	for e: Dictionary in entries:
		if e["id"] == item_id:
			total += int(e["count"])
	return total


func has(item_id: String, amount: int = 1) -> bool:
	return count_of(item_id) >= amount


func used_slots() -> int:
	return entries.size()


func is_full() -> bool:
	return entries.size() >= capacity


## How many of this item still fit (in existing stacks and free slots).
func space_for(item_id: String) -> int:
	var item: RefCounted = ItemRegistry.find(item_id)
	if item == null:
		return 0
	var stack: int = item.max_stack
	var room := (capacity - entries.size()) * stack
	for e: Dictionary in entries:
		if e["id"] == item_id:
			room += maxi(0, stack - int(e["count"]))
	return room


## Adds up to `amount`. Returns how many were actually added (the rest did
## not fit; the caller decides what happens to them).
func add(item_id: String, amount: int = 1) -> int:
	var item: RefCounted = ItemRegistry.find(item_id)
	if item == null or amount <= 0:
		return 0
	var stack: int = item.max_stack
	var left := amount
	if stack > 1:
		for e: Dictionary in entries:
			if left <= 0:
				break
			if e["id"] == item_id and int(e["count"]) < stack:
				var put := mini(left, stack - int(e["count"]))
				e["count"] = int(e["count"]) + put
				left -= put
	while left > 0 and entries.size() < capacity:
		var put := mini(left, stack)
		entries.append({"id": item_id, "count": put})
		left -= put
	return amount - left


## Removes up to `amount` (newest stacks first). Returns how many were removed.
func remove(item_id: String, amount: int = 1) -> int:
	var left := amount
	for i in range(entries.size() - 1, -1, -1):
		if left <= 0:
			break
		var e: Dictionary = entries[i]
		if e["id"] != item_id:
			continue
		var take := mini(left, int(e["count"]))
		e["count"] = int(e["count"]) - take
		left -= take
		if int(e["count"]) <= 0:
			entries.remove_at(i)
	return amount - left


## Removes from one slot. Returns how many were removed.
func remove_at(index: int, amount: int = 1) -> int:
	if index < 0 or index >= entries.size():
		return 0
	var e: Dictionary = entries[index]
	var take := mini(amount, int(e["count"]))
	e["count"] = int(e["count"]) - take
	if int(e["count"]) <= 0:
		entries.remove_at(index)
	return take


func item_at(index: int) -> RefCounted:
	if index < 0 or index >= entries.size():
		return null
	return ItemRegistry.find(str(entries[index]["id"]))


## Why the item in this slot may not be thrown away ("" = it may).
func discard_block_reason(index: int) -> String:
	var item := item_at(index)
	if item == null:
		return "Ingen gjenstand her."
	if item.is_quest_item():
		return "Oppdragsgjenstander kan ikke kastes."
	return ""


func to_array() -> Array:
	return entries.duplicate(true)


## Restores the bag from a save. Unknown items are dropped and oversized
## stacks are split, so a broken save never creates extra items.
func load_array(data: Variant) -> void:
	entries = []
	if typeof(data) != TYPE_ARRAY:
		return
	for v: Variant in data:
		if typeof(v) != TYPE_DICTIONARY:
			continue
		var id := str(v.get("id", ""))
		var count := int(v.get("count", 1))
		if ItemRegistry.exists(id) and count > 0:
			add(id, count)
