extends CanvasLayer
## Base for full-screen windows (inventory, quest log, rewards): a dark
## overlay with a centred fantasy panel that is shrunk to fit small screens.
## Movement is paused while it is open. Emits `closed` and frees itself.

signal closed

const UIStyle := preload("res://scripts/ui/ui_style.gd")

var _overlay: ColorRect
var _panel: PanelContainer
var _box: VBoxContainer
var _was_in_dialogue := false
var _closing := false


func _ready() -> void:
	layer = 30
	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0.62)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)
	_panel = PanelContainer.new()
	var style := UIStyle.panel(Color(0.1, 0.075, 0.06, 0.97), UIStyle.GOLD, 16, 3)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 14
	style.content_margin_bottom = 16
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.modulate.a = 0.0
	_overlay.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 8)
	_panel.add_child(_box)
	_was_in_dialogue = GameState.in_dialogue
	GameState.in_dialogue = true
	get_viewport().size_changed.connect(_refit)


func close() -> void:
	if _closing:
		return
	_closing = true
	GameState.in_dialogue = _was_in_dialogue
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo() and event.physical_keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


## Header row: title on the left, optional extra controls, close button.
func _header(title: String, color: Color = UIStyle.GOLD) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := UIStyle.make_label(title, 30, color, 6)
	row.add_child(label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	return row


func _close_button(row: HBoxContainer) -> void:
	var close_btn := UIStyle.make_button("Lukk", false, 17, Vector2(96, 40))
	close_btn.pressed.connect(close)
	row.add_child(close_btn)


func _label(parent: Node, text: String, size: int, color: Color = UIStyle.PARCHMENT, wrap_width: float = 0.0) -> Label:
	var label := UIStyle.make_label(text, size, color, 3)
	if wrap_width > 0.0:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(wrap_width, 0)
	parent.add_child(label)
	return label


## Shrinks the panel to fit the screen once its content is laid out.
func _refit() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(_panel):
		return
	_panel.reset_size()
	await get_tree().process_frame
	if not is_instance_valid(_panel):
		return
	var screen := get_viewport().get_visible_rect().size
	var avail := screen - Vector2(12, 12)
	var fit := minf(1.0, minf(avail.x / _panel.size.x, avail.y / _panel.size.y))
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2.ONE * fit
	# Re-centre: after a rebuild with a new size the old offsets can leave the
	# panel off centre (and cut off on small screens).
	_panel.position = (screen - _panel.size) * 0.5
	_panel.modulate.a = 1.0
