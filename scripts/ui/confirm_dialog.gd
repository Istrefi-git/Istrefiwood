extends CanvasLayer
## A small "Er du sikker?" window above another window (shop, smith):
## a title, a few lines, and a yes and a no button. Calls `on_yes` only
## when the yes button is pressed, then frees itself. Escape = no.
## Usage: ConfirmDialog.ask(parent, title, lines, yes_text, on_yes)

const UIStyle := preload("res://scripts/ui/ui_style.gd")

var _on_yes: Callable
var _panel: PanelContainer
var _answered := false


static func ask(parent: Node, title: String, lines: Array, yes_text: String, on_yes: Callable,
		warning: bool = false) -> CanvasLayer:
	var d: CanvasLayer = (load("res://scripts/ui/confirm_dialog.gd") as GDScript).new()
	parent.add_child(d)
	d.call("_build", title, lines, yes_text, on_yes, warning)
	return d


func _build(title: String, lines: Array, yes_text: String, on_yes: Callable, warning: bool) -> void:
	layer = 45
	_on_yes = on_yes
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.5)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	_panel = PanelContainer.new()
	var border := Color("ff8a5a") if warning else UIStyle.GOLD
	var style := UIStyle.panel(Color(0.12, 0.09, 0.07, 0.98), border, 14, 3)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 16
	style.content_margin_bottom = 18
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	overlay.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	var head := UIStyle.make_label(title, 26, border, 5)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	for line: Variant in lines:
		var text := str(line[0]) if typeof(line) == TYPE_ARRAY else str(line)
		var color: Color = line[1] if typeof(line) == TYPE_ARRAY else UIStyle.PARCHMENT
		var l := UIStyle.make_label(text, 17, color, 3)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(420, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var yes := UIStyle.make_button(yes_text, true, 19, Vector2(170, 52))
	yes.pressed.connect(_yes)
	row.add_child(yes)
	var no := UIStyle.make_button("Avbryt", false, 19, Vector2(150, 52))
	no.pressed.connect(_no)
	row.add_child(no)
	_fit.call_deferred()


func _fit() -> void:
	await get_tree().process_frame
	if not is_instance_valid(_panel):
		return
	_panel.reset_size()
	await get_tree().process_frame
	if not is_instance_valid(_panel):
		return
	var avail := get_viewport().get_visible_rect().size - Vector2(16, 16)
	var fit := minf(1.0, minf(avail.x / _panel.size.x, avail.y / _panel.size.y))
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2.ONE * fit


func _yes() -> void:
	# Answered once: a double tap can never buy or sell twice.
	if _answered:
		return
	_answered = true
	queue_free()
	if _on_yes.is_valid():
		_on_yes.call()


func _no() -> void:
	if _answered:
		return
	_answered = true
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo() and event.physical_keycode == KEY_ESCAPE:
		_no()
		get_viewport().set_input_as_handled()
