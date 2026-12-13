extends "res://scripts/ui/modal_panel.gd"
## The inventory and character profile in one window:
##   left:  the nine equipment slots and the hero's stats (base + gear)
##   right: the bag as a grid of icons, with category filters
## Tapping an item opens its info card with Utstyr / Ta av / Bruk / Kast
## and a comparison with what is worn in the same slot.
## Phase 10: "Sorter" tidies the bag, the grid scrolls, and in towns the
## "Lager" view shows the storage next to the bag (tap to move items).

const ItemIcon := preload("res://scripts/ui/item_icon.gd")
const Currency := preload("res://scripts/data/currency.gd")
const CharacterModel := preload("res://scripts/characters/character_model.gd")
const GearLook := preload("res://scripts/characters/gear_look.gd")
const ItemText := preload("res://scripts/ui/item_text.gd")
const ItemData := preload("res://scripts/data/item_data.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const Equipment := preload("res://scripts/core/equipment.gd")

## Faint outline in each empty equipment slot.
const SLOT_ICONS := {"vapen": "sword", "skjold": "shield", "hjelm": "helm", "brystpanser": "chest",
	"bukser": "legs", "stovler": "boots", "hansker": "gloves", "tilbehor": "amulet", "ring": "ring"}
const CELL := 62.0
const SLOT_CELL := 52.0
const COLUMNS := 6
## Filter id -> [title, categories shown].
const FILTERS := [
	["alle", "Alle", []],
	["utstyr", "Utstyr", ["vapen", "skjold", "hjelm", "brystpanser", "bukser", "stovler", "hansker", "tilbehor", "ring"]],
	["drikker", "Drikker", ["helsedrikk", "manadrikk", "eliksir"]],
	["materialer", "Materialer", ["materiale", "oppskrift", "oppgradering"]],
	["oppdrag", "Oppdrag", ["oppdrag"]],
]

## Slots left and right of the hero preview.
const LEFT_SLOTS := ["hjelm", "tilbehor", "brystpanser", "bukser", "stovler"]
const RIGHT_SLOTS := ["vapen", "skjold", "hansker", "ring"]
const PREVIEW_SIZE := Vector2(150, 290)

var _preview_pivot: Node3D
var _preview_model: Node3D
var _drag_spin := 0.0
var _filter := "alle"
var _popup: PanelContainer
var _discard_armed := false
var _message: Label
## Phase 10: "sekk" (the normal view) or "lager" (storage next to the bag).
var _view := "sekk"
## Rows of the bag grid shown before it scrolls.
const VISIBLE_ROWS := 5


func _ready() -> void:
	super._ready()
	GameState.inventory_changed.connect(_on_inventory_changed)
	_build()


func _character() -> RefCounted:
	return GameState.character


func _on_inventory_changed() -> void:
	if not _closing:
		_build()


func _build() -> void:
	_close_popup()
	_clear(_box)
	var c := _character()
	var cls: Resource = c.get_class_data()
	var in_town: bool = GameState.has_method("in_town") and GameState.in_town()
	if not in_town:
		_view = "sekk"
	var header := _header("Lager" if _view == "lager" else "Inventar")
	var gold := UIStyle.make_label(Currency.purse_text(c), 20, UIStyle.GOLD, 4)
	gold.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(gold)
	if in_town:
		var stash_button := UIStyle.make_button("Utstyr" if _view == "lager" else "Lager", false, 16, Vector2(110, 40))
		stash_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stash_button.pressed.connect(func() -> void:
			_view = "sekk" if _view == "lager" else "lager"
			_build())
		header.add_child(stash_button)
	_close_button(header)
	_box.add_child(header)

	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 22)
	_box.add_child(content)

	# --- Left: profile and equipment (or the storage) ---
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	content.add_child(left)
	if _view == "lager":
		_build_stash(left, c)
	else:
		_label(left, "%s  -  %s, nivå %d" % [c.character_name, cls.display_name, c.level], 17, cls.aura_color.lightened(0.3))
		_build_paperdoll(left, c)
		_build_stats(left, c)

	# --- Right: the bag ---
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	content.add_child(right)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	right.add_child(tabs)
	for f: Array in FILTERS:
		var id: String = f[0]
		var tab := UIStyle.make_button(f[1], id == _filter, 14, Vector2(0, 34))
		tab.custom_minimum_size.x = 70
		tab.pressed.connect(func() -> void:
			_filter = id
			_build())
		tabs.add_child(tab)
	var sort := UIStyle.make_button("Sorter", false, 14, Vector2(0, 34))
	sort.custom_minimum_size.x = 70
	sort.pressed.connect(func() -> void:
		c.inventory.sort()
		GameState.save_game()
		_build()
		_flash("Sekken er sortert."))
	tabs.add_child(sort)
	var grid := _scroll_grid(right)
	var shown := 0
	var categories: Array = _filter_categories()
	for i in c.inventory.entries.size():
		var item: RefCounted = c.inventory.item_at(i)
		if item == null or (not categories.is_empty() and not item.category in categories):
			continue
		var index: int = i
		var on_press := func() -> void: _show_bag_info(index)
		if _view == "lager":
			on_press = func() -> void: _move(c.inventory, index, c.stash, "lageret")
		var button := _icon_button(item, int(c.inventory.entries[i]["count"]), CELL, on_press)
		if item.is_equipment():
			var icon: Control = button.get_child(0)
			if not item.classes.is_empty() and not c.class_id in item.classes:
				icon.set("dimmed", true)
				icon.set("block_text", "X")
			elif c.level < item.level_required:
				icon.set("dimmed", true)
				icon.set("block_text", "Nv %d" % item.level_required)
		grid.add_child(button)
		shown += 1
	# Empty cells fill the grid up to the bag's size (one extra row when filtered).
	var cells: int = c.inventory.capacity if _filter == "alle" else maxi(COLUMNS, ceili(shown / float(COLUMNS)) * COLUMNS)
	for k in maxi(0, cells - shown):
		var empty := ItemIcon.new()
		empty.custom_minimum_size = Vector2(CELL, CELL)
		grid.add_child(empty)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	right.add_child(footer)
	_label(footer, "%d / %d plasser brukt" % [c.inventory.used_slots(), c.inventory.capacity], 14,
		Color("ff8a7a") if c.inventory.is_full() else Color(1, 1, 1, 0.7))
	if not c.pending_rewards.is_empty():
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		footer.add_child(spacer)
		var collect := UIStyle.make_button("Hent belønninger (%d)" % c.pending_count(), true, 14, Vector2(0, 32))
		collect.pressed.connect(_collect_pending)
		footer.add_child(collect)
	_message = _label(_box, "Trykk på en ting for å flytte den. Lageret er det samme i alle byer." if _view == "lager" else "",
		15, Color("ffcf6a"))
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_refit()


## The hero in the middle with the nine slots on both sides, so you see what
## you are wearing (the model uses exactly the same look as in the world).
func _build_paperdoll(parent: Control, c: RefCounted) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(row)
	row.add_child(_slot_column(LEFT_SLOTS, c))
	row.add_child(_make_preview(c))
	row.add_child(_slot_column(RIGHT_SLOTS, c))


func _slot_column(slot_ids: Array, c: RefCounted) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	for slot: String in slot_ids:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		var item: RefCounted = c.equipment.item_in(slot)
		var button := _icon_button(item, 1, SLOT_CELL, func() -> void: _show_slot_info(slot))
		var icon: Control = button.get_child(0)
		icon.set("empty_icon", SLOT_ICONS[slot])
		cell.add_child(button)
		var name_label := UIStyle.make_label(ItemData.SLOT_NAMES[slot], 11, Color(1, 1, 1, 0.6), 2)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.custom_minimum_size = Vector2(SLOT_CELL, 0)
		cell.add_child(name_label)
		col.add_child(cell)
	return col


## A small 3D view of the hero with the worn gear, turning slowly (drag to turn).
func _make_preview(c: RefCounted) -> Control:
	var frame := PanelContainer.new()
	var style := UIStyle.panel(Color(0.05, 0.04, 0.05, 0.9), UIStyle.GOLD_DARK, 12, 1)
	style.content_margin_left = 2
	style.content_margin_right = 2
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	frame.add_theme_stylebox_override("panel", style)
	var container := SubViewportContainer.new()
	container.custom_minimum_size = PREVIEW_SIZE
	container.stretch = true
	frame.add_child(container)
	var vp := SubViewport.new()
	vp.size = Vector2i(PREVIEW_SIZE)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	container.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.14, 0.19)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8c8d8")
	e.ambient_light_energy = 0.9
	env.environment = e
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_energy = 1.1
	vp.add_child(sun)
	var rim := OmniLight3D.new()
	rim.position = Vector3(1.2, 1.8, -1.5)
	rim.light_color = c.get_class_data().aura_color
	rim.light_energy = 1.2
	rim.omni_range = 6.0
	vp.add_child(rim)
	_preview_pivot = Node3D.new()
	vp.add_child(_preview_pivot)
	_preview_model = Node3D.new()
	_preview_model.set_script(CharacterModel)
	_preview_pivot.add_child(_preview_model)
	_preview_model.call("apply_class", GearLook.look_for(c), true)
	_preview_pivot.rotation_degrees.y = 25.0
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 1.15, 4.5)
	vp.add_child(cam)
	cam.look_at(Vector3(0, 1.02, 0), Vector3.UP)
	container.gui_input.connect(_on_preview_input)
	return frame


func _on_preview_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and is_instance_valid(_preview_pivot):
		_preview_pivot.rotation.y += event.relative.x * 0.012
		_drag_spin = event.relative.x * 0.012 * 30.0


func _process(delta: float) -> void:
	if is_instance_valid(_preview_pivot):
		_preview_pivot.rotation.y += (0.5 + _drag_spin) * delta
		_drag_spin = lerpf(_drag_spin, 0.0, 1.0 - exp(-4.0 * delta))
	if is_instance_valid(_preview_model):
		_preview_model.call("animate", delta, 0.0)


## A bag grid inside a scroll box that shows VISIBLE_ROWS rows at a time.
func _scroll_grid(parent: Control) -> GridContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(COLUMNS * (CELL + 6.0) + 10.0, VISIBLE_ROWS * (CELL + 6.0))
	parent.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	return grid


## Phase 10: the town storage, on the left in the "Lager" view.
func _build_stash(parent: Control, c: RefCounted) -> void:
	# One row (title + sort) so the storage is as tall as the bag beside it.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var title := _label(row, "Lageret  %d / %d" % [c.stash.used_slots(), c.stash.capacity], 17, UIStyle.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sort := UIStyle.make_button("Sorter", false, 14, Vector2(70, 34))
	sort.pressed.connect(func() -> void:
		c.stash.sort()
		GameState.save_game()
		_build())
	row.add_child(sort)
	var grid := _scroll_grid(parent)
	for i in c.stash.entries.size():
		var item: RefCounted = c.stash.item_at(i)
		if item == null:
			continue
		var index: int = i
		grid.add_child(_icon_button(item, int(c.stash.entries[i]["count"]), CELL,
			func() -> void: _move(c.stash, index, c.inventory, "sekken")))
	for k in maxi(0, c.stash.capacity - c.stash.entries.size()):
		var empty := ItemIcon.new()
		empty.custom_minimum_size = Vector2(CELL, CELL)
		grid.add_child(empty)


func _move(from: RefCounted, index: int, to: RefCounted, to_name: String) -> void:
	var item: RefCounted = from.item_at(index)
	if item == null:
		return
	if item.is_quest_item() and to_name == "lageret":
		_flash("Oppdragsgjenstander må bli i sekken.")
		return
	var moved: int = from.move_to(index, to)
	if moved <= 0:
		_flash("Det er ikke plass i %s." % to_name)
		return
	GameState.save_game()
	GameState.inventory_changed.emit()  # rebuilds the window
	_flash("%s flyttet til %s." % [item.display_name, to_name])


func _filter_categories() -> Array:
	for f: Array in FILTERS:
		if f[0] == _filter:
			return f[2]
	return []


func _build_stats(parent: Control, c: RefCounted) -> void:
	var box := PanelContainer.new()
	var style := UIStyle.panel(Color(0.06, 0.045, 0.035, 0.85), UIStyle.GOLD_DARK, 10, 1)
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	box.add_theme_stylebox_override("panel", style)
	parent.add_child(box)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 0)
	box.add_child(grid)
	var total: Dictionary = c.get_total_stats()
	var base: Dictionary = c.get_base_stats()
	for key: String in ItemData.STAT_KEYS:
		var name_label := UIStyle.make_label(ItemData.STAT_NAMES[key], 15, UIStyle.PARCHMENT, 3)
		name_label.custom_minimum_size = Vector2(100, 0)
		grid.add_child(name_label)
		var value_text := str(total[key])
		if key == "max_health":
			value_text = "%d / %d" % [c.health, total[key]]
		elif key == "max_mana":
			value_text = "%d / %d" % [c.mana, total[key]]
		var value := UIStyle.make_label(value_text, 15, Color.WHITE, 3)
		value.custom_minimum_size = Vector2(90, 0)
		grid.add_child(value)
		var bonus := int(total[key]) - int(base[key])
		var bonus_label := UIStyle.make_label("(+%d utstyr)" % bonus if bonus > 0 else "", 13, Color("7dffb2"), 3)
		bonus_label.custom_minimum_size = Vector2(96, 0)
		grid.add_child(bonus_label)
	var potions := UIStyle.make_label("Helsedrikker: %d   Manadrikker: %d" % [c.count_category("helsedrikk"),
		c.count_category("manadrikk")], 13, Color(1, 1, 1, 0.7), 3)
	parent.add_child(potions)
	var elixirs: Array[String] = c.buff_texts()
	if not elixirs.is_empty():
		var el := UIStyle.make_label("Eliksirer: " + ", ".join(elixirs), 13, Color("ffb070"), 3)
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		el.custom_minimum_size = Vector2(300, 0)
		parent.add_child(el)
	# Gear effects and set bonuses in one short line.
	var fx: Array[String] = ItemData.effect_texts(c.get_effects())
	if not fx.is_empty():
		var fx_label := UIStyle.make_label("Effekter: " + ", ".join(fx), 13, ItemText.EFFECT_COLOR, 3)
		fx_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fx_label.custom_minimum_size = Vector2(300, 0)
		parent.add_child(fx_label)


## A tappable icon cell.
func _icon_button(item: RefCounted, count: int, cell: float, on_press: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(cell, cell)
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	var empty := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, empty)
	var icon := ItemIcon.new()
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.set_item(item, count)
	button.add_child(icon)
	button.mouse_entered.connect(func() -> void: icon.modulate = Color(1.15, 1.15, 1.15))
	button.mouse_exited.connect(func() -> void: icon.modulate = Color.WHITE)
	button.pressed.connect(on_press)
	return button


func _collect_pending() -> void:
	var got: Array = GameState.collect_pending_rewards()
	if got.is_empty():
		_flash("Inventaret er fortsatt fullt. Kast eller bruk noe først.")
	else:
		_flash("Hentet %d gjenstand(er)." % got.reduce(func(acc: int, p: Array) -> int: return acc + int(p[1]), 0))


func _flash(text: String) -> void:
	if is_instance_valid(_message):
		_message.text = text


# -----------------------------------------------------------------------------
# Info card
# -----------------------------------------------------------------------------

func _show_bag_info(index: int) -> void:
	var c := _character()
	var item: RefCounted = c.inventory.item_at(index)
	if item == null:
		return
	_discard_armed = false
	var count := int(c.inventory.entries[index]["count"])
	var card := _info_card(item, count, false)
	var buttons: HBoxContainer = card.get_meta("buttons")
	var info: VBoxContainer = card.get_meta("info")
	if item.is_equipment():
		var worn: RefCounted = c.equipment.item_in(item.category)
		_compare_section(info, item, worn)
		var reason: String = c.equip_block_reason(index)
		var equip := UIStyle.make_button("Utstyr", true, 18, Vector2(130, 46))
		if reason != "":
			equip.disabled = true
			_label(info, reason, 15, Color("ff8a7a"), 380)
		equip.pressed.connect(func() -> void:
			var r := GameState.equip_item(index)
			if r != "":
				_flash(r)
			else:
				_flash("Du tok på deg %s." % item.display_name))
		buttons.add_child(equip)
	elif item.is_consumable():
		var verb := "Les" if item.use_effect == "recipe" else "Bruk"
		var use := UIStyle.make_button(verb, true, 18, Vector2(130, 46))
		use.pressed.connect(func() -> void:
			var result := GameState.use_item(index)
			_flash(result["text"])
			if not result["ok"]:
				_close_popup())
		buttons.add_child(use)
	if item.is_quest_item():
		_label(info, "Oppdragsgjenstand - kan ikke kastes eller selges.", 14, Color("ffd166"), 380)
	else:
		var discard := UIStyle.make_button("Kast" if count == 1 else "Kast alle (%d)" % count, false, 16, Vector2(120, 46))
		discard.pressed.connect(func() -> void:
			if not _discard_armed:
				_discard_armed = true
				discard.text = "Trykk igjen for å kaste"
				return
			var r := GameState.discard_item(index, count)
			_flash(r if r != "" else "Kastet %s." % item.display_name))
		buttons.add_child(discard)
	_add_close(buttons)
	_open_popup(card)


func _show_slot_info(slot: String) -> void:
	var c := _character()
	var item: RefCounted = c.equipment.item_in(slot)
	if item == null:
		_flash("Ingenting i plassen %s. Trykk på utstyr i inventaret for å ta det på." % ItemData.SLOT_NAMES[slot].to_lower())
		return
	var card := _info_card(item, 1, true)
	var buttons: HBoxContainer = card.get_meta("buttons")
	var unequip := UIStyle.make_button("Ta av", true, 18, Vector2(130, 46))
	unequip.pressed.connect(func() -> void:
		var r := GameState.unequip_item(slot)
		_flash(r if r != "" else "Du tok av %s." % item.display_name))
	buttons.add_child(unequip)
	_add_close(buttons)
	_open_popup(card)


func _add_close(buttons: HBoxContainer) -> void:
	var close_btn := UIStyle.make_button("Lukk", false, 16, Vector2(100, 46))
	close_btn.pressed.connect(_close_popup)
	buttons.add_child(close_btn)


## The card: icon, name in rarity colour, type, requirements, description
## and bonuses. Meta "info" = the text column, "buttons" = the button row.
func _info_card(item: RefCounted, count: int, worn: bool) -> PanelContainer:
	var card := PanelContainer.new()
	var style := UIStyle.panel(Color(0.08, 0.06, 0.05, 0.98), item.rarity_color(), 14, 3)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	card.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	col.add_child(top)
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(76, 76)
	icon.set_item(item, count)
	icon.equipped = worn
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(icon)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 3)
	top.add_child(info)
	_label(info, item.display_name + ("  (på)" if worn else ""), 22, item.rarity_color().lightened(0.15))
	_label(info, ItemText.type_line(item), 14, item.rarity_color())
	var req: String = ItemText.requirement_line(item)
	if req != "":
		var c := _character()
		var ok: bool = Equipment.block_reason(item, c.class_id, c.level) == ""
		_label(info, req, 14, Color(1, 1, 1, 0.75) if ok else Color("ff8a7a"))
	_label(info, item.description, 15, Color(1, 1, 1, 0.85), 380)
	if item.is_consumable():
		_label(info, item.use_text(), 15, Color("9fd0ff"))
	elif item.is_equipment() and worn:
		for line: Array in ItemText.compare_lines(item, null):
			_label(info, line[0], 15, line[1])
	if item.is_equipment():
		for line: Array in ItemText.effect_lines(item) + ItemText.set_lines(item, _character().equipment):
			_label(info, line[0], 14, line[1], 380)
	elif not item.is_equipment():
		_label(info, ("Pris: %d gullmynt" % item.gold_price) if item.gold_price > 0 else ("Verdi: %d sølv" % item.value if item.value > 0 else ""), 13, Color(1, 1, 1, 0.55))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 10)
	col.add_child(buttons)
	card.set_meta("info", info)
	card.set_meta("buttons", buttons)
	return card


func _compare_section(info: VBoxContainer, item: RefCounted, worn: RefCounted) -> void:
	if worn == null:
		_label(info, "Ingenting på i denne plassen nå:", 13, Color(1, 1, 1, 0.6))
	else:
		_label(info, "Sammenlignet med %s:" % worn.display_name, 13, Color(1, 1, 1, 0.6), 380)
	for line: Array in ItemText.compare_lines(item, worn if worn != null else null):
		_label(info, line[0], 15, line[1])


func _open_popup(card: PanelContainer) -> void:
	_close_popup()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_close_popup())
	_overlay.add_child(shade)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.modulate.a = 0.0
	shade.add_child(card)
	_popup = card
	_fit_popup(card)


func _fit_popup(card: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(card):
		return
	card.reset_size()
	await get_tree().process_frame
	if not is_instance_valid(card):
		return
	var avail := get_viewport().get_visible_rect().size - Vector2(16, 16)
	var fit := minf(1.0, minf(avail.x / card.size.x, avail.y / card.size.y))
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2.ONE * fit
	card.modulate.a = 1.0


func _close_popup() -> void:
	if is_instance_valid(_popup):
		var shade := _popup.get_parent()
		shade.queue_free()
	_popup = null


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo() \
			and (event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_I):
		if is_instance_valid(_popup):
			_close_popup()
		else:
			close()
		get_viewport().set_input_as_handled()
