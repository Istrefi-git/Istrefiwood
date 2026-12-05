extends Node
## Autoload "ScreenScale": fits the user interface to the device.
##
## The game is laid out for a 1280x720 canvas. Scaled down as a whole, that
## makes text and buttons far too small on a phone. This script measures the
## screen in points (CSS pixels on the web, density-independent pixels on
## phones) and picks the size of the UI canvas so that:
##   - PC and tablets keep the classic 720-unit-high layout,
##   - phones get a smaller canvas, i.e. bigger text and buttons,
##   - landscape layouts always get at least MIN_WIDTH units of width.
## Screens check `compact` to use their tighter phone layout.
## Phones held upright get a "turn the device" hint (the game is landscape).

signal layout_changed

## UI height on PC and tablets (the original design height).
const DESIGN_HEIGHT := 720.0
## UI units of height per point of screen height (higher = smaller UI).
const UNITS_PER_POINT := 1.25
## Never squeeze the UI canvas below this height.
const MIN_HEIGHT := 460.0
## Landscape layouts need at least this much width.
const MIN_WIDTH := 960.0
## Below this UI height the compact (phone) layouts are used.
const COMPACT_BELOW := 600.0
## Screens whose short side is smaller than this (in points) count as phones.
const PHONE_SHORT_SIDE := 540.0

## Size of the UI canvas in UI units.
var ui_size := Vector2(1280, 720)
## Window pixels per point (devicePixelRatio on the web).
var pixel_ratio := 1.0
## Screen size in points.
var points := Vector2(1280, 720)
var compact := false
var portrait := false
var phone := false
var touch := false

var _rotate_layer: CanvasLayer
var _rotate_dismissed := false
var _phone_icon: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	touch = DisplayServer.is_touchscreen_available()
	get_tree().root.size_changed.connect(_update)
	_update()


func _window_pixels_per_point() -> float:
	if OS.has_feature("web"):
		return maxf(1.0, DisplayServer.screen_get_scale())
	if OS.has_feature("mobile"):
		return maxf(1.0, DisplayServer.screen_get_dpi() / 160.0)
	# Desktop: one window pixel per point keeps the classic layout.
	return 1.0


func _update() -> void:
	var root := get_tree().root
	var win := Vector2(root.size)
	if win.x < 2.0 or win.y < 2.0:
		return
	pixel_ratio = _window_pixels_per_point()
	points = win / pixel_ratio
	portrait = points.y > points.x * 1.05
	var short_side := minf(points.x, points.y)
	phone = short_side < PHONE_SHORT_SIDE
	var scale: float  # window pixels per UI unit
	if portrait:
		scale = win.x / MIN_WIDTH
	else:
		var target_height := clampf(short_side * UNITS_PER_POINT, MIN_HEIGHT, DESIGN_HEIGHT)
		scale = minf(win.y / target_height, win.x / MIN_WIDTH)
	ui_size = win / scale
	compact = ui_size.y < COMPACT_BELOW
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(floori(ui_size.x), floori(ui_size.y))
	_update_rotate_hint()
	layout_changed.emit()


## Font size for the current layout: small text is enlarged on phones.
func font(size: int) -> int:
	return maxi(size, 14) if compact or portrait else size


## Makes a 3D camera frame the scene in both orientations. In landscape the
## field of view is vertical; upright screens keep the width instead, so
## the scene does not get cropped at the sides.
func fit_camera(camera: Camera3D, landscape_fov: float, portrait_width_fov: float) -> void:
	if camera == null:
		return
	if portrait:
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.fov = portrait_width_fov
	else:
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		camera.fov = landscape_fov


# -----------------------------------------------------------------------------
# "Turn your device" hint for phones held upright
# -----------------------------------------------------------------------------

func _update_rotate_hint() -> void:
	var show := portrait and phone and not _rotate_dismissed
	if not portrait:
		_rotate_dismissed = false
	if show and _rotate_layer == null:
		_build_rotate_hint()
	if _rotate_layer:
		_rotate_layer.visible = show


func _build_rotate_hint() -> void:
	var UIStyle: GDScript = load("res://scripts/ui/ui_style.gd")
	_rotate_layer = CanvasLayer.new()
	_rotate_layer.layer = 120
	add_child(_rotate_layer)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.08, 0.06, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_rotate_layer.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 34)
	center.add_child(box)

	# A phone outline that keeps turning sideways.
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(300, 300)
	box.add_child(holder)
	_phone_icon = Panel.new()
	_phone_icon.size = Vector2(130, 230)
	_phone_icon.position = Vector2(85, 35)
	_phone_icon.pivot_offset = _phone_icon.size * 0.5
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = UIStyle.GOLD
	style.set_border_width_all(10)
	style.set_corner_radius_all(22)
	_phone_icon.add_theme_stylebox_override("panel", style)
	holder.add_child(_phone_icon)
	var dot := ColorRect.new()
	dot.color = UIStyle.GOLD
	dot.size = Vector2(36, 8)
	dot.position = Vector2(47, 205)
	_phone_icon.add_child(dot)
	var tween := _phone_icon.create_tween().set_loops()
	tween.tween_interval(0.5)
	tween.tween_property(_phone_icon, "rotation", -PI * 0.5, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(1.0)
	tween.tween_property(_phone_icon, "rotation", 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	var title: Label = UIStyle.make_label("Snu enheten", 72, UIStyle.PARCHMENT, 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var text: Label = UIStyle.make_label("Everfall spilles liggende.\nVri telefonen sidelengs for å spille.", 40, UIStyle.GOLD, 6)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(text)
	var button: Button = UIStyle.make_button("Fortsett likevel", false, 38, Vector2(520, 110))
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void:
		_rotate_dismissed = true
		_rotate_layer.visible = false)
	box.add_child(button)
