extends RefCounted
## The hero's bag: a list of slots, each holding one item id and a count.
## Potions, materials and quest items stack (up to the item's max_stack);
## gear always takes one slot per piece. Owned and saved by character_data.gd.

const ItemRegistry := preload("res://scripts/data/item_registry.gd")

## Phase 10: 30 -> 40 slots; bag upgrades add more (character_data.gd).
const DEFAULT_CAPACITY := 40
## Order of categories when sorting (phase 10).
const SORT_ORDER := ["vapen", "skjold", "hjelm", "brystpanser", "bukser", "stovler", "hansker", "tilbehor", "ring",
	"helsedrikk", "manadrikk", "eliksir", "oppgradering", "oppskrift", "materiale", "oppdrag"]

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


## Phase 10: tidies the bag: stacks are merged, then everything is ordered
## by kind (gear first), rarity (best first), level (highest first), name.
func sort() -> void:
	var counts := {}
	var order: Array = []
	for e: Dictionary in entries:
		var id := str(e["id"])
		if not counts.has(id):
			order.append(id)
		counts[id] = int(counts.get(id, 0)) + int(e["count"])
	order.sort_custom(_sort_before)
	entries = []
	for id: String in order:
		add(id, int(counts[id]))


static func _sort_key(id: String) -> Array:
	var item: RefCounted = ItemRegistry.find(id)
	if item == null:
		return [99, 0, 0, id]
	var cat := SORT_ORDER.find(item.category)
	return [cat if cat >= 0 else 98, -int(item.rarity), -int(item.level_required), str(item.display_name)]


static func _sort_before(a: String, b: String) -> bool:
	var ka := _sort_key(a)
	var kb := _sort_key(b)
	for i in ka.size():
		if ka[i] != kb[i]:
			return ka[i] < kb[i]
	return a < b


## Moves the whole stack in slot `index` into `other` (as much as fits).
## Returns how many moved.
func move_to(index: int, other: RefCounted) -> int:
	if index < 0 or index >= entries.size():
		return 0
	var id := str(entries[index]["id"])
	var moved: int = other.add(id, int(entries[index]["count"]))
	remove_at(index, moved)
	return moved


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
