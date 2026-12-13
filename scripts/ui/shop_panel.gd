extends "res://scripts/ui/modal_panel.gd"
## A shop window (shop_catalog.gd): buy gear and potions, sell from the bag,
## and rent a room at the inn. Every trade is saved at once. Smiths add the
## tabs "Smi" (craft_view.gd) and "Oppgrader" (upgrade_view.gd), the
## alchemist "Brygg" (phase 7). Buying asks first; selling legendary and
## mythic items asks twice.
## Open with setup(shop_id, keeper name) right after adding it to the tree.

const ShopCatalog := preload("res://scripts/data/shop_catalog.gd")
const ItemIcon := preload("res://scripts/ui/item_icon.gd")
const ItemText := preload("res://scripts/ui/item_text.gd")
const Currency := preload("res://scripts/data/currency.gd")
const ItemData := preload("res://scripts/data/item_data.gd")
const ItemRegistry := preload("res://scripts/data/item_registry.gd")
const Equipment := preload("res://scripts/core/equipment.gd")
const ConfirmDialog := preload("res://scripts/ui/confirm_dialog.gd")
const CraftView := preload("res://scripts/ui/craft_view.gd")
const UpgradeView := preload("res://scripts/ui/upgrade_view.gd")

const ROW_ICON := 52.0

var _shop_id := ""
var _keeper := ""
var _tab := "kjop"
var _only_mine := true
var _gold_label: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _message: Label
var _tab_buttons := {}
var _mine_button: Button


func setup(shop_id: String, keeper: String) -> void:
	_shop_id = shop_id
	_keeper = keeper
	_build()
	GameState.note_tutorial("shop")


func _character() -> RefCounted:
	return GameState.character


func _build() -> void:
	_clear(_box)
	var shop := ShopCatalog.info(_shop_id)
	var head := _header(str(shop.get("title", "Butikk")))
	_gold_label = UIStyle.make_label("", 20, Color("ffd76a"), 4)
	head.add_child(_gold_label)
	_close_button(head)
	_box.add_child(head)
	_label(_box, "%s: «%s»" % [_keeper, str(shop.get("greeting", ""))], 15, Color(1, 1, 1, 0.75), 640)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_box.add_child(tabs)
	_tab_buttons.clear()
	var tab_list: Array = [["kjop", "Kjøp"], ["selg", "Selg"]]
	match ShopCatalog.station(_shop_id):
		"smed":
			tab_list.append_array([["smi", "Smi"], ["oppgrader", "Oppgrader"]])
		"alkymist":
			tab_list.append(["smi", "Brygg"])
	for t: Array in tab_list:
		var b := UIStyle.make_button(t[1], t[0] == _tab, 17, Vector2(110, 42))
		b.pressed.connect(_set_tab.bind(t[0]))
		tabs.add_child(b)
		_tab_buttons[t[0]] = b
	if int(shop.get("rest", 0)) > 0:
		var rest := UIStyle.make_button("Lei et rom (%d sølv)" % int(shop["rest"]), false, 17, Vector2(200, 42))
		rest.pressed.connect(_rest)
		tabs.add_child(rest)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(spacer)
	_mine_button = null
	if not shop.get("slots", []).is_empty() and _tab == "kjop":
		_mine_button = UIStyle.make_button("", false, 15, Vector2(170, 42))
		_mine_button.pressed.connect(_toggle_mine)
		tabs.add_child(_mine_button)

	if _tab == "smi" or _tab == "oppgrader":
		var view: Control
		if _tab == "smi":
			view = CraftView.new()
			_box.add_child(view)
			view.call("setup", ShopCatalog.station(_shop_id), ShopCatalog.craft_max(_shop_id))
		else:
			view = UpgradeView.new()
			_box.add_child(view)
			view.call("setup")
		view.connect("changed", _on_view_changed)
		_list = null
		_message = _label(_box, "", 16, Color("ffd27a"))
		_gold_label.text = Currency.purse_text(_character())
		_refit()
		return

	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(660, 380)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_message = _label(_box, "", 16, Color("ffd27a"))
	_refresh()
	_refit()


func _set_tab(tab: String) -> void:
	_tab = tab
	if tab != "kjop" and tab != "selg":
		GameState.note_tutorial("craft")
	# Rebuilt so the chosen tab gets the bright button style.
	_build()


func _toggle_mine() -> void:
	_only_mine = not _only_mine
	_refresh()


func _on_view_changed(message: String) -> void:
	_gold_label.text = Currency.purse_text(_character())
	_flash(message)


func _refresh() -> void:
	var c := _character()
	_gold_label.text = Currency.purse_text(c)
	if _list == null:
		return
	if _mine_button:
		_mine_button.text = "Bare for meg" if _only_mine else "Alle klasser"
		_mine_button.visible = _tab == "kjop"
	_clear(_list)
	if _tab == "kjop":
		_fill_buy(c)
	else:
		_fill_sell(c)


func _fill_buy(c: RefCounted) -> void:
	var shown := 0
	for id: String in ShopCatalog.wares(_shop_id):
		var item: RefCounted = ItemRegistry.find(id)
		if _only_mine and item.is_equipment() and not item.classes.is_empty() and not c.class_id in item.classes:
			continue
		var price := ShopCatalog.price(item)
		var reason := ShopCatalog.buy_block_reason(c, id, _shop_id)
		var unlock := ShopCatalog.unlock_level(_shop_id, id)
		if c.level < unlock:
			_row(item, 1, "Nivå %d" % unlock, "Låst", false, _buy.bind(id), Color(1, 1, 1, 0.45), true)
		else:
			var affordable := ShopCatalog.can_afford(c, item)
			var price_text := Currency.gold_text(price) if ShopCatalog.costs_gold(item) else Currency.silver_text(price)
			var gold_option: bool = item.is_equipment() and item.gold_price <= 0
			_row(item, 1, price_text, "Kjøp", reason == "", _buy.bind(id, false),
				Color("ffe27a") if ShopCatalog.costs_gold(item) and affordable else (Color("ffd76a") if affordable else Color("ff8a7a")),
				false, _buy.bind(id, true) if gold_option else Callable(), ShopCatalog.coin_price(item) if gold_option else 0,
				ShopCatalog.buy_block_reason(c, id, _shop_id, true) == "")
			if reason != "" and affordable:
				_label(_list, "     " + reason, 13, Color("ffb08a"))
		shown += 1
	if shown == 0:
		_label(_list, "Ingenting for deg her akkurat nå.", 16, Color(1, 1, 1, 0.6))


func _fill_sell(c: RefCounted) -> void:
	var shown := 0
	for i in c.inventory.entries.size():
		var item: RefCounted = c.inventory.item_at(i)
		var gold := ShopCatalog.sell_price(item)
		if item == null or gold <= 0:
			continue
		var count := int(c.inventory.entries[i]["count"])
		_row(item, count, "%d sølv" % gold, "Selg", true, _sell.bind(i), Color("ffd76a"))
		if item.rarity >= ItemData.Rarity.LEGENDARY:
			_label(_list, "     %s: du blir spurt to ganger før salg." % item.rarity_name(), 12, item.rarity_color())
		shown += 1
	if shown == 0:
		_label(_list, "Du har ingenting å selge. (Utstyr du har på deg, må tas av først.)", 16, Color(1, 1, 1, 0.6), 600)


## One ware: icon, name and details, price and the button.
func _row(item: RefCounted, count: int, price_text: String, verb: String, enabled: bool, action: Callable,
		price_color: Color, locked: bool = false, gold_action: Callable = Callable(), gold_cost: int = 0,
		gold_enabled: bool = false) -> void:
	var c := _character()
	var panel := PanelContainer.new()
	var style := UIStyle.panel(Color(0.07, 0.055, 0.045, 0.9), Color(item.rarity_color(), 0.25 if locked else 0.55), 10, 1)
	if locked:
		panel.modulate = Color(1, 1, 1, 0.6)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", style)
	_list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(ROW_ICON, ROW_ICON)
	icon.set_item(item, count)
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 1)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	_label(text, item.display_name, 17, item.rarity_color().lightened(0.15))
	if locked:
		_label(text, "Låses opp på nivå %d" % ShopCatalog.unlock_level(_shop_id, item.id), 13, Color("ffb08a"))
	var details: Array[String] = []
	if item.is_equipment():
		details.append(ItemText.requirement_line(item))
	var stats: String = ItemText.short_stats(item)
	if stats != "":
		details.append(stats)
	var ok_line := Color(1, 1, 1, 0.72)
	if item.is_equipment() and Equipment.block_reason(item, c.class_id, c.level) != "":
		ok_line = Color("ff9a8a")
	_label(text, "  -  ".join(details), 13, ok_line, 420)
	if item.is_equipment():
		var extra: Array[String] = ItemData.effect_texts(item.effects)
		if not extra.is_empty():
			_label(text, ", ".join(extra), 13, ItemText.EFFECT_COLOR, 420)
		var diff := _compare_short(item, c.equipment.item_in(item.category)) if _tab == "kjop" else ""
		if diff != "":
			_label(text, diff, 13, Color("7dffb2") if not diff.begins_with("Svakere") else Color("ff8a7a"), 420)
	var price := UIStyle.make_label(price_text, 16, price_color, 3)
	price.custom_minimum_size = Vector2(84, 0)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(price)
	var b := UIStyle.make_button(verb, enabled, 16, Vector2(86, 44))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = not enabled
	b.pressed.connect(action)
	row.add_child(b)
	if gold_cost > 0:
		# Gear can also be bought with gold coins (steep price).
		var g := UIStyle.make_button("%d gull" % gold_cost, false, 14, Vector2(78, 44))
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		g.disabled = not gold_enabled
		g.tooltip_text = "Kjøp med gullmynter"
		g.pressed.connect(gold_action)
		row.add_child(g)


## "Bedre enn det du har på: +12 Angrep, +30 Helse" (or "Svakere ...").
func _compare_short(item: RefCounted, worn: RefCounted) -> String:
	if worn == null:
		return "Du har ingenting i denne plassen."
	if worn.id == item.id:
		return ""
	var parts: Array[String] = []
	var sum := 0
	for key: String in ItemData.STAT_KEYS:
		var d: int = item.bonus(key) - worn.bonus(key)
		if d != 0:
			parts.append("%+d %s" % [d, ItemData.STAT_NAMES[key]])
			sum += d
	if parts.is_empty():
		return ""
	return ("Bedre enn %s: " if sum >= 0 else "Svakere enn %s: ") % worn.display_name + ", ".join(parts)


## Asks first: "Kjøpe X for N gull?" with the gold before and after.
func _buy(item_id: String, with_gold: bool = false) -> void:
	var c := _character()
	var item: RefCounted = ItemRegistry.find(item_id)
	var reason := ShopCatalog.buy_block_reason(c, item_id, _shop_id, with_gold)
	if reason != "":
		_flash(reason)
		return
	var price := ShopCatalog.price(item, with_gold)
	var coins := ShopCatalog.costs_gold(item, with_gold)
	var lines: Array = [[item.display_name, item.rarity_color().lightened(0.15)],
		"Pris: %s" % (Currency.gold_text(price) if coins else Currency.silver_text(price)),
		["Du har %s, etterpå %s." % [Currency.gold_text(c.gold_coins) if coins else Currency.silver_text(c.gold),
			Currency.gold_text(c.gold_coins - price) if coins else Currency.silver_text(c.gold - price)], Color(1, 1, 1, 0.7)]]
	if coins and item.gold_price <= 0:
		lines.append(["Gullmynter er svært sjeldne. Er du sikker?", Color("ffd76a")])
	if item.is_equipment():
		var block := Equipment.block_reason(item, c.class_id, c.level)
		if block != "":
			lines.append([block, Color("ff9a8a")])
	ConfirmDialog.ask(self, "Kjøpe?", lines, "Kjøp", _do_buy.bind(item_id, with_gold))


func _do_buy(item_id: String, with_gold: bool = false) -> void:
	var c := _character()
	var item: RefCounted = ItemRegistry.find(item_id)
	var reason := ShopCatalog.buy(c, item_id, _shop_id, with_gold)
	if reason != "":
		_flash(reason)
		return
	GameState.save_game()
	GameState.inventory_changed.emit()
	GameState.stats_changed.emit()
	_flash("Kjøpt: %s" % item.display_name)
	_refresh()


## Legendary and mythic items are only sold after two questions.
func _sell(index: int) -> void:
	var c := _character()
	var item: RefCounted = c.inventory.item_at(index)
	if item == null:
		return
	if item.rarity < ItemData.Rarity.LEGENDARY:
		_do_sell(index, item.id)
		return
	var gold := ShopCatalog.sell_price(item)
	ConfirmDialog.ask(self, "Selge %s?" % item.rarity_name().to_lower(), [[item.display_name, item.rarity_color()],
		"Du får %d sølv." % gold, ["Slike skatter er svært sjeldne.", Color(1, 1, 1, 0.7)]], "Ja, selg",
		func() -> void:
			ConfirmDialog.ask(self, "Helt sikker?", [["%s blir borte for alltid." % item.display_name, Color("ff9a8a")]],
				"Selg for %d sølv" % gold, _do_sell.bind(index, item.id), true), true)


## `expected_id` guards against the bag having changed while a question was open.
func _do_sell(index: int, expected_id: String) -> void:
	var c := _character()
	var item: RefCounted = c.inventory.item_at(index)
	if item == null or item.id != expected_id:
		_flash("Gjenstanden er ikke der lenger.")
		_refresh()
		return
	var gold := ShopCatalog.sell(c, index)
	if gold <= 0:
		_flash("Det vil ingen kjøpe.")
		return
	GameState.save_game()
	GameState.inventory_changed.emit()
	GameState.stats_changed.emit()
	_flash("Solgt: %s for %d sølv" % [item.display_name, gold])
	_refresh()


func _rest() -> void:
	var c := _character()
	var reason := ShopCatalog.rest(c, _shop_id)
	if reason != "":
		_flash(reason)
		return
	GameState.save_game()
	GameState.stats_changed.emit()
	_flash("Du sover godt i en varm seng. Helse og mana er fulle igjen.")
	_refresh()


func _flash(text: String) -> void:
	_message.text = text
